import Foundation
import Verification

private func diskImage(_ arguments: [String]) throws {
    let process = Process()
    process.executableURL = URL(fileURLWithPath:"/usr/bin/hdiutil")
    process.arguments = arguments
    try process.run()
    process.waitUntilExit()
    guard process.terminationStatus == 0 else {
        throw NSError(domain:"AfterCopyChecks.hdiutil",code:Int(process.terminationStatus))
    }
}

/// Only mount an image built from this run's own generated JPEG.
/// The mount point stays outside the fixture tree, including on detach failure.
func checkReadOnlyVolume(from job: Job, inside root: String) async throws {
    let image = root + "/generated.dmg"
    let mount = "/private/tmp/AfterCopy-Mount-" + UUID().uuidString
    try diskImage(["create","-quiet","-fs","HFS+","-format","UDRO","-volname","AfterCopyFixture",
                   "-srcfolder",job.sources[0],image])
    try diskImage(["attach","-quiet","-readonly","-nobrowse","-noautoopen","-mountpoint",mount,image])
    do {
        let volume = URL(fileURLWithPath:mount,isDirectory:true)
        let values = try volume.resourceValues(forKeys:[.volumeIsReadOnlyKey,.isVolumeKey])
        guard values.volumeIsReadOnly == true, values.isVolume == true else {
            throw POSIXError(.EINVAL)
        }
        var input = job
        input.sources = [mount]
        try await checkIntegrity(input,label:"Read-only volume as source")
        input.sources = job.sources
        input.destinations = [mount]
        try await checkIntegrity(input,label:"Read-only volume as destination")
    } catch {
        try diskImage(["detach",mount])
        throw error
    }
    try diskImage(["detach",mount])
    check(true,"Generated read-only disk image detached")
}
