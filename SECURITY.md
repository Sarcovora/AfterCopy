# Safety and private reporting

This developer preview has no supported production release. Treat an incorrect success, unexpected write, privacy leak or persistent drive handle as a priority issue. Preserve originals and stop relying on the affected result.

Do not post private paths, exports, images or sensitive reproduction details in public issues. If the repository offers private vulnerability reporting, use it. Otherwise request a private reporting channel from the maintainer without disclosing details. Use synthetic examples.

The packaged app uses the macOS App Sandbox with only the user-selected read-only file entitlement. The verification UI refuses to run without these entitlements. The standalone test executable creates and modifies only its generated fixtures and is outside the app sandbox. Select trusted, stable directories. File identity and timestamp checks can detect many concurrent changes, but filesystem traversal is not atomic. A completed comparison cannot detect damage already present in the originals.

## Read-only boundary

- The signature check allows only App Sandbox and read-only user selection. No network, broad volume or user-selected write entitlements are requested. The app retains write access to its own container and preferences. Export creates a new JSON there and opens Finder to that item.
- System picker access is released after making a temporary bookmark. Resolving it for verification or preview starts access, balanced on exit even after a failed resolution of another root. Stale or moved selections require reselection. See [Apple’s file access guide](https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox).
- Snapshot tests cover path bytes, directory membership, file SHA-256, link targets, identity, ownership, mode, flags, sizes, modification and status-change times. Reads can affect access times. These checks omit access times and do not compare every extended attribute or ACL. Snapshot reads belong to the test harness. Quick only inspects filesystem metadata.
- The source check flags common mutating APIs in Verification. It is a review aid with limited pattern coverage. The signed sandbox provides the enforcement boundary.

## Physical write-protection acceptance test

Use only a specifically approved disposable SD card with generated JPEG fixtures and a separate generated copy. Never use a personal library. Confirm the locked card mounts read-only in Disk Utility. Stop if it mounts writable. Record the reader, card, filesystem, OS and build.

1. Capture a baseline file list, byte sizes and SHA-256 digests for the fixture directories on both sides. Keep all logs off the card.
2. In the signed app, select only the approved fixture folders. Run Quick, Metadata and Full in both transfer workflows. Reverse the roles of the directories and repeat.
3. Exercise cancellation, a missing photo, an explicit preview, exclusion and recheck. Export a report. Confirm the report appears in the container and the selected directories match the baseline.
4. Confirm Finder can eject after completion, cancellation and closing the preview with AfterCopy still open. Record any blockers. A detached virtual volume does not establish physical reader behavior.

## Local data and privacy

History lives under `~/Library/Containers/local.AfterCopy/Data/Library/Application Support/AfterCopy/Runs/`. Exported reports are in the adjacent `Exports/` directory. Both may contain absolute paths, volume identifiers, error details and exclusions. macOS preferences store settings and destination shortcuts. The app does not automatically migrate history from the earlier unsandboxed location at `~/Library/Application Support/AfterCopy/Runs/`.

For a public issue, recreate the behavior with [the demo](README.md#try-a-demo) or other synthetic files. Even screenshots of the folder picker can expose unrelated personal information.
