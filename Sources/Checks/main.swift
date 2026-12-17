import Foundation
import ImageIO
import UniformTypeIdentifiers
import Verification

let fm = FileManager.default
let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
try fm.createDirectory(atPath:root,withIntermediateDirectories:true)
defer { try? fm.removeItem(atPath:root) }
func folder(_ name: String) throws -> String {
    let path = root + "/" + name
    try fm.createDirectory(atPath:path,withIntermediateDirectories:true)
    return path
}
func write(_ path: String, _ text: String) throws { try Data(text.utf8).write(to:URL(fileURLWithPath:path)) }
func check(_ value: Bool, _ label: String) {
    guard value else { fatalError(label) }
    print("PASS",label)
}
var job = Job()
check(verify(job).interrupted != nil,"empty")
let a = try folder("a"), b = try folder("b"), c = try folder("a/sub")
job.sources = [a,c,a]
job.destinations = [b]
let x = c + "/X.ARW", y = b + "/X.ARW"
try write(x,"123")
try write(y,"456")
try fm.setAttributes([.posixPermissions:0],ofItemAtPath:x)
check(verify(job).rows.contains { $0.state == .matched },"Quick with content access denied")
try fm.setAttributes([.posixPermissions:0o600],ofItemAtPath:x)
try write(b+"/extra.jpg","1")
func count(_ state: State) -> Int { verify(job).rows.filter { $0.state == state }.count }
check(count(.matched) == 1 && count(.extra) == 1 && count(.skipped) == 2,"reorganization, extras and redundant roots")
job.sources = [a]
job.policy = .exact
check(verify(job).status == "Review needed","exact")
job.policy = .structure
check(count(.missing) == 1,"structure")
job.policy = .superset
job.mode = .full
check(count(.different) == 1,"same size corruption")
check(embeddedPreview(x).0 == nil,"invalid ARW fallback")
job.mode = .metadata
check(count(.unavailable) == 1,"unsupported metadata")
try write(b+"/renamed.arw","123")
job.mode = .full
check(count(.matched) == 1,"renamed")
job.mode = .quick
try write(y,"1")
check(count(.sizeMismatch) == 1,"truncated")
try write(y,"123")
try write(a+"/X.ARW","123")
check(count(.ambiguous) == 1 && count(.missing) == 1,"multiplicity")
try write(a+"/.秘密.xmp","1")
try fm.createSymbolicLink(atPath:a+"/link",withDestinationPath:b)
check(count(.filtered) == 1 && count(.skipped) == 1,"filters and symlink")
job.photos = false
check(count(.missing) == 2,"hidden sidecar")
job.hidden = false
check(count(.filtered) == 1,"hidden rule")
job.destinations = [c]
check(verify(job).interrupted != nil,"ancestor")
job.destinations = [b]
try fm.linkItem(atPath:x,toPath:b+"/alias")
check(count(.error) == 1,"shared identity")
var report = verify(job)
report.rows[0].excluded = true
let restored = try JSONDecoder().decode(Report.self,from:JSONEncoder().encode(report))
check(restored.rows[0].excluded && restored.rows[0].id == report.rows[0].id,"history")
job.sources = [try folder("input")]
job.destinations = [try folder("output")]
try write(job.sources[0]+"/é.JPG","x")
try write(job.destinations[0]+"/é.jpg","x")
check(count(.missing) == 1,"case")
let changed = verify(job) { phase,completed,_ in
    if completed == 0 && phase.hasPrefix("Comparing") { try! write(job.sources[0]+"/é.JPG","changed") }
}
check(changed.rows.contains { $0.state == .error },"mutation")
job = Job()
let first = try folder("one"), second = try folder("two")
let third = try folder("three"), fourth = try folder("four")
job.sources = [first,second]
job.destinations = [third,fourth]
job.policy = .structure
try write(first+"/a.jpg","1")
try write(fourth+"/a.jpg","1")
check(count(.missing) == 1,"ordered pairs")
job.destinations.reverse()
check(count(.matched) == 1,"paired match")
job.focus = [first+"/a.jpg"]
check(verify(job).status == "Partial recheck","focused review")
job.focus = nil
job.sources = [first]
job.destinations = [third]
try fm.setAttributes([.posixPermissions:0],ofItemAtPath:third)
check(count(.error) > 0 || verify(job).interrupted != nil,"denied directory")
try fm.setAttributes([.posixPermissions:0o700],ofItemAtPath:third)
let vanished = verify(job) { phase,completed,_ in
    if completed == 0 && phase.hasPrefix("Comparing") { try! fm.removeItem(atPath:third) }
}
check(vanished.interrupted != nil,"vanished root")
job = Job()
job.sources = [try folder("camera")]
job.destinations = [try folder("copy")]
let context = CGContext(data:nil,width:8,height:8,bitsPerComponent:8,bytesPerRow:32,
                        space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
let image = context.makeImage()!
for folder in job.sources + job.destinations {
    let url = URL(fileURLWithPath:folder+"/test.jpg")
    let dest = CGImageDestinationCreateWithURL(url as CFURL,UTType.jpeg.identifier as CFString,1,nil)!
    let props: [CFString:Any] = [
        kCGImagePropertyExifDictionary: [kCGImagePropertyExifDateTimeOriginal:"2026:01:01 12:34:56"],
        kCGImagePropertyTIFFDictionary: [kCGImagePropertyTIFFModel:"Fixture"]]
    CGImageDestinationAddImage(dest,image,props as CFDictionary)
    precondition(CGImageDestinationFinalize(dest))
}
job.mode = .metadata
check(count(.matched) == 1,"generated JPEG metadata")
try checkDetector(inside:folder("controls"))
try await checkIntegrity(job,label:"Writable fixture")
if CommandLine.arguments.contains("--read-only-image") {
    try await checkReadOnlyVolume(from:job,inside:root)
}
for path in job.sources + job.destinations {
    try fm.setAttributes([.posixPermissions:0o444],ofItemAtPath:path+"/test.jpg")
    try fm.setAttributes([.posixPermissions:0o555],ofItemAtPath:path)
}
try await checkIntegrity(job,label:"Write-protected permissions")
for path in job.sources + job.destinations {
    try fm.setAttributes([.posixPermissions:0o755],ofItemAtPath:path)
}
try write(job.sources[0]+"/missing.jpg","missing")
try write(job.sources[0]+"/short.jpg","original")
try write(job.destinations[0]+"/short.jpg","short")
try fm.createSymbolicLink(atPath:job.sources[0]+"/alias",withDestinationPath:"test.jpg")
try checkFailures(job)
job = Job()
job.sources = [try folder("card")]
job.destinations = [try folder("archive")]
for i in 0..<3000 {
    for side in ["card","archive"] {
        let path = try folder(side + "/\(i / (side == "card" ? 100 : 30))") + "/DSC\(i).ARW"
        guard fm.createFile(atPath:path,contents:nil), truncate(path,33333333) == 0 else { fatalError("fixture") }
    }
}
for pass in 1...2 {
    var comparisonCounts = [Int]()
    var sawIndeterminateScan = false
    let result = verify(job) { phase, completed, total in
        if phase.hasPrefix("Scanning"), total == nil {
            sawIndeterminateScan = true
        }
        if phase.hasPrefix("Comparing") {
            precondition(total == 6000 && (0...6000).contains(completed))
            comparisonCounts.append(completed)
        }
    }
    check(sawIndeterminateScan && comparisonCounts.first == 0 &&
          comparisonCounts.last == 6000 && comparisonCounts == comparisonCounts.sorted(),
          "progress discovers totals, then counts completed work")
    check(result.rows.count == 3000 && result.rows.allSatisfy { $0.state == .matched },"nested Quick pass \(pass), \(result.sourceBytes) bytes, \(result.duration)s")
}
let cancel = Task.detached { [job] () -> Report in
    withUnsafeCurrentTask { $0?.cancel() }
    return verify(job)
}
let stopped = await cancel.value
check(stopped.interrupted == "Cancelled","cancel")
