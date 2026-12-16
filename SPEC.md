# AfterCopy — Product Specification

## Product intent
A native, offline macOS post-transfer verification utility. The user manually copies and reorganizes files in Finder, then checks that all intended originals exist at the destination. Never become a photo importer, editor, or library manager. Primary hardware: Apple Silicon Mac, Sony ARW files, SD cards, external SSDs and HDDs. Typical transfers 10–200+ GB; thousands of files. No account, subscription, or internet requirement.

## Navigation and workflows
- Photo Transfer: select one or more source roots (usually SD card DCIM folders) and one or more destination roots (often PhotoRAWs or trip folders). Recursively enumerate. Default to Quick and Superset. Review missing or mismatched photos with embedded JPEG previews; mark exclusions explicitly. Select folders with native picker, support drag/drop and saved destination presets.
- Folder Transfer: same engine, any file type, Mac-to-external-drive or arbitrary folders. Ignore directory hierarchy by default. Support superset, exact collection and exact relative structure policies. Include sidecars and documents. Show extra files separately when relevant.
- Video Transfer: visible Coming Soon section only; future Sony PRIVATE/M4ROOT/CLIP support, video previews and sidecars. Generic Folder Transfer can already check video files.
- History: local records of date, roots, volume identity, mode, policy, counts, bytes, duration, errors, exclusions and matched paths. Clearly historical, not a current assertion. Optional manifest export later.
- Settings: default mode, destination presets, extension filters, visibility rules.

## Verification modes
1. Quick (default): exact basename and byte size from filesystem metadata, no reading file contents. Case-sensitive literal names by default, with an explicit optional normalization policy. Modification time optional, not required because copies and FAT/exFAT timestamp granularity differ. Detect filename matches with differing sizes. Never label as content verified. Intended target 5–10 seconds for approximately 100 GB / 3,000 RAW files across selected roots on representative hardware; not a guarantee for arbitrary directory counts or slow disks.
2. Metadata (secondary): Quick plus selected embedded EXIF fields such as capture time, camera identity where available, and dimensions. For unsupported files or absent metadata, clearly show unavailable or inconclusive; do not silently claim stronger confidence.
3. Sampled (later): Quick plus deterministic sample hashes (e.g. first/middle/last 64 KiB, with offsets and algorithm version recorded; handle small files). Not a proof of equality and may be slower on HDDs.
4. Full: streamed SHA-256 via CryptoKit initially; optional BLAKE3 after benchmarking. Filter candidates by size, prioritize same names, support renamed byte-identical files. No cache in fresh mode. Full reads cannot meet ten-second target on ordinary SD cards. Metadata edits inside RAWs can legitimately change hashes. Identical bytes do not establish original validity or future storage health.

## Matching semantics
Treat source and destination roots as unions, deduplicate repeated/overlapping root paths, and reject accidental source/destination overlap (including aliases to the same files). Do not follow symlink directories by default; make skipped entries visible. Define identity key per mode. For Quick: (basename, exact size). Use multiset counts by default: destination multiplicity must cover source multiplicity. Do not allow one file to satisfy several independent source entries. If duplicate quick keys make identity ambiguous, show ambiguity and allow escalation to Full; do not claim content equality. Exact collection requires equal multisets, superset requires destination multiplicities >= source, exact structure uses paired roots and relative path keys (explicit pair mapping for multiple roots). Full may also offer optional content-set semantics for intentional deduplication. Show missing, extra, size mismatch, ambiguous, excluded, unreadable, skipped and matched-at-selected-level states. Never silently ignore inaccessible folders, scan errors, changing files, disconnects or cancellations. Exact structure compares files; empty-directory checking is optional and must be explicit. Hidden/system metadata exclusions must be explicit; Folder Transfer defaults to all regular files, Photo Transfer defaults to ARW and common photo formats with selectable filters. Report out-of-scope entries separately when practical.

## Performance
Quick enumeration should be O(N+M) expected time, using destination dictionary of keys to candidate records and multiplicities. Use efficient bulk filesystem metadata enumeration (Foundation URL resource keys or benchmark lower-level alternatives), background tasks, bounded concurrency per physical volume; avoid random I/O on SD/HDD. No EXIF reads, thumbnails, full hashes, or per-file database writes on Quick critical path. Batch progress updates and persistence. Lazy preview generation starts after results. Provide cancel and phase/elapsed/file-count progress. Benchmark cold and warm runs independently with real SD/exFAT, APFS and external HDD where available; synthetic tests with thousands of files and representative nesting. Report hardware, file count, bytes and timing; do not assert target achieved without real measurements. Full hashing reads in chunks and detects files changed during reading by rechecking metadata. Quick checks are snapshots, not atomic filesystem transactions.

