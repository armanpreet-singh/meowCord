# P0.26 Selected WebRTC Source Include Inventory

**Upstream repository:** [livekit/libwebrtc](https://github.com/livekit/libwebrtc)
**Immutable source commit:** [a545de45259b47dfac5f3635863e47cb601f1bb2](https://github.com/livekit/libwebrtc/commit/a545de45259b47dfac5f3635863e47cb601f1bb2)
**Prior source identity evidence:** P0.24, docs/P0-24_WEBRTC_SELECTED_SOURCE_EVIDENCE.md
**Prior object/build graph evidence:** P0.23 and P0.25

## 1. Objective

Capture every textual #include and #include_next directive appearing in the five immutable source files selected by P0.23 and pinned by P0.24. Retain source line numbers, literal delimiter form, unresolved/macro operands and the surrounding textual preprocessor conditional stack.

This is a direct-source lexical inventory only. It does not attempt to resolve headers or build a complete source dependency closure.

## 2. Inputs and identity checks

The exporter consumes webrtc-selected-source-file-evidence.csv from P0.24 and requires exactly five SELECTED_SOURCE_FILE records plus the three root legal/attribution reference rows.

For each selected source file, the exporter downloads from the immutable commit URL and rechecks:
- Exact source path, repository and immutable commit.
- Byte size against P0.24.
- SHA-256 against P0.24.
- Git blob SHA-1 against P0.24 and the five pinned expected Git blob identities.

Fixture mode reads local synthetic files but still verifies size, SHA-256 and Git blob identity against its fixture evidence rows. Fixture mode cannot create production source provenance.

## 3. Outputs

The exporter creates:
- webrtc-selected-source-includes.csv: ordered textual include occurrences, source hashes, line numbers, include/include_next, quoted/angle/macro operand classification, raw operand, conditional nesting and explicit NOT_RESOLVED status.
- webrtc-selected-source-include-summary.csv: one count row per selected translation unit, including quoted, angle, macro/unresolved, conditional and include_next totals.
- webrtc-selected-source-include-summary.md: aggregate and per-file counts, interpretation and evidence limitations.

The three outputs are copied into the compact review-package and review-package-sha256.csv is regenerated to cover the complete package.

## 4. Parser behavior

The parser scans source lines in original order. It recognizes line-oriented #include and #include_next forms with optional whitespace between the hash and directive name. Literal quoted and angle-bracket operands are distinguished. Other operands are retained as MACRO_OR_UNRESOLVED rather than guessed.

The parser tracks nested #if, #ifdef and #ifndef directives, updates the current textual branch at #elif and #else, and pops the stack at #endif. It preserves the source line number and condition stack associated with each include.

## 5. Evidence boundaries

- No preprocessor expression is evaluated. An include inside a conditional is recorded whether or not that condition is active in the Windows build.
- Macro include operands are retained but not expanded.
- Include search paths and compiler-specific semantics are not resolved. Quote syntax is not proof that a dependency is project-local; angle syntax is not proof that a dependency is an operating-system header.
- No included header is fetched or recursively scanned. No transitive include closure is claimed.
- P0.25 target-wide generated dependency groups remain separate from this lexical source inventory.
- Per-file compiler depfiles and the root cxx toolchain rule definition remain unavailable in the pinned archive fragments.
- The P0.23/P0.24/P0.25 source/object association is not proof that these exact source bytes were compiled into the archived objects.
- Include names are not license conclusions and do not establish completeness or redistribution rights.

## 6. Acceptance

P0.26 automated acceptance requires all five pinned source identity checks to pass; a synthetic fixture to cover quoted, angle, macro/unresolved, include_next and nested conditional directives; stable line/occurrence ordering; correct per-source and aggregate counts; a negative source mutation that must be rejected; and independent manifest size/SHA-256 verification in the fixture and production artifact.
