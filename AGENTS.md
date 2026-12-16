# AfterCopy — Agent Instructions

Read SPEC.md before implementing. It is the product source of truth. User instructions override recommendations in it.

- Build a native macOS app named AfterCopy, prioritizing simple post-transfer verification, speed and data safety.
- Never delete, format, modify, or overwrite source or destination photographs. Test only against generated fixtures or explicitly approved test paths. Do not scan the user's real library or removable media without permission.
- Quick mode must not read file contents. Distinguish name/size matches from cryptographic verification in UI and history. Never silently suppress scan errors, exclusions, ambiguous matches or incomplete runs.
- Keep the matching engine independent of UI, testable, and shared between Photo Transfer and Folder Transfer.
- Release removable drive resources promptly, including on error/cancel. No persistent open file handles while idle.
- Use native Swift/SwiftUI and minimal dependencies unless a justified change is agreed. Follow existing repository conventions if present.
- Work in milestones from SPEC.md. Maintain ROADMAP.md with completed work, pending items, test results and decisions. Keep README.md updated with build/run instructions.
- Run available tests and builds after changes. Never claim unrun tests, actual SD card speeds, preview compatibility or eject behavior have been validated. Record blockers and remaining manual tests.
- Do not expand scope into photo management, editing, cloud services, or automatic imports. Video Transfer is a Coming Soon placeholder in MVP.
- Make local Git commits at meaningful checkpoints as work progresses. Use the user's default Git identity for author and committer. Do not add co-author trailers or assistant attribution.