## Review UI
Native Mac sidebar; setup with source/destination folder lists, mode selector and policy, progress, results with counts and a clear confidence label. Missing photos grid/list, lazy embedded JPEG extraction (test ImageIO and ARW embedded preview extraction; ExifTool fallback if needed, no external process per file if avoidable), orientation handling, spacebar large preview, keyboard navigation, multiselect, capture time and file size. Preview failure must not prevent verification; show fallback icon and Reveal in Finder. Exclude individually or in bulk, undo exclusions, retain reasons optionally. Reverify unresolved files after manual copying; distinguish incremental recheck from complete new scan. Drag to Finder and explicit copy recovery are later enhancements; never overwrite and verify copied result. No automatic deletion or formatting. Previews and history stored on Mac, not removable drives.

## Removable storage lifecycle
Use NSWorkspace mount/unmount notifications or Disk Arbitration where needed. Suggest detected DCIM folders; never auto-scan without consent. No persistent file descriptors, directory enumerators, preview streams or security-scope access while idle. Release handles and stop security-scoped access on success, error and cancellation. Ejecting a card must not require quitting AfterCopy. Active I/O can temporarily block ejection; cancel must promptly release owned resources. On unmount, invalidate active session if necessary and clear live source state, preserving history. Do not claim control over other apps' ejection blockers.

## Architecture proposal
Swift + SwiftUI, AppKit for Finder integration and native selection, Swift Concurrency, CryptoKit, ImageIO/Quick Look, local SQLite or equivalent persistence. Use security-scoped bookmarks only if sandboxed; validate stale bookmarks and release access. Separate platform-neutral matching logic from scanner, hashing, thumbnail, volume-monitor, persistence and UI layers. Prefer native APIs and minimal dependencies. Consider Xcode project or Swift package with testable core. No need for cross-platform support initially.

## Milestones
1. Testable core scanner, Quick matcher, policies, multiple roots, errors, cancel and benchmarks.
2. Native app with Photo/Folder setup, progress/results, SD detection and safe ejection lifecycle.
3. ARW embedded previews, exclusions, recheck, history and presets; visible Video Coming Soon section. These first three milestones constitute MVP.
4. Full and Metadata modes, sampled mode if useful; manifest export and optional cache (cached vs fresh explicitly differentiated).
5. Video workflow, backup destination groups, safe explicit recovery and archive integrity checks.

## Acceptance tests
Reorganized nesting; unrelated destination extras; missing and truncated files; same-name same-size different content (Quick limitation, Full catches); renamed identical file (Quick unmatched, Full matches); duplicate names/sizes and multiplicity; overlapping roots and same-volume aliases; inaccessible directory; disconnect and cancellation; empty selection; filters; hidden files and sidecars; symlink handling; Unicode/case names; changing files; ARW preview failure; history and exclusions; idle app does not hold removable drive open. Unit tests and integration fixtures required. Real hardware performance and eject tests must be marked pending until run on Mac with physical devices.

## Decisions and open questions
Native Swift is a recommendation, not a user-mandated technology. Quick filename+size is the default proposed interpretation of metadata matching. Strict mode and duplicate handling are conservative engineering defaults. Sampled mode and explicit recovery are optional later work. Preview extraction approach must be validated on real Sony ARW compression variants. Only local synthetic results have been measured. See ROADMAP.md for the setup and limits.

## Implementation decisions · 2026-12-16

- SwiftPM, macOS 14+, native system appearance and unified toolbar. Follow system accessibility and Liquid Glass preferences through standard controls. Validate using an SDK 26+ build on macOS 26.
- Quick uses literal UTF-8 from directory entries, with opt-in NFC normalization. Both workflows include hidden entries by default. Repeated physical file identities on one side are skipped explicitly. Opposite-side aliases invalidate a run.
- Exact structure pairs roots by display order and rejects overlapping pairs. Recheck rescans all candidates and narrows reported source results to unresolved paths. Exclusions annotate a single run.
- Local JSON report per run. Export is a report, without a reusable digest database. Metadata currently requires original capture time, TIFF camera model, width and height.
- Keep public-facing build, test, safety and contribution documentation current. See ROADMAP.md for release gates and pending hardware validation.

## Read-only release gate

Package the native app with App Sandbox and read-only user-selected file access. Disable verification in unprotected builds. Use ephemeral in-memory bookmarks, stop access after each operation and reject stale or moved selections. Presets and DCIM suggestions open the folder picker. Keep history and new exports in the app container. Reveal exports in Finder. Require automated integrity checks across modes, signed entitlement validation and the physical write-protection test documented in SECURITY.md before release.
