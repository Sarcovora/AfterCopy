<p align="center"><img src="Assets/AfterCopy.png" alt="" width="112" height="112"></p>

# AfterCopy

[![macOS checks](https://github.com/Sarcovora/AfterCopy/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/Sarcovora/AfterCopy/actions/workflows/checks.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**Check that every photo made it from the card to your Mac, even after you reorganized the folders.**

AfterCopy compares files across one or more source and destination folders. It runs offline, uses the macOS App Sandbox, and requests read-only access to the folders you select. You handle copying in Finder.

[Build and launch](#build-and-launch) · [Choose a check](#choose-a-check) · [Try a demo](#try-a-demo) · [Contribute](CONTRIBUTING.md)

![AfterCopy’s Quick review showing two missing ARW files and one smaller destination copy](docs/review.png)

*Example with generated files. Of 24 originals, 21 matched by name and size, two were missing, and one copy was smaller. The smaller copy also appears as an unmatched destination extra.*

> [!IMPORTANT]
> Quick leaves file contents unread. Two files with different contents can pass Quick. Use **Full** to compare SHA-256 digests, review skipped files and errors, and keep independent backups. A match alone cannot tell you when it’s safe to erase a card.

## Build and launch

**Developer preview** · macOS 14+ · Swift 5.10+ · No third-party Swift packages

Use Xcode or Apple Command Line Tools with the macOS 14.4 SDK or newer. Packaging also uses Python 3 to check the signed sandbox permissions.

```sh
git clone https://github.com/Sarcovora/AfterCopy.git
cd AfterCopy
Scripts/package.sh
open .build/AfterCopy.app
```

The script builds and signs a local app. Launch the packaged app each time. A bare `swift run AfterCopy` build lacks the sandbox permissions and disables verification. For the system Liquid Glass appearance on macOS 26, use Xcode 26 or newer.

## Choose a check

| Mode | What AfterCopy compares | When to use it |
| --- | --- | --- |
| **Quick** | Case-sensitive filename and exact byte count | Spot missing files and truncated copies without reading contents. |
| **Metadata** | Quick plus capture time, camera model and dimensions | Distinguish similar photos. Missing fields leave the result inconclusive. |
| **Full** | File size and fresh SHA-256 digests of the data fork | Check contents or find renamed copies. Editing embedded metadata changes the digest. |

### Check a transfer

1. Finish copying in Finder. Choose **Photo Transfer** for selected image extensions or **Folder Transfer** for all regular files, including sidecars, documents and videos.
2. Choose or drop folders on each side. Check **Scope** for photo extensions, hidden entries and optional Unicode normalization. Hidden entries are included by default.
3. Choose a mode and policy, then click **Verify** in the toolbar. Leave the folders unchanged until the scan finishes.
4. Review errors, skips and filtered entries. Select an unresolved photo and press **Space** to request an embedded preview. This reads the photo separately after verification.
5. After copying missing files manually, choose **Recheck unresolved** to focus on pending paths. The app rescans both sides to account for duplicates. **Fresh scan** starts a complete check without prior exclusions.

![Photo Transfer setup with two example camera folders and a single reorganized archive](docs/photo-transfer.png)

*Example setup with fictional paths. The star saves a destination shortcut. Presets and Try DCIM open the system folder picker for authorization.*

### Choose a policy

| Policy | Folder layout | Extra destination files |
| --- | --- | --- |
| **Superset** (default) | May change | Allowed |
| **Exact collection** | May change | Flagged |
| **Exact structure** | Each numbered pair must have matching relative file paths | Flagged |

Two cards can each contain a `DSC0001.ARW` of the same size. If the archive contains only one, Quick reports one missing file and one ambiguous assignment. Each destination file can satisfy only one original. Full can match renamed copies outside Exact structure.

Repeated hard links and skipped symlinks are reported. Overlap between sources and destinations invalidates the run. Checks cover regular files. Empty directories, permissions, extended attributes and resource forks are outside the comparison.

## Try a demo

From the repository root, run `Scripts/demo.sh`. It creates small synthetic files in a new temporary directory and prints two folder paths. Select those folders in **Folder Transfer** using **Superset**. In the picker, press **Command-Shift-G** to paste a path.

| Example | Quick | Full |
| --- | --- | --- |
| Reorganized file | Matched | Matched |
| Same name and size, different bytes | Matched | Different |
| Renamed copy | Missing | Matched |
| Truncated copy | Size mismatch | Size mismatch |
| Omitted file | Missing | Missing |

The demo uses plain text fixtures. It never opens your library. When finished, you can discard the generated demo directory in Finder.

## Privacy and limitations

History records the state seen during a scan. Reports contain full paths, volume identifiers and exclusions. **Export JSON** creates a new file inside the app container and reveals it in Finder. Keep reports private. See [storage and reporting](SECURITY.md) for details.

The Quick performance goal is under ten seconds for about 3,000 photos totaling 100 GB. The [local benchmark](ROADMAP.md#validation) uses sparse files and warm filesystem metadata. Real SD card speeds, physical ejection and Sony ARW preview compatibility remain unverified. Dedicated Video Transfer is planned.

## Development

[Contributing and tests](CONTRIBUTING.md) · [Roadmap](ROADMAP.md) · [Product specification](SPEC.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE) © 2026 Evan Kuo.
