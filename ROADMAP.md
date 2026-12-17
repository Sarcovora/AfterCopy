# AfterCopy implementation plan

Work in dependency order. Gate each milestone on generated fixture checks and a Mac build. Hardware acceptance stays separate.

1. Build a Swift package with an independent Verification target. Enumerate iteratively, check device/inode for aliases, record skipped entries, use byte keys and consuming dictionary buckets. Exercise union roots, paired structure, ambiguity, cancellation and filters. Measure release end-to-end on nested synthetic trees.
2. Connect one background worker to a native sidebar and ordered folder pickers, drops, progress, cancellation and results. Observe mounts and invalidate affected sessions. Verify idle and cancellation ejection on real media before release.
3. Add explicit review actions, lazy ImageIO previews, exclusion audit and incremental review, local history and presets. Validate keyboard use and real ARW variants. These three stages form MVP.
4. Add streamed SHA-256 with change detection, metadata evidence and manifest export. Consider sampling or caching only after profiling and defining evidence/version semantics.
5. Future product work includes independent backup groups, recovery, archive checks and video. Keep video a placeholder and all verification read-only for MVP.

## Architecture review

Use SwiftPM and Apple frameworks, no database dependency initially. Batch local JSON per run, revisit SQLite if loading histories becomes expensive. Single serial traversal bounds I/O even on shared physical disks. File identity is separate from literal name equality. Preserve nanosecond timestamps for change checks. Paths are transient selection data, not access grants. The packaged app holds ephemeral read-only bookmarks in memory. Signing and distribution remain separate. No metadata snapshot proves bytes or guarantees a stable filesystem.

