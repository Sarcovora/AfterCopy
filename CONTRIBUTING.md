# Working on AfterCopy

Read [SPEC.md](SPEC.md) and [AGENTS.md](AGENTS.md) before making changes. Keep the verification contract explicit and include a generated regression case whenever results change.

## Where to start

| Area | Files |
| --- | --- |
| Scope, results and confidence | Sources/Verification/Models.swift |
| Directory traversal, identity, cancellation | Sources/Verification/Scan.swift |
| Candidate grouping and multiplicity | Sources/Verification/Match.swift |
| ImageIO and CryptoKit | Sources/Verification/Evidence.swift and Preview.swift |
| Window, state, storage and review | Sources/AfterCopy |
| Integration checks and benchmark | Sources/Checks/main.swift |

Build debug and release, run `.build/release/Checks` as a regular user, then run `Scripts/package.sh`. Checks is a standalone executable so Command Line Tools users can run the same suite as CI. A failed assertion exits unsuccessfully. The suite creates its own temporary trees. Use a sparse-capable local volume for the benchmark. Never test against personal libraries or removable media without explicit approval.

For UI work, exercise both workflows, small windows, keyboard navigation, VoiceOver and appearance settings. Include fixture-only screenshots and the SDK version. Mark anything untested. Update the roadmap and README when assumptions change.

## Reporting a problem

Give the smallest fictional folder tree that reproduces the issue, including sizes, mode, policy, expected result and observed result. For performance include Mac, OS, build configuration, filesystem, reader, file and directory counts, and separate first and repeat runs. Redact paths, serial numbers, embedded metadata and volume names. Follow [SECURITY.md](SECURITY.md) for sensitive reports.
