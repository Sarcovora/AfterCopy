import CryptoKit
import Darwin
import Foundation
import Verification

// Test-only reads of small generated fixtures. Never call this from verification
// or on the large sparse benchmark. Ignore atime, which the filesystem may update.
private struct Snapshot: Equatable {
    let isDirectory: Bool
    let metadata: [UInt64]
    let digest: Data

    init(_ path: String) throws {
        var info = stat()
        guard lstat(path,&info) == 0 else { throw POSIXError(.EIO) }
        isDirectory = info.st_mode & S_IFMT == S_IFDIR
        metadata = [
            UInt64(info.st_dev), info.st_ino, UInt64(info.st_mode), UInt64(info.st_nlink),
            UInt64(info.st_uid), UInt64(info.st_gid), UInt64(info.st_flags), UInt64(info.st_size),
            UInt64(info.st_mtimespec.tv_sec), UInt64(info.st_mtimespec.tv_nsec),
            UInt64(info.st_ctimespec.tv_sec), UInt64(info.st_ctimespec.tv_nsec)
        ]
        switch info.st_mode & S_IFMT {
        case S_IFREG:
            digest = Data(SHA256.hash(data:try Data(contentsOf:URL(fileURLWithPath:path))))
        case S_IFLNK:
            digest = Data(try FileManager.default.destinationOfSymbolicLink(atPath:path).utf8)
        case S_IFDIR:
            digest = Data()
        default:
            fatalError("Unexpected item in test tree")
        }
    }
}

private func snapshot(_ roots: [String]) throws -> [Data:Snapshot] {
    var result = [Data:Snapshot]()
    var pending = roots
    while let path = pending.popLast() {
        let item = try Snapshot(path)
        result[Data(path.utf8)] = item
        if item.isDirectory {
            for name in try FileManager.default.contentsOfDirectory(atPath:path) {
                pending.append(path + "/" + name)
            }
        }
    }
    return result
}

// Throw on failure so a mounted image can be detached before failing the run.
private func requireIntegrity(_ ok: Bool, _ label: String) throws {
    guard ok else {
        throw NSError(domain:"AfterCopyChecks",code:1,userInfo:[NSLocalizedDescriptionKey:label])
    }
    print("PASS",label)
}

func checkIntegrity(_ job: Job, label: String) async throws {
    let paths = job.sources + job.destinations
    let before = try snapshot(paths)
    for mode in Mode.allCases {
        var input = job
        input.mode = mode
        for photos in [true,false] {
            input.photos = photos
            let result = verify(input)
            let after = try snapshot(paths)
            try requireIntegrity(result.interrupted == nil && result.sourceCount > 0 &&
                  result.rows.allSatisfy { $0.state == .matched || $0.state == .filtered } &&
                  result.rows.contains { $0.state == .matched } && before == after,
                  "\(label) · \(mode.rawValue) · \(photos ? "Photo" : "Folder") unchanged")
        }
        let cancelled = await Task.detached { [input] in
            verify(input) { phase,_,_ in
                if phase.hasPrefix("Comparing") { withUnsafeCurrentTask { $0?.cancel() } }
            }
        }.value
        let afterCancel = try snapshot(paths)
        try requireIntegrity(cancelled.interrupted == "Cancelled" && before == afterCancel,
              "\(label) · \(mode.rawValue) · cancellation unchanged")
    }
    for path in paths { _ = embeddedPreview(path + "/test.jpg") }
    let afterPreview = try snapshot(paths)
    try requireIntegrity(before == afterPreview,"\(label) · preview unchanged")
}

func checkFailures(_ job: Job) throws {
    let paths = job.sources + job.destinations
    let before = try snapshot(paths)
    for mode in Mode.allCases {
        var input = job
        input.mode = mode
        var report = verify(input)
        check(report.interrupted == nil && report.rows.contains { $0.state == .missing } &&
              report.rows.contains { $0.state == .skipped } &&
              report.rows.contains { $0.state == .sizeMismatch }, "\(mode.rawValue) · failure paths exercised")
        for index in report.rows.indices where report.rows[index].review {
            report.rows[index].excluded = true
        }
        _ = try JSONEncoder().encode(report)
        input.focus = [input.sources[0] + "/missing.jpg"]
        _ = verify(input)
        let after = try snapshot(paths)
        check(before == after,"\(mode.rawValue) · mismatch, exclusion and recheck unchanged")
    }
}

// Prove the detector notices a same-length rewrite, a new hidden file, and a
// permission-only change. All mutations are confined to a separate test tree.
func checkDetector(inside folder: String) throws {
    let path = folder + "/control"
    try write(path,"AAA")
    let first = try snapshot([folder])
    try write(path,"BBB")
    let second = try snapshot([folder])
    check(first[Data(path.utf8)]?.digest != second[Data(path.utf8)]?.digest,"detect same-size rewrite")
    try write(folder + "/.control","x")
    let third = try snapshot([folder])
    check(third.count == second.count + 1,"detect hidden creation")
    try FileManager.default.setAttributes([.posixPermissions:0o400],ofItemAtPath:path)
    let fourth = try snapshot([folder])
    check(third != fourth,"detect permissions change")
}
