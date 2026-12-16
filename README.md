# AfterCopy

**Check a Finder transfer, even after reorganizing the folders.**

AfterCopy is a native, offline macOS utility for comparing originals with their copies. Point it at one or more memory cards and a destination folder. It lists missing files, size mismatches and ambiguous matches without importing, moving or deleting anything.

**Developer preview** · macOS 14 or newer · SwiftUI · No third-party packages

> Quick compares names and byte counts. Two different images can pass Quick. Use Full for content verification and keep independent backups. No result guarantees that a card is safe to erase.

## Build and launch

Use a Mac with Swift 5.10 or newer and the macOS 14.4 SDK or newer. From the repository root run

```sh
Scripts/package.sh
open .build/AfterCopy.app
```

The script builds a local, ad hoc signed app. Packaging requires Python 3 for the signature check. Use SwiftPM or Xcode to compile, then launch the packaged app. Direct `swift run AfterCopy` builds lack the required sandbox entitlements and disable verification. For the native Liquid Glass appearance on macOS 26, build with Xcode 26 or newer. The app uses system toolbar controls, colors and sidebar materials. See [Apple’s adoption guide](https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass).

## First check

1. Finish copying in Finder. Leave both sides unchanged during verification.
2. Choose **Photo Transfer** for selected image extensions or **Folder Transfer** for all regular files, including sidecars and videos. Check **Scope** for filters. Hidden files are included by default.
3. Drop folders on both sides or choose them with the picker. The star saves a destination path. Presets and **Try DCIM** open the system picker for read-only authorization.
4. Start with **Quick** and **Superset**. Choose **Verify** in the toolbar.
5. Review errors, skips, filtered entries and unresolved paths. Select a photo and press Space to request its embedded preview. Preview reads the source after verification. Reveal opens Finder.
6. Copy missing files manually. **Recheck unresolved** limits the review to pending paths while rescanning both collections for duplicate counts. **Fresh scan** starts over without carrying forward exclusions.

### What each mode checks

| Mode | Match requires | Limit |
| --- | --- | --- |
| Quick | Literal, case-sensitive filename and exact byte count | Never reads file contents. Misses same-size changes. |
| Metadata | Quick plus capture time, camera model and pixel dimensions | Missing fields are inconclusive. Other content may differ. |
| Full | Equal size and a fresh SHA-256 digest of the data fork | Reads eligible candidates. Embedded edits change the digest. Renames can match outside structure checks. |

**Superset** allows extra destination files. **Exact collection** flags extras. Both ignore nesting. **Exact structure** pairs roots by row number and checks relative file paths. Empty directories, permissions, extended attributes and resource forks are outside these checks.

If two cards each contain `DSC0001.ARW` with the same size and the archive contains one, one copy is missing and the other assignment is ambiguous in Quick. A single destination cannot cover both. Run Full to compare content. Physically repeated hard links are reported separately. Symlinks are skipped. Overlap between the two sides invalidates the result.

### Privacy and history

History is a snapshot. The signed app requests read-only access to user-selected folders. JSON records under `~/Library/Containers/local.AfterCopy/Data/Library/Application Support/AfterCopy/Runs/` contain filenames, full paths, volume identifiers, results and exclusions. Settings and saved folder paths use macOS preferences. **Export JSON** creates a unique file in the adjacent Exports directory and reveals it in Finder. It includes those run details. Earlier unsandboxed history remains in the original Application Support directory and is not migrated automatically. Keep it private. No account, telemetry or remote service is required.

## Performance

The goal is under ten seconds for a typical 3,000-photo, 100 GB Quick check on representative equipment. **Real card performance is unmeasured.** Two local release checks took 0.079 s and 0.081 s on freshly generated sparse trees. Both benefit from cached metadata. [Method and outstanding tests](ROADMAP.md#validation) explain what these numbers cover.

## Development

```sh
swift build
swift build -c release
.build/release/Checks
python3 Scripts/check-read-only.py
Scripts/check-sandbox.sh
# Extended suite on macOS hosts that allow mounting a generated disk image
.build/release/Checks --read-only-image
```

[Contribution guide](CONTRIBUTING.md) · [Roadmap](ROADMAP.md) · [Specification](SPEC.md) · [Security and reporting](SECURITY.md)

Video Transfer is a placeholder. No public binary or open-source license has been issued.
