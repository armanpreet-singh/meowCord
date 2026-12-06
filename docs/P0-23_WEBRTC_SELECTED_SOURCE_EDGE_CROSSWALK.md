# P0.23 WebRTC Selected-Object Source-Edge Crosswalk

**Base main:** 4f488af0baf4a1c947ffecdab7f3eea678f54278  
**P0.21 graph artifact:** [15996936339](https://github.com/armanpreet-singh/meowCord/actions/runs/47669733641/artifacts/15996936339)  
**P0.22 final-link artifact:** [15999860894](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405/artifacts/15999860894)  
**Static library:** lib/webrtc.lib from WebRTC release webrtc-a545de4  
**Target:** x86_64-pc-windows-msvc

## 1. Objective

Join the P0.22 final-link symbol attribution records to the P0.21 explicit Ninja source-path candidates by the verified P0.20 archive-member path. This gives a bounded view of which captured source-edge candidates also have positive final-link symbol attribution in the LiveKit Windows executable map.

P0.23 does not expand Ninja rules, compile objects, fetch source files or prove exact upstream source revisions. It is an evidence crosswalk, not a complete source bill of materials.

## 2. Inputs and integrity

The exporter consumes three P0.20-P0.22 review records:

- `webrtc-static-member-buildgraph-crosswalk.csv`, with one row for every verified archive member and explicit source-path candidates from `desktop_capture.ninja`.
- `webrtc-linker-map-archive-members.csv`, with one row for every archive member and its P0.22 symbol-attribution status.
- `webrtc-linker-map-symbol-references.csv`, with per-symbol MSVC map rows and their exact, unique-basename or ambiguous resolution status.

The exporter requires equal archive-member row counts, unique member paths and a complete path join. P0.21 exact source-edge matches, basename-only source candidates and mixed candidates remain distinct output classifications. It verifies that the sum of per-member uniquely matched symbol references equals the count of symbol rows uniquely mapped to an archive member. Ambiguous symbol rows must not claim one member.

## 3. Join procedure

`scripts/windows/Export-WebRtcLinkerSourceCrosswalk.ps1`:

1. Validates required CSV fields and unique archive-member path keys.
2. Joins each P0.21 archive-member row to its P0.22 member evidence by normalized full archive-member path.
3. Preserves separate classifications for map attribution, ambiguous map basenames, no map symbol row, exact Ninja source-edge candidates, basename-only source candidates and no source edge in the captured fragments.
4. Exports a 3,156-row member crosswalk and a per-symbol file containing only map rows that resolve to an archive member with a source-path candidate.
5. Records aggregate metrics that separately count exact, basename-only and mixed source-edge candidates, and refreshes the compact review-package SHA-256 index after adding the P0.23 outputs.

Map rows expose object basenames rather than archive-relative paths. A source-edge row is joined only after P0.22 maps the object basename to one unique archive member. Duplicate basenames remain unresolved and are never guessed.

## 4. P0.22 baseline observed by P0.23

The exact-head LiveKit run [47676768405](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405) passed all workflow steps and uploaded the compact artifact [15999860894](https://github.com/armanpreet-singh/meowCord/actions/runs/47676768405/artifacts/15999860894). The artifact's 24-file SHA-256 manifest was independently verified with 24/24 matches.

P0.22 reported:

- 3,156 archive-member records.
- 52,441 parsed WebRTC symbol-reference rows.
- 47,506 symbol rows resolved to one archive member by unique basename.
- 4,935 symbol rows with ambiguous duplicate basenames.
- 1,883 archive members with unique map symbol attribution.
- 249 archive-member rows affected by ambiguous basename references.
- 1,024 archive members with no map symbol row.
- Zero map object references absent from the P0.20 archive inventory.

The MSVC map exposed no archive-relative object paths, so there were no exact-path member matches. The unique-basename and ambiguous classifications are retained separately.

The 54 P0.21 explicit `desktop_capture.ninja` source-path candidates intersect as follows:

- Five source-edge candidate objects have unique P0.22 map attribution, covering seven symbol rows and five distinct source-path candidates. In this P0.21 artifact all 54 source-path candidates are exact object-output edge matches; the exporter still distinguishes basename-only candidates if a future graph capture contains them.
- Forty-nine source-edge candidate objects have no map symbol row.
- The remaining map-attributed objects do not have explicit source edges in the captured `desktop_capture.ninja` fragment.

These counts do not mean the 49 objects were not linked. The map symbol tables are not a complete object-extraction trace.

## 5. Evidence boundaries

- A P0.22 map row is positive symbol-attribution evidence for an object from the native WebRTC sys archive. It is not a complete list of all extracted objects or all section contributions.
- A P0.21 source path is an explicit input on a captured Ninja object-output edge. It is a source-path candidate, not proof that the source was compiled in this application build.
- The link-to-source join is only as strong as the unique-basename member match. P0.22's ambiguous names are not assigned to one archive member. P0.21 exact source-path candidates are also kept separate from any basename-only source leads.
- The crosswalk does not fetch or hash source bytes, identify an exact upstream Git revision, prove full source closure, close license queue rows, determine notice completeness or approve redistribution.
- No missing map row or missing source-edge row is interpreted as proof of absence.

## 6. Acceptance

P0.23 CI acceptance requires:

- Successful PowerShell syntax validation and fixture tests.
- A complete one-to-one P0.21/P0.22 archive-member path join.
- Reconciliation of uniquely matched per-member symbol counts with P0.22 symbol rows.
- Explicit retention of ambiguous references and zero-row source candidates.
- A per-member source-edge/link-map crosswalk, a per-symbol source-candidate crosswalk and aggregate metrics.
- A refreshed SHA-256 manifest covering the complete compact review package.
