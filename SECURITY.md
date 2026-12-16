# Safety and private reporting

This developer preview has no supported production release. Treat an incorrect success, unexpected write, privacy leak or persistent drive handle as a priority issue. Preserve originals and stop relying on the affected result.

Do not post private paths, exports, images or sensitive reproduction details in public issues. If the repository offers private vulnerability reporting, use it. Otherwise request a private reporting channel from the maintainer without disclosing details. Use synthetic examples.

AfterCopy runs locally without an app sandbox. Select trusted, stable directories. File identity and timestamp checks can detect many concurrent changes, but filesystem traversal is not atomic. A completed comparison cannot detect damage already present in the originals.
