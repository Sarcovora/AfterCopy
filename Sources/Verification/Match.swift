import Foundation

private struct Key: Hashable {
    let name: Data, pair: Int, size: Int64, evidence: Data
}
func compare(_ sources: [Entry], _ targets: [Entry], _ job: Job, _ rows: inout [Row], _ tick: Tick) throws {
    let structure = job.policy == .structure
    func literal(_ name: String) -> Data {
        Data((job.normalize ? name.precomposedStringWithCanonicalMapping : name).utf8)
    }
    func name(_ item: Entry) -> Data { literal(structure ? item.relative : item.name) }
    func location(_ item: Entry) -> Key {
        Key(name:name(item),pair:structure ? item.pair : 0,size:0,evidence:Data())
    }
    func base(_ item: Entry) -> Key {
        Key(name:job.mode == .full && !structure ? Data() : name(item),
            pair:structure ? item.pair : 0,size:item.size,evidence:Data())
    }
    let from = Set(sources.map(base)), to = Set(targets.map(base))
    let total = sources.count + targets.count
    let phase = "Comparing file information · " + job.mode.rawValue
    var done = 0
    var lastUpdate = ProcessInfo.processInfo.systemUptime
    tick(phase, 0, total)
    func key(_ item: Entry) throws -> Key {
        try Task.checkCancellation()
        defer {
            done += 1
            let now = ProcessInfo.processInfo.systemUptime
            if done == total || now - lastUpdate >= 0.2 {
                tick(phase, done, total)
                lastUpdate = now
            }
        }
        let b = base(item)
        guard job.mode != .quick, from.contains(b), to.contains(b) else { return b }
        return Key(name:b.name,pair:b.pair,size:b.size,evidence:try evidence(item,job.mode))
    }
    var buckets = [Key:[Int]](), locations = [Key:Int](), failed = Set<Key>()
    var byName = [Key:[Int]]()
    var unused = Set(targets.indices)
    for (index,item) in targets.enumerated() {
        locations[location(item)] = index
        do {
            let k = try key(item)
            buckets[k,default:[]].append(index)
            if job.mode == .full && !structure {
                byName[Key(name:name(item),pair:0,size:item.size,evidence:k.evidence),default:[]].append(index)
            }
        }
        catch is CancellationError { throw CancellationError() }
        catch {
            failed.insert(base(item))
            rows.append(Row(error is NoMetadata ? .skipped : .error,item.path,item.size,nil,error.localizedDescription))
        }
    }
    var counts = [Key:Int]()
    var keys = [Key?]()
    for item in sources {
        do {
            let k = try key(item)
            keys.append(k)
            counts[k,default:0] += 1
        } catch is CancellationError { throw CancellationError() }
        catch {
            keys.append(nil)
            rows.append(Row(.unavailable,item.path,item.size,nil,error.localizedDescription))
            if !(error is NoMetadata) { rows.append(Row(.error,item.path,item.size,nil,error.localizedDescription)) }
        }
    }
    tick("Matching files", 0, nil)
    let duplicates = Set(buckets.compactMap { $0.value.count > 1 ? $0.key : nil })
    // Reserve equal names before assigning any renamed copies.
    var reserved = [Int:Int]()
    if job.mode == .full && !structure {
        for (i,item) in sources.enumerated() {
            guard let k = keys[i] else { continue }
            let named = Key(name:name(item),pair:0,size:item.size,evidence:k.evidence)
            if let target = byName[named]?.popLast() {
                reserved[i] = target
                unused.remove(target)
            }
        }
    }
    func consume(_ k: Key) -> Int? {
        while let index = buckets[k]?.popLast() {
            if unused.remove(index) != nil { return index }
        }
        return nil
    }
    for (i,item) in sources.enumerated() {
        let optionalKey = keys[i]
        try Task.checkCancellation()
        guard let k = optionalKey else { continue }
        if let index = reserved[i] ?? consume(k) {
            let ambiguous = job.mode != .full && (duplicates.contains(k) || counts[k]! > 1)
            rows.append(Row(ambiguous ? .ambiguous : .matched,item.path,item.size,targets[index].path,
                            ambiguous ? "Duplicate key · Run Full" : ""))
        } else if failed.contains(base(item)) {
            rows.append(Row(.unavailable,item.path,item.size,nil,"Candidate evidence unavailable"))
        } else if let index = locations[location(item)], targets[index].size != item.size {
            rows.append(Row(.sizeMismatch,item.path,item.size,targets[index].path,"Destination \(targets[index].size) bytes"))
        } else if job.mode != .quick && to.contains(base(item)) && buckets[k] == nil {
            rows.append(Row(.different,item.path,item.size,nil,"No equal evidence in candidate group"))
        } else {
            rows.append(Row(.missing,item.path,item.size,nil,"No unused match"))
        }
    }
    for index in unused { rows.append(Row(.extra,targets[index].path,targets[index].size)) }
    if let focus = job.focus {
        let paths = Set(focus.map { Data($0.utf8) })
        let present = Set(sources.map { Data($0.path.utf8) })
        for path in focus where !present.contains(Data(path.utf8)) { rows.append(Row(.error,path,0,nil,"Source no longer eligible")) }
        rows.removeAll { ($0.review || $0.state == .matched) && !paths.contains(Data($0.path.utf8)) }
    }
}
