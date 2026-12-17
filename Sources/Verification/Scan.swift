import Foundation
import Darwin

struct Identity: Hashable, Codable {
    let device: dev_t, inode: ino_t
}
struct Stamp: Hashable, Codable {
    let identity: Identity, size: Int64, kind: mode_t, modified: Int, changed: Int
    init(_ path: String) throws {
        var info = stat()
        guard lstat(path, &info) == 0 else { throw Issue(path + " — " + String(cString: strerror(errno))) }
        identity = Identity(device: info.st_dev, inode: info.st_ino)
        size = info.st_size
        kind = info.st_mode & S_IFMT
        modified = info.st_mtimespec.tv_sec &* 1000000000 &+ info.st_mtimespec.tv_nsec
        changed = info.st_ctimespec.tv_sec &* 1000000000 &+ info.st_ctimespec.tv_nsec
    }
}
struct Issue: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}
typealias Tick = (String, Int, Int?) -> Void

// Preserve the spelling returned by the filesystem, including canonical variants.
// Never let a partial listing masquerade as an empty folder.
private func names(in path: String) throws -> [String] {
    let fd = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW)
    guard fd >= 0 else { throw Issue(String(cString: strerror(errno))) }
    guard let stream = fdopendir(fd) else {
        let reason = String(cString: strerror(errno))
        close(fd)
        throw Issue(reason)
    }
    defer { closedir(stream) }
    var names = [String]()
    while true {
        try Task.checkCancellation()
        errno = 0
        guard let pointer = readdir(stream) else {
            guard errno == 0 else { throw Issue(String(cString: strerror(errno))) }
            return names
        }
        let length = Int(pointer.pointee.d_namlen)
        guard let name = withUnsafeBytes(of: pointer.pointee.d_name, { String(bytes:$0.prefix(length),encoding:.utf8) }) else {
            throw Issue("Invalid UTF-8 directory entry")
        }
        if name != "." && name != ".." { names.append(name) }
    }
}

public func verify(_ job: Job, progress: @escaping (String, Int, Int?) -> Void = {_,_,_ in}) -> Report {
    var result = Report(job)
    let start = ProcessInfo.processInfo.systemUptime
    do {
        guard !job.sources.isEmpty, !job.destinations.isEmpty else { throw Issue("Choose both sides") }
        let paired = job.policy == .structure
        guard !paired || job.sources.count == job.destinations.count else { throw Issue("Pair each source with one destination") }
        var roots = [(String, Stamp)]()
        for raw in job.sources + job.destinations {
            try Task.checkCancellation()
            guard raw.hasPrefix("/"), try Stamp(raw).kind == S_IFDIR else { throw Issue("Expected a directory, excluding links at " + raw) }
            let url = URL(fileURLWithPath: raw, isDirectory: true).resolvingSymlinksInPath()
            let path = url.path
            let stamp = try Stamp(path)
            guard stamp.kind == S_IFDIR else { throw Issue("Expected a directory, excluding links at " + path) }
            let volume = try url.resourceValues(forKeys: [.volumeUUIDStringKey,.volumeNameKey])
            result.volumes.append("\(volume.volumeName ?? "?") · \(volume.volumeUUIDString ?? String(stamp.identity.device))")
            roots.append((path,stamp))
        }
        var redundant = Set<Int>()
        for (i,root) in roots.enumerated() {
            var parent = root.0
            while true {
                let current = try Stamp(parent)
                for (j,other) in roots.enumerated() where i != j && other.1.identity == current.identity {
                    guard !paired && (i < job.sources.count) == (j < job.sources.count) else {
                        throw Issue("Overlapping roots — " + root.0 + " and " + other.0)
                    }
                    if root.1.identity != current.identity || j < i { redundant.insert(i) }
                }
                if parent == "/" { break }
                parent = (parent as NSString).deletingLastPathComponent
            }
        }
        var directories = [(String,Stamp)]()
        var seen = [Identity:Bool]()
        var source = [Entry](), destination = [Entry]()
        let formats = Set(job.formats.lowercased().split { $0.isWhitespace || $0 == "," }.map(String.init))
        var count = 0
        for (index,root) in roots.enumerated() {
            let src = index < job.sources.count
            if redundant.contains(index) {
                result.rows.append(Row(.skipped,root.0,0,nil,"Overlapping selection"))
                continue
            }
            var stack = [(root.0, root.1)]
            while let (directory, before) = stack.popLast() {
                try Task.checkCancellation()
                do {
                    guard try Stamp(directory) == before else { throw Issue("Directory changed") }
                    directories.append((directory,before))
                    let children = try names(in:directory)
                    for child in children {
                        try Task.checkCancellation()
                        count += 1
                        if count % 128 == 1 { progress(src ? "Scanning sources" : "Scanning destinations",count,nil) }
                        let path = directory + (directory == "/" ? "" : "/") + child
                        do {
                            let info = try Stamp(path)
                            if try !job.hidden && (child.hasPrefix(".") || (try URL(fileURLWithPath:path,isDirectory:false).resourceValues(forKeys:[.isHiddenKey]).isHidden == true)) {
                                result.rows.append(Row(.filtered,path,0,nil,"Hidden"))
                                continue
                            }
                            if info.kind == S_IFDIR {
                                stack.append((path,info))
                                continue
                            }
                            guard info.kind == S_IFREG else {
                                result.rows.append(Row(.skipped,path,0,nil,"Link or special file"))
                                continue
                            }
                            if job.photos && !formats.contains((child as NSString).pathExtension.lowercased()) {
                                result.rows.append(Row(.filtered,path,info.size,nil,"Extension"))
                                continue
                            }
                            if let side = seen[info.identity] {
                                if side != src { throw Issue("Source and destination share a file") }
                                result.rows.append(Row(.skipped,path,info.size,nil,"Repeated file identity"))
                                continue
                            }
                            seen[info.identity] = src
                            let entry = Entry(path:path, relative:String(decoding:path.utf8.dropFirst(root.0.utf8.count).drop(while: {$0 == 47}),as:UTF8.self),
                                              pair:src ? index : index - job.sources.count,size:info.size,stamp:info)
                            if src { source.append(entry); result.sourceBytes += info.size; result.sourceCount += 1 }
                            else { destination.append(entry); result.destinationBytes += info.size; result.destinationCount += 1 }
                        } catch { result.rows.append(Row(.error,path,0,nil,error.localizedDescription)) }
                    }
                    guard try Stamp(directory) == before else { throw Issue("Directory changed") }
                } catch is CancellationError { throw CancellationError() }
                catch { result.rows.append(Row(.error,directory,0,nil,error.localizedDescription)) }
            }
        }
        try compare(source,destination,job,&result.rows,progress)
        progress("Checking for changes", 0, source.count + destination.count)
        for (index,file) in (source + destination).enumerated() {
            try Task.checkCancellation()
            if (try? Stamp(file.path)) != file.stamp { result.rows.append(Row(.error,file.path,0,nil,"Changed or inaccessible")) }
            let completed = index + 1
            if completed % 128 == 0 || completed == source.count + destination.count {
                progress("Checking for changes", completed, source.count + destination.count)
            }
        }
        progress("Checking folders for changes", 0, nil)
        for (path,stamp) in directories {
            try Task.checkCancellation()
            if try Stamp(path) != stamp { throw Issue("Directory changed — " + path) }
        }
    } catch is CancellationError { result.interrupted = "Cancelled" }
    catch { result.interrupted = error.localizedDescription }
    result.duration = ProcessInfo.processInfo.systemUptime - start
    return result
}
