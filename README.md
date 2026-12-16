<p align="center"><img src="Assets/AfterCopy.png" alt="" width="112" height="112"></p>

# AfterCopy

[![macOS checks](https://github.com/Sarcovora/AfterCopy/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/Sarcovora/AfterCopy/actions/workflows/checks.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

**Check that every photo made it from the card to your Mac, even after you reorganized the folders.**

AfterCopy compares files across one or more source and destination folders. It runs offline, uses the macOS App Sandbox, and requests read-only access to the folders you select. You handle copying in Finder.

[Install and update](#install-and-update) · [Choose a check](#choose-a-check) · [Try a demo](#try-a-demo) · [Contribute](CONTRIBUTING.md)

![AfterCopy’s Quick review showing two missing ARW files and one smaller destination copy](docs/review.png)

*Example with generated files. Of 24 originals, 21 matched by name and size, two were missing, and one copy was smaller. The smaller copy also appears as an unmatched destination extra.*

> [!IMPORTANT]
> Quick leaves file contents unread. Two files with different contents can pass Quick. Use **Full** to compare SHA-256 digests, review skipped files and errors, and keep independent backups. A match alone cannot tell you when it’s safe to erase a card.

## Install and update

**Developer preview · macOS 14 or later.** There is no prebuilt release yet. Both options below build the app on your Mac. Install Xcode or Apple Command Line Tools (Swift 5.10+, macOS SDK 14.4+) and Python 3. Run `xcode-select --install` in Terminal if you need Command Line Tools.

Pick one method so you always open the copy you updated.

### Homebrew

Use [Homebrew](https://brew.sh/) to track the latest development code on `main`. This project provides its own [tap](https://docs.brew.sh/Taps). Run these commands once in Terminal.

```sh
brew tap sarcovora/aftercopy https://github.com/Sarcovora/AfterCopy.git
brew install --HEAD sarcovora/aftercopy/aftercopy
aftercopy
```

Run `aftercopy` to launch. For Finder access, use the following command once to create a link in your personal Applications folder. The link follows upgrades. Skip this step if you already have a copy there.

```sh
mkdir -p "$HOME/Applications"
ln -s "$(brew --prefix)/opt/aftercopy/libexec/AfterCopy.app" "$HOME/Applications/"
```

**Update** by quitting AfterCopy and running the following commands. The [`--fetch-HEAD` option](https://docs.brew.sh/Manpage) checks for new commits. Updates are manual.

```sh
brew update
brew upgrade --fetch-HEAD sarcovora/aftercopy/aftercopy
aftercopy
```

### Download and drag to Applications

1. [Download the source ZIP](https://github.com/Sarcovora/AfterCopy/archive/refs/heads/main.zip) and double-click it in Finder. The ZIP contains source code. Build it once to create the app.
2. Open Terminal, type `cd ` with a trailing space, drag the extracted folder into Terminal, then press Return.
3. Run the following commands to build the signed app and reveal it in Finder.

   ```sh
   Scripts/package.sh
   open -R .build/AfterCopy.app
   ```

4. Drag **AfterCopy.app** into **Applications**, then open it there.

**Update** by quitting AfterCopy, downloading a fresh ZIP, rebuilding and replacing the old app in Applications. If you cloned the repository instead, run `git pull --ff-only` in the project directory before rebuilding.

When prebuilt versions are available on [GitHub Releases](https://github.com/Sarcovora/AfterCopy/releases), download the attached app ZIP for your Mac, extract it and drag **AfterCopy.app** to **Applications**. GitHub’s automatic **Source code** downloads still require building.

### Development

```sh
git clone https://github.com/Sarcovora/AfterCopy.git
cd AfterCopy
Scripts/package.sh
open .build/AfterCopy.app
```

The script signs the app locally. A bare `swift run AfterCopy` build lacks the sandbox permissions and disables verification. For the system Liquid Glass appearance on macOS 26, use Xcode 26 or newer.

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

## Project links

[Contributing and tests](CONTRIBUTING.md) · [Roadmap](ROADMAP.md) · [Product specification](SPEC.md) · [Security](SECURITY.md) · [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE) © 2026 Evan Kuo.