## Public repository
The public source repository is [Sarcovora/AfterCopy](https://github.com/Sarcovora/AfterCopy). The current developer preview builds locally. A downloadable production release still needs hardware acceptance, distribution signing and notarization.

## Status · 2026-12-16

| Stage | Implemented | Next acceptance work |
| --- | --- | --- |
| 1 | Independent Swift core, cancellable POSIX traversal, identity checks, literal and NFC keys, consuming multiset buckets, filters, structure pairing, final file and directory checks | Test normalization variants across filesystems, large directory counts and rapid changes during I/O. Profile bulk attribute APIs on real devices. |
| 2 | Native sidebar, ordered pickers and drops, toolbar, settings, background progress and cancel, user-initiated DCIM lookup, unmount invalidation | Exercise hot unplug, drive reuse and aliases, idle ejection, slow I/O cancellation, small window and accessibility settings. |
| 3 | Explicit ImageIO preview with orientation, capture time and fallback, selection and exclusions, focused recheck, presets, history, Video placeholder | Validate Sony compression variants, Space and multi-selection, Finder reveal, relaunch persistence and history size. Consider history retention controls. |
| 4 | Fresh streamed SHA-256 with same-name preference, required metadata comparisons, JSON report export | Test concurrent edits during hashing, metadata differences and unsupported formats, consider portable digest manifests. Sampling and cache deferred. |
| 5 | Intentionally deferred | Revisit only after MVP validation. |
| Public release | MIT license, README with examples, demo, contribution and security guides, issue and PR templates, hosted CI, local packaging and app icon | Confirm private reporting, choose a distribution bundle ID and migration plan, validate hardware, sign and notarize. |

## Validation

- macOS 26.4.1 arm64, Apple Swift 5.10, Command Line Tools SDK 14.4. Exact processor model unavailable. Debug and release builds passed. The Command Line Tools warn about XCTest paths. Checks uses no XCTest. Local app bundle passed plist lint and ad hoc signature verification.
- 26 release checks passed, including unreadable content in Quick, truncation, same-size changes, renames, aliases, multiplicity, Unicode case, hidden sidecars, paired roots, access denial, removed root, changed file, pre-cancellation, invalid ARW fallback, generated JPEG metadata, report serialization and exclusions.
- Quick release measurement on generated local sparse files, 3,000 per side, 99,999,999,000 logical bytes per side, 30 source and 100 destination subdirectories. Last two passes 0.0786 s and 0.0808 s. Timed verify() from root validation through final stat checks. Excludes fixture creation, UI and persistence. Both runs used freshly created trees with warm metadata. No physical card performance inferred.
- Launched the packaged app, inspected dark appearance and folder actions, confirmed disabled Verify before selection, Quick/Superset defaults, Folder scope and Command-comma. The complete review workflow and Liquid Glass rendering remain untested. Local SDK predates Liquid Glass. [Hosted CI passed on c53c265](https://github.com/Sarcovora/AfterCopy/actions/runs/49898427290).
- Real media protocol requires approved test paths. Record Mac model, card, reader, interfaces, filesystems, counts, logical bytes and directory depths. Compare first run after mounting and repeated runs separately on SD/exFAT, APFS SSD and external HDD. Time both core and visible completion. Verify Finder ejection after success, failure, preview dismissal and cancellation. Record other apps holding handles separately.

## Remaining engineering risks

History loads all JSON records into memory and queued writes may be interrupted by immediate termination. Benchmark long histories and add termination handling. A blocking OS or ImageIO call can delay cancellation. Snapshot checks cannot eliminate filesystem races. Measure before adding parallelism. No real media or personal library was scanned during development.

## Read-only checkpoint · 2026-12-16

- Enabled App Sandbox, read-only selections, runtime entitlement checks and exact signature validation. Isolated JSON export in the container. Previous unsandboxed history remains separate. Revisit upgrade migration before broad distribution.
- A live picker test exposed expired access after releasing original URLs. Fixed with ephemeral bookmarks. Retested the packaged app with generated source and destination folders. Both Quick and subsequent Full passed without reselecting.
- Debug and release built. All extended release checks passed, including three controls that prove the detector catches changes. Generated HFS+ read-only disk image passed as source and destination and detached normally. Both permission-restricted and writable fixtures stayed unchanged. Signature and mutation API checks passed. CI now runs the extended suite. Recheck hosted CI after workflow changes.
- Still pending physical locked SD testing per SECURITY.md, real ejection, Finder drag/drop grants, container export review and real Sony previews. No personal media scanned.

## Scope layout regression · 2026-12-16

Reproduced the blank-looking setup when expanding Photo scope. SwiftUI still exposed the controls to accessibility while oversized folder panels pushed them offscreen. The setup now scrolls within the detail pane and measures the expanded disclosure at its intrinsic height. Manually verified repeated expansion and collapse on Photo and Folder, switching workflows while expanded, and resizing Photo from 1050 × 700 to 870 × 622 and back. Check visible rendering in future UI regressions since accessibility alone missed this. Debug and release builds, signed sandbox check, source mutation guard and 57 standard fixture checks passed.


## Public source checkpoint · 2026-12-16

- Added the MIT license to the source and signed app, a changelog, a temporary demo tree, example views rendered with fictional paths, and an app icon generated from the supplied pink folder PNG. The README uses that same source PNG.
- Checked the clean source build with Swift 5.10 and ran the 57 standard fixture checks. Checked all ten ICNS representations, plist reference, bundled license, signed sandbox and read-only source guard. Ran Quick and Full on the demo and confirmed the five documented outcomes.
- Reviewed tracked history for common private paths and credential patterns. Existing Git identity metadata remains in commits. Recheck privacy before sharing new screenshots or reports. The updated Actions workflow still needs its first hosted run.

## macOS icon sizing

The README retains the original supplied PNG. The app uses an edge-to-edge adaptation in `Assets/AppIcon.png`. During packaging SwiftUI draws the artwork inside one continuous rounded square on the macOS 824/1024 grid. Refreshing the bundle timestamp after signing resolved a stale placeholder icon in the build directory. Verified the rebuilt app in the macOS 26.4.1 About panel with a single cream tile and no gray surround. The signature, sandbox permissions and 57 standard checks passed.

## Installation and updates

- Added a HEAD-only Homebrew formula in the project repository and documented installing, launching and updating from main. The optional Finder link points through Homebrew's stable opt path. Documented ZIP builds, manual replacement and the future prebuilt path separately.
- GitHub listed no releases. Tested formula parsing with Homebrew 7.0.21 and staged the existing signed app in a temporary prefix, checking the launcher permissions and bundle signature. After publication, verify a clean tap install and a subsequent HEAD upgrade on a Mac. No live Homebrew install or upgrade performed.

## Verification progress counts

Scanning reports entries seen while the total is unknown. After scanning, the app shows completed and total file counts for comparison preparation and final file checks. Matching and final folder checks show their own phases. The fixture suite checks that counts start at zero, advance monotonically and reach the discovered total.
