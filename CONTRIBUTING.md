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

## Safety regression checks

Run `python3 Scripts/check-read-only.py` to scan Verification for common mutating APIs. Run `Scripts/package.sh` to build the app and verify its signed entitlements. Repeat the signature check with `Scripts/check-sandbox.sh`. Use `.build/release/Checks --read-only-image` for the extended suite. This requires permission to mount and detach a generated HFS+ disk image. The default suite uses generated writable and permission-restricted trees without mounting volumes. Neither command accepts personal media paths.

## Packaging and documentation

Run these commands from the repository root on macOS.

```sh
swift build
swift build -c release
python3 Scripts/check-read-only.py
.build/release/Checks
Scripts/package.sh --skip-build
open .build/AfterCopy.app
```

Use `Scripts/package.sh` without the flag when building the app directly. The packaging script converts `Assets/AfterCopy.png` to a multi-size ICNS with macOS tools. It embeds the icon and MIT notice before signing. Run `Scripts/check-sandbox.sh` to verify the packaged resources, signature and entitlement list.

Use `Scripts/demo.sh` to reproduce the examples in the [README](README.md#try-a-demo). Keep screenshots free of real paths and volume names. Check Scope expansion and collapse in both transfer views, including at the smallest supported window size. Inspect the rendered window, since accessibility can still list offscreen controls.

## Pull requests

Keep changes focused, document user-visible behavior in [the changelog](CHANGELOG.md), and list any remaining manual tests. Review staged files for local exports and credentials. Check the email in your Git author identity before publishing commits. This project uses the [MIT License](LICENSE).
