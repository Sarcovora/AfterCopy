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
Prepare a readable landing page, reproducible builds and checks, CI, contribution and privacy guidance, issue and PR templates. Before publication choose licensing, check tracked files and history for private data, capture demo screenshots from fixtures, establish reporting contact, sign and notarize releases and document tested configurations.

## Status · 2026-12-16

| Stage | Implemented | Next acceptance work |
| --- | --- | --- |
| 1 | Independent Swift core, cancellable POSIX traversal, identity checks, literal and NFC keys, consuming multiset buckets, filters, structure pairing, final file and directory checks | Test normalization variants across filesystems, large directory counts and rapid changes during I/O. Profile bulk attribute APIs on real devices. |
| 2 | Native sidebar, ordered pickers and drops, toolbar, settings, background progress and cancel, user-initiated DCIM lookup, unmount invalidation | Exercise hot unplug, drive reuse and aliases, idle ejection, slow I/O cancellation, small window and accessibility settings. |
| 3 | Explicit ImageIO preview with orientation, capture time and fallback, selection and exclusions, focused recheck, presets, history, Video placeholder | Validate Sony compression variants, Space and multi-selection, Finder reveal, relaunch persistence and history size. Consider history retention controls. |
| 4 | Fresh streamed SHA-256 with same-name preference, required metadata comparisons, JSON report export | Test concurrent edits during hashing, metadata differences and unsupported formats, consider portable digest manifests. Sampling and cache deferred. |
| 5 | Intentionally deferred | Revisit only after MVP validation. |
| Public release | README, contribution and security guides, issue and PR templates, macOS CI definition, local packaging | Run hosted CI, choose license and bundle ID, enable private reporting, add screenshots and icon, review tracked data, sign and notarize. |

## Validation

- macOS 26.4.1 arm64, Apple Swift 5.10, Command Line Tools SDK 14.4. Exact processor model unavailable. Debug and release builds passed. The Command Line Tools warn about XCTest paths. Checks uses no XCTest. Local app bundle passed plist lint and ad hoc signature verification.
- 26 release checks passed, including unreadable content in Quick, truncation, same-size changes, renames, aliases, multiplicity, Unicode case, hidden sidecars, paired roots, access denial, removed root, changed file, pre-cancellation, invalid ARW fallback, generated JPEG metadata, report serialization and exclusions.
- Quick release measurement on generated local sparse files, 3,000 per side, 99,999,999,000 logical bytes per side, 30 source and 100 destination subdirectories. Last two passes 0.0786 s and 0.0808 s. Timed verify() from root validation through final stat checks. Excludes fixture creation, UI and persistence. Both runs used freshly created trees with warm metadata. No physical card performance inferred.
- Launched the packaged app, inspected dark appearance and folder actions, confirmed disabled Verify before selection, Quick/Superset defaults, Folder scope and Command-comma. The complete review workflow and Liquid Glass rendering remain untested. Local SDK predates Liquid Glass. CI has not run.
- Real media protocol requires approved test paths. Record Mac model, card, reader, interfaces, filesystems, counts, logical bytes and directory depths. Compare first run after mounting and repeated runs separately on SD/exFAT, APFS SSD and external HDD. Time both core and visible completion. Verify Finder ejection after success, failure, preview dismissal and cancellation. Record other apps holding handles separately.

## Remaining engineering risks

History loads all JSON records into memory and queued writes may be interrupted by immediate termination. Benchmark long histories and add termination handling. A blocking OS or ImageIO call can delay cancellation. Snapshot checks cannot eliminate filesystem races. Measure before adding parallelism. No real media or personal library was scanned during development.

## Read-only checkpoint · 2026-12-16

- Enabled App Sandbox, read-only selections, runtime entitlement checks and exact signature validation. Isolated JSON export in the container. Previous unsandboxed history remains separate. Revisit upgrade migration before broad distribution.
- A live picker test exposed expired access after releasing original URLs. Fixed with ephemeral bookmarks. Retested the packaged app with generated source and destination folders. Both Quick and subsequent Full passed without reselecting.
- Debug and release built. All 76 extended release checks passed, including three controls that prove the detector catches changes. Generated HFS+ read-only disk image passed as source and destination and detached normally. Both permission-restricted and writable fixtures stayed unchanged. Signature and mutation API checks passed. CI now runs the extended suite. Hosted CI pending.
- Still pending physical locked SD testing per SECURITY.md, real ejection, Finder drag/drop grants, container export review and real Sony previews. No personal media scanned.

## Scope layout regression · 2026-12-16

Reproduced the blank-looking setup when expanding Photo scope. SwiftUI still exposed the controls to accessibility while oversized folder panels pushed them offscreen. The setup now scrolls within the detail pane and measures the expanded disclosure at its intrinsic height. Manually verified repeated expansion and collapse on Photo and Folder, switching workflows while expanded, and resizing Photo from 1050 × 700 to 870 × 622 and back. Check visible rendering in future UI regressions since accessibility alone missed this. Debug and release builds, signed sandbox check, source mutation guard and 57 standard fixture checks passed.
