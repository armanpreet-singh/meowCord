# meowCord Development Handoff

**Last reviewed:** 2026-12-30
**Repository:** https://github.com/armanpreet-singh/meowCord
**Default branch:** `main`
**Latest verified main tip:** `ec3089582b78a9d72eff53bffd6c996d21b795ce` (PR #166 documentation checkpoint merge, 2026-12-30 06:51:50 UTC).
**Latest relevant mainline merge:** PR [#166](https://github.com/armanpreet-singh/meowCord/pull/166), P0.134 post-merge checkpoint reconciliation, merged as `ec3089582b78a9d72eff53bffd6c996d21b795ce`.
**Current phase:** Phase 0, Windows technical validation, dependency provenance, and merge-governance hardening.
**Current implementation branch:** `feat/p0-135-spdx-catalogue-byte-limit`, based on main at `ec3089582b78a9d72eff53bffd6c996d21b795ce`.
**Last completed merged implementation slice:** P0.134, reject excess unique SPDX catalogue rows before lookup-map growth. P0.120-P0.134 is merged.
**Latest implementation commit:** `0d00c38cda8a45925ce5792321f57fcb62c37ef9` (P0.135 serialized catalogue byte ceiling).
**Current PR:** [#167](https://github.com/armanpreet-singh/meowCord/pull/167), open and not draft; exact-head validation is pending.
**Current project status:** P0.135 caps serialized SPDX catalogue input at 65,536 UTF-8 bytes before parsing. The pinned catalogue is 17,713 bytes. Regression tests cover multibyte byte counting, the exact limit boundary and the pinned-file bound. PR #167 includes the Rust implementation plus the README, architecture spec and roadmap updates. P0.3 physical two-client voice acceptance is still partial and explicitly deferred at the owner's request; P0.4 remains blocked. Third-party P1 human license reviews and production Slint attribution remain open.

## P0.110 post-PR #159 checkpoint reconciliation (2026-12-28)

- **Mainline history:** PR [#159](https://github.com/armanpreet-singh/meowCord/pull/159) merged 2026-12-27 04:22:44 UTC as `76f4c0afad6be5133fa0f55b2c9737e34df7f261`. Its three-file change is documentation-only: P0.84 evidence, P0.95 evidence and the P1 human-review index. The next commit, `2df928e06a925ea9cd1379b1196eded019addb5e`, changes only `GPT_new-session.txt`.
- **Dependency License Inventory:** post-merge run [52056248976](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248976) passed all 295/295 job steps. Artifact [17954049767](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248976/artifacts/17954049767), 18,687,688 bytes, GitHub SHA-256 `7baf725da7c1ef95fdb6357192ef9c5f71a0a6cd6b2850a5c18334760917d208`, was downloaded independently on 2026-12-28; local SHA-256 matched and ZIP integrity passed.
- **Inventory comparison:** compared with the prior main artifact [17906353315](https://github.com/armanpreet-singh/meowCord/actions/runs/51934028705/artifacts/17906353315), the 839 `dependency-license-inventory.csv` rows and all 839 `package-license-review-queue.csv` rows are identical. Queue counts remain 45 P1, 88 P2 and 706 P3; every row remains OPEN. No candidate, classification or human disposition changed. The run verified 1,389 package license/notice evidence files, 167 broad all-features/all-target native build/link metadata records and 92 target-filtered Windows x64 MSVC records.
- **LiveKit Windows:** post-merge run [52056248943](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248943) passed all 31/31 job steps. It covered formatting, locked MSVC check/tests, environment preflight, Clippy, release linking, DLL import validation and the recorded WebRTC provenance checks. This automated result is not evidence of a successful two-client room join or audible bidirectional playback.
- **Physical acceptance deferral:** on 2026-12-28 the project owner requested postponing the remaining P0.3 physical two-client voice and lifecycle checks. No such test was attempted in this task. P0.3 remains partial; P0.4 remains blocked until those checks are completed.
- **P1 review boundary:** all four zero-package-candidate records remain OPEN, as do all other P1 rows. No SPDX operator, package license choice, notice obligation, compatibility determination or redistribution approval was inferred.
- **Task scope and files:** P0.110 updates only `docs/DEVELOPMENT_HANDOFF.md`, `ROADMAP.md` and `docs/P1_HUMAN_LICENSE_REVIEW_INDEX.md`. No Rust source, Cargo manifest, lockfile, dependency, workflow or runtime behavior changed. No new tests were run or workflows triggered for this documentation update.
- **Branch:** `docs/p0-110-post-p159-checkpoint`, based on main tip `2df928e06a925ea9cd1379b1196eded019addb5e`. The PR has intentionally not been opened so that PR-triggered checks are not started while testing is deferred.

## P0.111 Slint AboutSlint attribution surface (2026-12-28)

- **Decision source:** The owner-approved Slint route is already recorded in `docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md` and `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`: Slint 1.19.1 under the Royalty-free Desktop, Mobile, and Web Applications License 2.0. The remaining engineering requirement is to provide the accessible attribution surface; this task does not revisit or alter the licensing decision.
- **Implementation:** `poc/slint-tokio-windows/ui/main.slint` imports `AboutSlint` from the pinned Slint `std-widgets.slint`, adds a top-level Help menu and an `About meowCord` screen, and provides a Back button to return to the Tokio task screen.
- **Documentation:** `poc/slint-tokio-windows/README.md` documents the menu route and adds it to the manual acceptance checklist. `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md` records that this is a PoC-only implementation and not proof that the future production client satisfies the binary-distribution gate.
- **Scope:** No crate or dependency was added; Slint is already pinned to 1.19.1. No Cargo manifest, Cargo.lock, Tokio lifecycle code, LiveKit code or workflow definition was changed.
- **Validation:** Not run by owner request. The Slint UI has not been compiled or manually exercised in this task. No PR was opened and no workflow was triggered. The existing Slint Windows workflow is configured to run on PR changes to `poc/slint-tokio-windows/**`; opening the PR while tests remain postponed would start validation, so the branch remains unmerged.
- **Branch:** `feat/p0-111-slint-aboutslint-attribution`, stacked on `docs/p0-110-post-p159-checkpoint`. The feature branch must remain a draft/dependent branch until the P0.110 parent is merged, then be retargeted to `main`.
- **Distribution boundary:** The attribution UI in this PoC does not alone satisfy the future production-binary requirement. Retain this accessible top-level About route in the integrated production client, or place the Slint badge clearly on the public download page before distributing binaries.

## P0.112 Slint evidence and decision-status reconciliation (2026-12-29)

- **Decision status:** P0.96's previous statements that no Slint route had been selected and that P0.83 was blocked were stale. P0.83 and `docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md` record the owner-approved Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 route for Slint 1.19.1 integrated into the desktop application. MeowCord-authored code and the two repository-owned PoCs remain MIT-licensed.
- **Package review boundary:** All thirteen Slint custom-reference package rows remain `P1 / OPEN`. The project-level route selection does not alter raw Cargo expressions, select terms on behalf of each package, resolve third-party notice obligations, or establish blanket legal compatibility. P0.96 remains provenance evidence, not legal approval.
- **Attribution boundary:** P0.111 adds `AboutSlint` behind Help → About meowCord in the existing Slint/Tokio PoC. It has not been compiled or manually exercised because testing is postponed. Before production binary distribution, preserve the accessible AboutSlint route in the integrated client or display the attribution badge clearly on the public download page.
- **Acceptance status:** P0.2 manual Slint/Tokio GUI acceptance passed on the Windows 10 Enterprise laptop on 2026-12-23. P0.3 remains partial; the two-client voice and remaining lifecycle checks were postponed on 2026-12-28. P0.4 remains blocked.
- **Scope:** P0.112 changes only `docs/P0-96_SLINT_1_19_1_LICENSE_SOURCE_EVIDENCE.md`, `docs/P1_HUMAN_LICENSE_REVIEW_INDEX.md`, `ROADMAP.md`, and this handoff. No source code, dependency, manifest, lockfile, workflow, raw package license expression, or queue disposition changed.
- **Validation and branch:** Documentation-only update on `docs/p0-112-slint-license-status-reconciliation`, stacked on P0.111 and P0.110. No tests were run, no Actions workflow was started, and no PR was opened while testing remains postponed.

## P0.113 Slint 1.19.1 human review worksheet (2026-12-29)

- **Deliverable:** Added `docs/P0-113_SLINT_1_19_1_HUMAN_REVIEW_WORKSHEET.md` with a reviewer-scope record, owner-selected route context, evidence references, all thirteen package names/version/subdirectories/archive hashes, target-specific dependency-closure context, six `custom-build` signals, and blank per-package disposition fields.
- **Review boundary:** All thirteen Slint rows remain `P1 / OPEN`. The worksheet does not alter raw Cargo license expressions, select a package grant, decide redistribution compatibility, or authorize binaries. It asks the reviewer to map the 43 captured license/notice evidence entries to exact package paths and determine the applicable notice/attribution obligations.
- **Documentation links:** Added the worksheet to P0.96, the P1 human review index, and the roadmap.
- **Scope:** Documentation only. No package source, manifest, lockfile, dependency, workflow, SPDX expression, queue state, or legal disposition changed.
- **Validation and branch:** Committed on `docs/p0-113-slint-human-review-worksheet`, stacked on P0.112. No tests were run, no Actions workflow was started, and no PR was opened while testing remains postponed.

## P0.114 Rust-first application and tooling language strategy (2026-12-29)

- **Repository baseline:** Complete Git tree at P0.113 head `aec3bc92c792fef6caa296af0e0efaaa7c0956d7`: 535 tracked files, 384 `.ps1` scripts (383 under `scripts/windows/`, one under the LiveKit PoC), three `.rs` files (two PoC entrypoints and one build script), one `.psm1` shared module, and 28 workflow `.yml` files. PowerShell filename roles: 167 Export, 177 Test, 36 Invoke and four other entrypoints; 364 filenames include Evidence.
- **Decision:** Rust owns the product and reusable deterministic/cross-platform engineering logic. PowerShell remains for Windows host integration, MSVC/Windows SDK/native checks, interactive physical acceptance and thin Windows adapters. GitHub Actions remains orchestration. Historical evidence scripts are retained as reproducibility assets; no blanket rewrite or deletion.
- **Migration sequence:** First map workflow consumers, inputs, outputs, shared helpers and artifact contracts. Then select the smallest reusable vertical slice for a Rust core/CLI, preserve stable CSV/artifact contracts, and retain PowerShell wrappers until exact-output parity and Windows/cross-platform validation pass.
- **Dependency caution:** No new Rust tooling crate or dependency is added in P0.114. Reuse/compatibility must be assessed first; any new third-party dependency requires provenance and human-review treatment.
- **Testing and code:** Documentation-only decision. No PowerShell or Rust source changed, no migration started, no tests run, no Actions workflow started and no PR opened while testing is postponed.
- **Canonical strategy:** `docs/architecture/TOOLING_LANGUAGE_STRATEGY.md`; summary also added to `docs/architecture/TECHNOLOGY_EVALUATION.md` and `ROADMAP.md`.

## P0.115 Tooling call graph and artifact contract inventory (2026-12-29)

- **Deliverable:** Added `docs/architecture/TOOLING_CALLGRAPH_AND_CONTRACT_INVENTORY.md`. It maps the 28 workflow families, the 22 standalone P0-88 through P0-109 package workflows, the central dependency inventory workflow, shared script entrypoint patterns, native/WebRTC evidence paths, and key output artifacts.
- **Shared helpers:** Identified `PinnedGitSourceEvidence.psm1` as the existing reusable immutable-Git source reader/hash/symlink/cache module. Typical `Invoke-<package>Evidence.ps1` entrypoints sequence archive and upstream-source exporters; specialized multi-package runners have additional assertions and schemas.
- **Artifact contracts:** Recorded the main inventory → SPDX validation → review-queue CSV pipeline, native build footprint CSVs, Windows-filtered MSVC records, native executable/import/DLL CSVs, package evidence trees, WebRTC artifacts and Phase 0 Markdown report. The document calls out project/package identity, hash, row ordering and failure behavior as parity requirements.
- **First Rust candidate:** The deterministic SPDX parser in `Validate-DependencyLicenseExpressions.ps1`, using the pinned SPDX 3.29.0 JSON catalogue. Keep the PowerShell CSV/workflow adapter for the first Rust iteration. Legacy slash expressions must remain `NON_STANDARD_SEPARATOR`; they must not become `OR`.
- **Limitations:** The inventory traces all workflow files and recurring package call patterns, but does not yet publish a fully automated per-file edge manifest for every one of the 384 scripts. Specialized multi-package runners require dedicated fixture/schema mapping before consolidation.
- **Scope and validation:** Documentation only. No script, Rust source, Cargo manifest/lockfile, dependency, workflow, CSV schema, package license expression or P1 disposition changed. No tests were run, no Actions workflow was started, and no PR was opened while testing remains postponed.
- **Canonical record:** `docs/architecture/TOOLING_CALLGRAPH_AND_CONTRACT_INVENTORY.md`; target strategy remains `docs/architecture/TOOLING_LANGUAGE_STRATEGY.md`.

## P0.116 SPDX validator Rust port contract (2026-12-29)

- **Deliverable:** Added `docs/architecture/SPDX_VALIDATOR_RUST_PORT_SPEC.md` and linked it from the tooling language strategy and call-graph inventory.
- **Behavior baseline:** Traced `scripts/windows/Validate-DependencyLicenseExpressions.ps1` and its pinned SPDX License List 3.29.0 catalogue (740 license identifiers, 86 exception identifiers; file size 56,055 bytes; Git blob SHA-1 `6cd3d6ebf9167a45f07ba36237e0c9b620801744`). The specification records grammar precedence, case sensitivity, custom LicenseRef/AdditionRef rules, status precedence, output fields, partial parse results, diagnostics, and the existing strict-failure set.
- **Golden matrix:** Added twenty behavior-derived cases, including standard/grouped expressions, WITH exceptions, custom refs, deprecated/unknown identifiers, case mismatch, malformed syntax, duplicate IDs, and legacy slash-separated expressions. Expected outcomes are traced from source/catalogue but have not been executed as tests. The current PowerShell smoke tests assert only status for seven expressions; the proposed goldens cover the full parser result.
- **Compatibility boundary:** The parser is the only first Rust slice. Keep PowerShell CSV import/export, package identity mapping, Markdown report generation, and strict-failure policy unchanged. Preserve the existing `UsedLicenseIds` flattening format, even though it does not retain the original operator tree. Slash expressions remain `NON_STANDARD_SEPARATOR`.
- **Dependency and legal gate:** No Rust source, Cargo manifest/lockfile, direct dependency, PowerShell source, workflow, package expression, or artifact schema changed. The document does not approve `serde_json` or any other crate; direct dependencies still require provenance and human-review treatment.
- **Validation and branch:** Documentation-only on `docs/p0-116-spdx-rust-port-contract`, stacked on P0.115. No tests were run, no Actions workflow was started, and no PR was opened while testing remains postponed. Rust implementation and execution of the frozen goldens remain deferred.

## P0.117 SPDX tooling crate and dependency inventory decision (2026-12-29)

- **Deliverable:** Added `docs/architecture/SPDX_TOOLING_CRATE_INTEGRATION.md` and linked it from the P0.116 parser contract, tooling language strategy, call-graph inventory, roadmap and this handoff.
- **Placement:** When implementation resumes, the validator should live in a separate non-published `tools/spdx-validator` Cargo package, not as a dependency of either application PoC. Its library owns deterministic parsing/catalogue validation; its batch CLI is called by the existing PowerShell CSV/report adapter.
- **Dependency observation:** Neither PoC manifest declares `serde_json` directly. Both lockfiles contain the same transitive `serde_json 1.0.154` record and checksum `e7e9cc8b1b85264074fbcc02a88680c4096b1e47df8f739dceb03bf482f04bd6`, along with matching records for its listed dependencies. Proposed direct use of `serde_json::Value` is a candidate only, not approval.
- **Inventory gap:** `Export-DependencyLicenseInventory.ps1` explicitly enumerates only the Slint/Tokio and LiveKit manifests. The main inventory and regression workflows likewise name only those two manifests/lockfiles. A separate tool crate therefore needs a third project target, locked fetch/metadata, path-filter coverage, and dependency evidence/review integration. Otherwise its graph is invisible to the existing inventory.
- **Review boundary:** No dedicated `serde_json` row was found in `docs/P1_HUMAN_LICENSE_REVIEW_INDEX.md`. This absence is not a license conclusion. The exact package archive, checksum, license/notice evidence and review status must be verified before direct use. No dependency is approved by this document.
- **Scope and validation:** Documentation only. No Rust source, Cargo manifest/lockfile, dependency, PowerShell source, workflow or artifact schema changed. No tests, builds or Actions workflows were started and no PR was opened while testing remains postponed. The P0.116 golden suite and parser implementation remain deferred.
 
## P0.118 testing deferral lifted and SPDX baseline resumption (2026-12-29)

- **Authorization:** The owner explicitly lifted the previous testing deferral on 2026-12-29 ("ok clear the deferd first"). The blanket pause on tests, CI/Actions and PR creation is no longer active. This authorization does not approve merging or third-party licenses.
- **Checkpoint:** Added `docs/TESTING_RESUMPTION_CHECKPOINT.md`. It records the authorization, scope, and required P0.118 baseline sequence. Historical P0.110–P0.117 entries remain accurate descriptions of the restrictions in effect when those tasks were performed.
- **Current validation sequence:** Strengthen the current PowerShell parser's inline smoke checks into full six-field assertions for P0.116 G01–G20, then run the path-filtered Windows Dependency Inventory Regression and Dependency License Inventory workflows. Review failures/artifacts before starting Rust implementation.
- **Workflow coverage:** Both `.github/workflows/dependency-inventory-license-regression.yml` and `.github/workflows/dependency-license-inventory.yml` include `scripts/windows/Validate-DependencyLicenseExpressions.ps1` in their pull-request path filters. The Windows workflows therefore exercise the modified parser on PR head.
- **Scope:** P0.118 is a validation-baseline task; it does not implement Rust, add a Cargo crate/dependency, change raw license expressions, or alter queue dispositions. Slashes remain `NON_STANDARD_SEPARATOR`; SPDX syntax success is not legal approval.
- **Branch:** `test/p0-118-resume-spdx-golden-validation`, stacked on P0.117. Windows workflow results and artifact hashes will be recorded here after the runs complete.

## P0.118 PowerShell SPDX golden assertions prepared (2026-12-29)

- **Deferral status:** Cleared by explicit owner authorization on 2026-12-29. The record is `docs/TESTING_RESUMPTION_CHECKPOINT.md`.
- **Code change:** `scripts/windows/Validate-DependencyLicenseExpressions.ps1` now asserts all six parser result fields for the twenty P0.116 G01–G20 cases. This strengthens the existing inline smoke tests; it does not yet change parser behavior or add Rust code.
- **Workflow trigger:** The modified script is watched by both the Dependency Inventory Regression workflow and the full Dependency License Inventory workflow. A draft PR against `main` is required to execute those pull-request path filters.
- **Current result:** Assertions are prepared but not yet run. No pass claim is made until the Windows runs complete. The next checkpoint must inspect both workflow results and any generated inventory/queue artifacts.
- **Scope:** No dependency, Cargo manifest/lockfile, workflow definition, raw package expression, or queue disposition changed. The PR is draft-only for validation; merging remains a separate decision.

## P0.120 Rust SPDX parser core implementation (2026-12-29)

- **Branch:** `feat/p0-120-rust-spdx-parser-core`, stacked on PR #160 head `bb631929a9c701106794c81b03dd29b87220e3fd`. No PR has been opened for this implementation branch.
- **Crate:** Added unpublished `tools/spdx-validator` Cargo package with library and `spdx-validator` batch binary. `Cargo.toml` and `Cargo.lock` declare zero third-party dependencies. Added the repository MIT LICENSE.
- **Parser core:** Implements the P0.116 tokenization/grammar precedence, case-sensitive license/exception lookup, deprecated/unknown/custom-reference tracking, status precedence, first-seen de-duplication, exact six-field formatting, slash-first `NON_STANDARD_SEPARATOR` handling, and partial result fields on syntax errors.
- **Catalogue:** Added a deterministic TSV projection of the pinned SPDX 3.29.0 JSON catalogue (740 license IDs, 86 exception IDs) and `scripts/Export-SpdxCatalogue.ps1` to regenerate it. The projection preserves ID spelling and deprecated flags; the Rust loader checks version, row shape, duplicates and counts. No runtime network lookup is used.
- **Batch protocol:** The CLI accepts little-endian length-prefixed UTF-8 expression frames and emits six length-prefixed result fields per expression in P0.116 order. This avoids adding a JSON parsing/serialization dependency. Maximum input expression size is 1 MiB; malformed framing/UTF-8 or catalogue/I/O failure exits non-zero.
- **Inventory coverage:** Added `spdx-validator` as a third project target to `Export-DependencyLicenseInventory.ps1`; added `tools/spdx-validator/**` to the full inventory and nested-license regression workflow path filters.
- **Not yet integrated:** `Validate-DependencyLicenseExpressions.ps1` still executes the existing PowerShell parser. It has not yet been switched to invoke the Rust binary. The next implementation slice is the PowerShell framed-stream adapter plus workflow build step and exact output parity handling.
- **Testing pause:** P0.118 regression run [52470909772](https://github.com/armanpreet-singh/meowCord/actions/runs/52470909772) passed all twenty full-result goldens and all 839 rows, with 794 VALID / 32 NON_STANDARD_SEPARATOR / 13 VALID_WITH_CUSTOM_REFERENCE. Artifact [18124365248](https://github.com/armanpreet-singh/meowCord/actions/runs/52470909772/artifacts/18124365248), 3,369,716 bytes, SHA-256 `d928d7965b51cfd56f93cf41a3eda6db2c2624a49889aea337eb93855083333f`. The owner then asked to defer testing again. No P0.120 format/build/test/Clippy/CI/PR validation has been run.
- **Scope:** No Rust dependency was added; no raw Cargo license expression or queue disposition changed. Successful PowerShell parser validation is not legal approval.

## Verified checkpoint
## Mainline dependency-inventory failure resolved

- **Root cause:** Main Dependency License Inventory run [51727096870](https://github.com/armanpreet-singh/meowCord/actions/runs/51727096870) failed at the Skia 0.157.0 release metadata lookup. `Export-Skia157UpstreamSourceEvidence.ps1` called the unauthenticated GitHub REST API for the separate `rust-skia/skia-binaries` repository and hit the API rate limit. This was a CI evidence-fetch failure, not a Rust application build failure.
- **Fix:** PR [#141](https://github.com/armanpreet-singh/meowCord/pull/141) merged on 2026-12-25 08:02:29 UTC as `21a3663ca30a28973b902609c3f2db88413c3d1e`. It removed the cross-repository REST API call, committed a pinned snapshot for Skia release `0.157.0` (152 total assets and the complete 15-entry Windows x64 MSVC subset), validated the snapshot and candidate metadata, and rebuilt `Test-Skia157EvidenceScripts.ps1` after fixing an unterminated regex assertion.
- **Proof on PR head:** Dependency License Inventory run [51751170681](https://github.com/armanpreet-singh/meowCord/actions/runs/51751170681) and workflow-YAML validation [51751170768](https://github.com/armanpreet-singh/meowCord/actions/runs/51751170768) passed on final PR head `526f2fc416ffcaded201a74c9466d62f810b9a56`. The Skia step 283 passed; no failure remained.
- **Proof on main:** Post-merge push run [51751939933](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933) passed **294/294 steps** on merge commit `21a3663ca30a28973b902609c3f2db88413c3d1e`. Skia step 283 passed on main, followed by SPDX validation, source-license verification, native-build footprint, queue generation and regression test.
- **Verified main artifact:** [17835721142](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933/artifacts/17835721142), 18,687,688 bytes, SHA-256 `ec52ddb0816520e7b8e9bea6d47290ab3a7a0f225db3db4f874e8e42c8d99f3f`; independent download matched GitHub's digest and ZIP integrity passed. Queue: 839 OPEN rows, 45 P1 / 88 P2 / 706 P3. No package-review disposition was changed.
- Skia metadata scope: the snapshot records all 15 Windows x64 MSVC assets from the 152-asset release, the selected candidate's exact size/digest, and zero static-key entries in that Windows subset. It is release metadata only; no Skia binary bytes were downloaded and no runtime renderer setting changed.

- **Latest completed dependency-evidence task:** P0.102 `downcast-rs 1.2.1`, PR [#146](https://github.com/armanpreet-singh/meowCord/pull/146), merged as `8934fa934fd6f55ac1bf4dd8efbae458e88fb95d` on 2026-12-25. Exact-head archive/source evidence, inventory, LiveKit Windows, workflow syntax and MergeGuard passed; dedicated evidence artifact [17841964987](https://github.com/armanpreet-singh/meowCord/actions/runs/51771387246/artifacts/17841964987), 66,460 bytes, SHA-256 `14df13246f99fa1b85ee48b3f59586c8758bb91c978972964a842488d6b22550`.
- **Documentation reconciliation lineage:** PR [#121](https://github.com/armanpreet-singh/meowCord/pull/121) merged as `1968b204286d10e09b8661f75aec35034989c892`; PR [#122](https://github.com/armanpreet-singh/meowCord/pull/122) then merged as `2e315e49ea767d421470ded8b7fa95edf910a521` on 2026-12-22 08:30:34 UTC. Both were documentation-only updates; neither changed source code, manifests, dependencies, lockfiles or runtime behavior. PR [#123](https://github.com/armanpreet-singh/meowCord/pull/123) then corrected the stale checkpoint lineage and merged as `677f82522d109d6aae103e1d2c00637abd6dd025`.
- **Historical main checkpoint (2026-12-25):** PR #141 merge `21a3663ca30a28973b902609c3f2db88413c3d1e` was verified with post-merge Dependency License Inventory [51751939933](https://github.com/armanpreet-singh/meowCord/actions/runs/51751939933). This is a historical checkpoint, not the current branch tip. Current main advanced through PRs #153 and #154 to `b39049809b47973e9a0be33278c2284b1435f46a`; its post-merge inventory run [51924218781](https://github.com/armanpreet-singh/meowCord/actions/runs/51924218781) remains in progress.
- **Active integration branch:** `main`. The P0.95 evidence branch remains retained at its merged feature head `65c414ed86d07c09d1e4947b7e20be3322523984`; no historical branch was force-pushed or deleted.
- **Current licensing status:** P0.83 project-owned MIT decision is complete. P0.97 through P0.109 archive/source evidence tasks are merged; all corresponding P1 human license-review rows remain OPEN. P0.107 preserves raw `Apache-2.0/MIT` with a mirror-backed seven-file crosswalk. P0.108 preserves raw `MIT/Apache-2.0` with a seven-file immutable source crosswalk and either-at-option README wording. P0.109 `scoped-tls-hkt 0.1.5` preserves raw `MIT/Apache-2.0`, two package-local candidates, eight original-file immutable source matches, and pinned README either-at-option wording. These are provenance findings only, not license selections or compatibility approvals. Slint AboutSlint/badge attribution remains required before binary distribution.


## PR #121 post-merge verification

- PR [#121](https://github.com/armanpreet-singh/meowCord/pull/121) merged as `1968b204286d10e09b8661f75aec35034989c892` on 2026-12-22 07:43:07 UTC.
- Exact-head P0.95 Windows evidence [51000461712](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461712), Dependency License Inventory [51000461436](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461436), and LiveKit Windows [51000461365](https://github.com/armanpreet-singh/meowCord/actions/runs/51000461365) all passed on `45a5fcd9d5d51d1a1fa42d162429ea9a2a7c0a27`.
- Post-merge main Dependency License Inventory [51002949847](https://github.com/armanpreet-singh/meowCord/actions/runs/51002949847) and LiveKit Windows [51002949916](https://github.com/armanpreet-singh/meowCord/actions/runs/51002949916) passed on merge commit `1968b204286d10e09b8661f75aec35034989c892`. MergeGuard post-merge runs [51004035015](https://github.com/armanpreet-singh/meowCord/actions/runs/51004035015) and [51005044337](https://github.com/armanpreet-singh/meowCord/actions/runs/51005044337) succeeded.
- At the PR #121 reconciliation checkpoint, no open PRs remained. The historical P0.95 feature branch remains retained; no branch was force-pushed or deleted.

## PR #123 handoff correction

- PR [#123](https://github.com/armanpreet-singh/meowCord/pull/123) merged as `677f82522d109d6aae103e1d2c00637abd6dd025` on 2026-12-22 09:03:30 UTC. It records PR #122's merge and removes the self-referential assumption that a handoff file can contain its own future merge SHA.
- When resuming, read the live `main` ref rather than trusting a SHA copied into this file.

## P0.96 completed evidence

- PR [#124](https://github.com/armanpreet-singh/meowCord/pull/124) merged as `2bb7ab0f2149f8e7c9d1294f92328a8eb573fc5c`. Final exact-head push [51021087078](https://github.com/armanpreet-singh/meowCord/actions/runs/51021087078), PR [51021096301](https://github.com/armanpreet-singh/meowCord/actions/runs/51021096301), and MergeGuard [51021115523](https://github.com/armanpreet-singh/meowCord/actions/runs/51021115523) passed on `f1bb048072ae9d1d9f21d3826d834076bc491204`.
- Final exact-head P0.96 artifact [17531561898](https://github.com/armanpreet-singh/meowCord/actions/runs/51021096301/artifacts/17531561898), 7,049,854 bytes, GitHub SHA-256 `8964b991e3bcccc03b4860f41ea43afa4a255ed06a7beef898bd335e6837adfd`, was independently downloaded, digest-verified and ZIP-tested. Its archive comparison CSV has 39 `EXACT_ROOT_LICENSE_TEXT` rows and zero pending placeholders.
- All thirteen locked Slint 1.19.1 crate archives matched Cargo.lock; all thirteen original manifests matched the pinned upstream release; all 39 package-local source license symlinks resolved; and all 39 archive copies were byte-identical to the pinned root license texts. The upstream commit `5d235f5fbf237c74d18c1c6af4dd1821fe46acd0` is unsigned according to GitHub. No signature authenticity or legal clearance is claimed.
- The target-specific `x86_64-pc-windows-msvc` normal/build Cargo tree includes ten of the thirteen Slint lockfile packages. `i-slint-backend-linuxkms`, `i-slint-backend-testing`, and `i-slint-renderer-skia` were not in that closure; lockfile presence is not treated as link/shipping evidence.
- Keep all thirteen P1 custom-reference rows OPEN pending human licensing review and the intended distribution decision. See `docs/P0-96_SLINT_1_19_1_LICENSE_SOURCE_EVIDENCE.md`.

## Nested package LICENSES inventory correction

- PR [#126](https://github.com/armanpreet-singh/meowCord/pull/126) merged as `30ef10e5dfe2dbb66f86989c7719e6359bb221eb`. The inventory exporter now captures regular files below package `LICENSES/` directories in addition to package-root license/notice files and declared `license_file` paths.
- PR [#127](https://github.com/armanpreet-singh/meowCord/pull/127) merged as `73b083ba87357dc9291c9bbee199baae949e3ebe`, aligning the main inventory workflow guard with additional package notices. PR [#128](https://github.com/armanpreet-singh/meowCord/pull/128) merged as `798d91573989f0661f60fec00c4fedf9586f2a82`, enabling the dedicated regression and actionlint checks on `main` pushes.
- The post-merge main regression [51025538810](https://github.com/armanpreet-singh/meowCord/actions/runs/51025538810) and main actionlint validation [51025538896](https://github.com/armanpreet-singh/meowCord/actions/runs/51025538896) passed. Artifact [17531908681](https://github.com/armanpreet-singh/meowCord/actions/runs/51025538810/artifacts/17531908681), 3,367,795 bytes, SHA-256 `e6ae443fe9d56c5b1cf648672410f4feaee6a5691dcd04b6555f8e6f85b913ca`, was independently downloaded, digest-verified and ZIP-tested.
- The refreshed queue still contains 839 rows. All thirteen Slint 1.19.1 rows now have `P1 / CUSTOM_REFERENCE_TEXT_MATCH / OPEN`; the inventory captured 43 Slint license/notice files across those packages. Individual package evidence counts range from three to six because additional upstream notices are preserved. This is evidence availability, not license selection or compatibility approval.
- The legacy `dependency-license-inventory.yml` push check has continued to emit a no-job failure on main, so it is not treated as a collector run. The dedicated `dependency-inventory-license-regression.yml` is the verified full inventory/queue run on main.

## PR #122 documentation checkpoint verification

- PR [#122](https://github.com/armanpreet-singh/meowCord/pull/122) merged as `2e315e49ea767d421470ded8b7fa95edf910a521` on 2026-12-22 08:30:34 UTC. It updates only this handoff and `ROADMAP.md`.
- Exact-head Dependency License Inventory [51009362865](https://github.com/armanpreet-singh/meowCord/actions/runs/51009362865), LiveKit Windows [51009362756](https://github.com/armanpreet-singh/meowCord/actions/runs/51009362756), and MergeGuard [51009362835](https://github.com/armanpreet-singh/meowCord/actions/runs/51009362835) all succeeded on PR head `6f45dedc7facc48aa6f744708fffb788d1e0cb4d`.
- Post-merge main Dependency License Inventory [51011283664](https://github.com/armanpreet-singh/meowCord/actions/runs/51011283664) and MergeGuard [51013146587](https://github.com/armanpreet-singh/meowCord/actions/runs/51013146587) succeeded on merge commit `2e315e49ea767d421470ded8b7fa95edf910a521`. No post-merge LiveKit Windows run was observed for this documentation-only merge.
- Fresh repository inspection found no open PRs or issues. The next resume must still read the live `main` ref.

## P0.95 selected evidence task

- Selected from post-merge mainline Inventory artifact [17368093368](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841/artifacts/17368093368), 18,444,599 bytes, SHA-256 acb758dcbf35b3380c7eb8888c83418cf982b8d13673a814b8033d586033b7ff; the generated queue has 839 rows, all OPEN.
- Root package: livekit-windows / winapi 0.3.9, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN; Cargo.lock SHA-256 5c839a674fcd7a98952e593242ea400abe93992746761e38641405d28b00f419; raw MIT/Apache-2.0; candidates LICENSE-APACHE SHA-256 b40930bbcf80744c86c46a12bc9da056641d722716c378f5659b9e555ef833e1 and LICENSE-MIT SHA-256 ce7bc3499fee93d5022ef430d5e4201e79a6d9154f3974e42f41349f0569e09b.
- GNU helpers: winapi-i686-pc-windows-gnu 0.4.0, checksum ac3b87c63620426dd9b991e5ce0329eff545bccbbb34f3be09ff6fb6ab51b7b6; winapi-x86_64-pc-windows-gnu 0.4.0, checksum 712e227841d057c1ee1cd2fb22fa7e5a5461ae8e48fa2ca79ec42cfc1931183f. Both are P1 / LEGACY_SEPARATOR_MISSING_EVIDENCE / OPEN and have zero package-local candidates in inventory.
- Upstream tag 0.3.9 resolves to signature-verified commit retep998/winapi-rs@796a8e6c2971dc2ff1bcff166e6671284f9b5b6b; Cargo VCS paths are root, i686 and x86_64.
- All three queue rows show custom-build. The build audit separates root MSVC system-library link metadata from GNU helper import-archive package payloads. The helpers target GNU architectures and are not asserted as part of the current x86_64 MSVC app link.
- Dedicated Windows archive/source/build validation and exact-head Inventory, LiveKit Windows and MergeGuard checks passed on the final feature head. Post-merge Inventory, LiveKit Windows and MergeGuard also passed on main. The verified runs are recorded in the P0.95 completion section below.

## P0.95 completed evidence

- PR [#120](https://github.com/armanpreet-singh/meowCord/pull/120) merged as `12c90997faea6cccdd99ba42ba8719e0b7302304`; final feature head `65c414ed86d07c09d1e4947b7e20be3322523984`.
- Dedicated Windows workflow passed on push [50828764545](https://github.com/armanpreet-singh/meowCord/actions/runs/50828764545) and exact PR head [50828777949](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949). Exact-head Inventory [50828777999](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777999), LiveKit Windows [50828777917](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777917), and MergeGuard [50828777901](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777901) passed.
- Post-merge on main SHA `12c90997faea6cccdd99ba42ba8719e0b7302304`, Inventory [50831695852](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695852), LiveKit Windows [50831695827](https://github.com/armanpreet-singh/meowCord/actions/runs/50831695827), and MergeGuard [50833771304](https://github.com/armanpreet-singh/meowCord/actions/runs/50833771304) passed.
- Exact-head evidence artifact [17450146130](https://github.com/armanpreet-singh/meowCord/actions/runs/50828777949/artifacts/17450146130), 17,725,823 bytes, GitHub-reported SHA-256 `2837d27679a7af365bc64c4aeb19f4a23d1b4c387c6d30ebdd85952d8ea2ad86`. It was not independently downloaded and digest-verified during this session.
- All three archive checksums, source identities, non-generated package-file Git crosswalks, and build/link behavior were validated by the passing dedicated workflow. Keep all three P1 package rows OPEN and raw `MIT/Apache-2.0` unresolved; this is not legal clearance or redistribution approval.

## P0.94 completed evidence

- PR [#119](https://github.com/armanpreet-singh/meowCord/pull/119) merged as c5589ec6675bf16e117c4bd01b6c3fb550c154d2. Dedicated evidence [50629412778](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412778) passed, Inventory [50629412761](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412761) passed 294/294, LiveKit Windows [50629412759](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412759) passed 31/31 and MergeGuard [50629412738](https://github.com/armanpreet-singh/meowCord/actions/runs/50629412738) succeeded.
- The 8,084-byte crate matches its lock checksum; all seven non-generated files crosswalk to RazrFalcon/unicode-vo commit f163f6cc40436cf793742607048273fbb8834fbd; two generated Cargo metadata records are separate.
- Dedicated artifact [17367615261](https://github.com/armanpreet-singh/meowCord/actions/runs/50628799206/artifacts/17367615261), 47,493 bytes, SHA-256 8325cabdaf594bfb3e3b2284c89f6808b18c67b264af62c18d3bf18eaab5b272.
- Post-merge Inventory [50630832841](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832841) passed 294/294 and LiveKit Windows [50630832875](https://github.com/armanpreet-singh/meowCord/actions/runs/50630832875) passed 31/31. The P1 review row remains OPEN.

## P0.93 completed evidence

- Target: `livekit-windows / serde_urlencoded 0.7.1`; Cargo.lock and crate archive SHA-256 `d3491c14715ca2294c4d6a88f15e84739788c1d030eed8c110436aafdaa2f3fd`; archive size 12,822 bytes.
- Cargo VCS metadata pins `nox/serde_urlencoded` at commit `d8bc15d16adf6b3ba6ae46d199d7109cf5079efa`, repository root.
- All 16 non-generated published files crosswalk by size, SHA-256 and Git blob SHA-1; two generated Cargo metadata records are classified separately; both license candidates match inventory hashes; all 24 source manifest entries verify.
- Dedicated P0.93 Windows workflow [50620061496](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496) passed 9/9.
- Exact PR-head Dependency License Inventory [50620061484](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484) passed 294/294.
- Exact PR-head LiveKit Windows Audio PoC [50620061494](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061494) passed 31/31.
- PR artifact [17363742213](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061496/artifacts/17363742213), 71,580 bytes, SHA-256 `95b41e92c431bf2aa5ff77833e3c684fd547d1bd7e6e200abc70108f24d0c797`, was independently downloaded, digest-verified and ZIP-tested.
- Inventory artifact [17362939723](https://github.com/armanpreet-singh/meowCord/actions/runs/50620061484/artifacts/17362939723), 18,444,605 bytes, SHA-256 `da17ad68fa43afe60faa55374f24987530b2940caa54c827f30a0aeb4a5a9580`, was independently downloaded and checked; it contains 839 OPEN records.

## P0.92 merged evidence

- Dedicated P0.92 push workflow [50491258719](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719) passed 10/10.
- Exact PR-head dedicated workflow [50492901867](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901867) passed.
- Exact PR-head Dependency License Inventory [50492901842](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901842) passed 294/294.
- Exact PR-head LiveKit Windows Audio PoC [50492901821](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901821) passed 31/31.
- Exact PR-head MergeGuard [50492901814](https://github.com/armanpreet-singh/meowCord/actions/runs/50492901814) succeeded.
- Post-merge main Dependency License Inventory [50494018118](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018118) passed.
- Post-merge main LiveKit Windows Audio PoC [50494018102](https://github.com/armanpreet-singh/meowCord/actions/runs/50494018102) passed 31/31, including format, check, tests, smoke test, Clippy, release link, DLL import validation and WebRTC provenance export.
- Post-merge MergeGuard [50495246584](https://github.com/armanpreet-singh/meowCord/actions/runs/50495246584) succeeded.
- The P0.92 push artifact [17310568518](https://github.com/armanpreet-singh/meowCord/actions/runs/50491258719/artifacts/17310568518), 77,068 bytes, SHA-256 `fd92be73180f459328fc74f4fa6eea58dff927c761c2f593a8fcd4510c9e08a7`, was independently digest-verified and ZIP-tested. Its 15,554-byte crate matches both Cargo.lock checksums; 11 original source files crosswalk to the pinned unsigned commit; two generated metadata files are classified separately; both license candidates match queue hashes; all 19 source manifest entries verify.

## Implementation status

The repository contains isolated proof-of-concepts, not a complete end-user app:

- `poc/livekit-windows`: LiveKit room join, microphone publication, device selection, remote audio subscription/playout path, mute/speaker controls and shutdown cleanup are implemented and CI-validated. On 2026-12-23 the project owner's Windows 10 Enterprise laptop successfully enumerated its microphone and speaker and passed all twelve environment preflight cases. Actual room join, remote microphone publication, audible two-client playback, mute propagation, disconnect lifecycle and acoustic quality remain unverified.
- `poc/slint-tokio-windows`: native Slint window and one-worker Tokio runtime PoC, cancellable task, event-loop result delivery and stale-result guards are implemented and CI-validated. On 2026-12-23 the project owner reported successful physical Windows launch, responsiveness, task completion, start/cancel, task replacement/restart and close-during-work checks. This is a manual tester report; the scripted Phase 0 collector report was not supplied.
- No integrated production app, Axum backend or production token service is established by the inspected root/source tree. Existing docs describe Axum/livekit-api as proposed server-side components.

## Completed owner decision and package license validation

- **P0.83 complete:** original MeowCord-authored code and both PoC packages use MIT with Copyright © 2027 Armanpreet Singh; Slint 1.19.1 uses the separately selected Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0 when integrated into the app.
- PR [#131](https://github.com/armanpreet-singh/meowCord/pull/131) merged as `b55e2ed5f179709de88f7409f8aaf3c81be69cf9` and applied the root/package MIT texts and Cargo declarations. PR [#132](https://github.com/armanpreet-singh/meowCord/pull/132) merged as `f41eaaa50aab15ab6c93ce5a95373ecfe765483d` and corrected the dedicated inventory regression triggers, added first-party MIT/SPDX/license-evidence assertions, and connected it to MergeGuard.
- Exact-head inventory [51544350783](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783) and post-merge main inventory [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270) both passed. Workflow syntax validation passed on the exact PR head [51544350779](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350779) and on main [51544788512](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788512). The exact-head and post-merge inventory artifacts are [17751480895](https://github.com/armanpreet-singh/meowCord/actions/runs/51544350783/artifacts/17751480895) and [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237).
- The regression asserts exactly one workspace inventory row for each PoC package, the `MIT` license expression, one package-local `LICENSE` evidence record, and an SPDX `VALID` result using `MIT`. The root and two package-local license files also have identical content and SHA-1 blob `dc7e2ee6c0d2018604c89d6286bf98858fc8d556`.
- The Slint attribution requirement remains a separate binary-distribution gate. P0.83 completion does not clear third-party dependency reviews, native/WebRTC notices, or legal compatibility questions.

## P0.97 bitflags 1.3.2 evidence complete; human review open

## P0.98 filetime 0.2.30 archive/source evidence merged; human review open
- Selected from post-merge Dependency License Inventory run [51544788270](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270), artifact [17751267237](https://github.com/armanpreet-singh/meowCord/actions/runs/51544788270/artifacts/17751267237). The 3,369,716-byte ZIP was inspected; its 839-row review queue is all OPEN (45 P1, 88 P2, 706 P3).
- Target row: `slint-tokio / filetime 0.2.30`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. It contains two inventory-captured license candidates: `LICENSE-APACHE` SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2` and `LICENSE-MIT` SHA-256 `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- Current main and the inventory-checkpoint commit have the same Slint/Tokio Cargo.lock blob `516bcf2eace9e3a4c008f18154aa97d11b03534b`. The single lock row is version `0.2.30`, registry source crates.io, checksum `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`.
- The inventory marks a custom-build signal and the package is present in the `x86_64-pc-windows-msvc` footprint. The pinned upstream release tag `0.2.30` resolves to `alexcrichton/filetime@13bf4e976d2488444a9c0245fe05bf177126cb28`; GitHub reports that commit unsigned. At that commit, `Cargo.toml` keeps the raw `MIT/Apache-2.0` expression, `README.md` states the project is licensed under either license at the user's option, and `build.rs` checks the rustc minor version and emits a cfg for rustc 1.99+. This is a source-evidence lead, not a license conclusion. The build-script signal alone is not proof of a linked native payload.
- P0.98 acceptance scope completed: exact archive checksum verification, package identity and VCS corroboration, license-file preservation, complete published-file crosswalk, custom-build source inspection, positive/negative PowerShell fixtures, and dedicated Windows evidence workflow. No Cargo manifest, lockfile, dependency declaration or runtime source changed.
- Branch-push Windows run [51550793832](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832) passed all fixtures and evidence steps. Artifact [17752444550](https://github.com/armanpreet-singh/meowCord/actions/runs/51550793832/artifacts/17752444550), 78,816 bytes, SHA-256 `33d7613fac29c886fa8ade79ef60739e5b9389ea8c276df4407658a9e3b2febd`, was independently downloaded, checksum-verified and ZIP-tested.
- Exact archive SHA-256 is `e1255e7a9f1902190d4c10a75f2f7f495d3d3ce13e9ba26e6c48683a0f4dbed7`, equal to the Slint/Tokio Cargo.lock checksum. The 17,688-byte published crate contains 20 archive members.
- Complete source crosswalk: 17/17 original published members match the immutable release tree by byte size, SHA-256 and Git blob SHA-1; three generated Cargo metadata files are separately classified. Cargo VCS metadata and pinned tag identify `alexcrichton/filetime@13bf4e976d2488444a9c0245fe05bf177126cb28`.
- Both published license candidates match the pinned source: LICENSE-APACHE SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; LICENSE-MIT SHA-256 `378f5840b258e2779c39418f3f2d7b2ba96f1c7917dd6be0713f88305dbda397`.
- The published/pinned build.rs SHA-256 is `05d8ed648915ea7705859e95bd692d0083b80163e3c89cd24e5f69b1a30955ff`. It probes the Rust compiler version and emits the rust_199 cfg. No native link directive, cc::Build or cmake::Config usage was observed in this file. This is a static build-script finding only, not a complete native-link audit.
- PR [#136](https://github.com/armanpreet-singh/meowCord/pull/136) merged to `main` as `011b1fd6f6fc3631fac3ea4d1eccecb9a1ed4dc1`. Its feature branch `audit/p0-98-filetime-0-2-30-archive-source-evidence` is retained at merged head `218c2b6f741bc6e2a01f64aff813e20b6a793c0a`.


- PR [#134](https://github.com/armanpreet-singh/meowCord/pull/134) merged as `18e041f34dd6509ba82bacc59164f82c5a311180`.
- Exact PR-head Windows workflow [51547541298](https://github.com/armanpreet-singh/meowCord/actions/runs/51547541298) passed and uploaded artifact [17752241847](https://github.com/armanpreet-singh/meowCord/actions/runs/51547541298/artifacts/17752241847). The archive SHA-256 matches the single Slint/Tokio Cargo.lock package checksum; Cargo VCS metadata pins `bitflags/bitflags@ed185cfb1c447c1b4bd6ac021c9ec3bb02c9e2f2`; 36 original archive files match the immutable Git tree by size/SHA-256/Git blob SHA-1, with two generated metadata rows classified separately. Both package-local license files match the pinned tree.
- Keep the package's raw Cargo expression `MIT/Apache-2.0` unchanged and the P1 / LEGACY_SEPARATOR_SOURCE_TEXT review row OPEN. Evidence capture is not license interpretation, compatibility approval or redistribution clearance. See `docs/P0-97_BITFLAGS_1_3_2_LICENSE_SOURCE_EVIDENCE.md`.

## P0.99 minimal-lexical 0.2.1 archive/source evidence merged; human review open

- Selected from verified Dependency License Inventory run [51722439166](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166), artifact [17824196328](https://github.com/armanpreet-singh/meowCord/actions/runs/51722439166/artifacts/17824196328). The 18,701,966-byte inventory ZIP SHA-256 `106e6446118ccc528e85251796a3e838d38bcec8624b959756620f0f0f83ceb7` matched GitHub's digest and ZIP integrity passed. Queue: 839 OPEN rows (45 P1, 88 P2, 706 P3).
- Target: `slint-tokio / minimal-lexical 0.2.1`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN, raw `MIT/Apache-2.0`; Cargo.lock checksum `68354c5c6bd36d73ff3feceb05efa59b6acb7626617f4962be322a825e61f79a`.
- Upstream tag `v0.2.1` and archive `.cargo_vcs_info.json` both identify `Alexhuszagh/minimal-lexical@e997c46656ebe83e696b866bd954da1fa3f64eef`, repository root.
- Published archive size 94,841 bytes and SHA-256 exactly match Cargo.lock. It contains 57 members: 55 original published files match the immutable upstream tree by byte size, SHA-256 and Git blob SHA-1; two generated Cargo metadata files are classified separately.
- Three package-local candidates were captured and match the upstream tree: `LICENSE-APACHE` SHA-256 `8173d5c29b4f956d532781d2b86e4e30f83e6b7878dce18c919451d6ba707c90`; `LICENSE-MIT` SHA-256 `23f18e03dc49df91622fe2a76176497404e46ced8a715d9d2b67a7446571cca3`; `LICENSE.md` SHA-256 `dbe1fff0fb1314b6af94f161511406275cf01c5a32441fbf24528a57a051d599`.
- `LICENSE.md` records BSD 3-Clause notice text for Go-derived `src/bellerophon.rs`, sourced from `golang/go@b10849fbb97a2244c086991b4623ae9f32c212d0/src/strconv/extfloat.go`, used if the `compact` feature is enabled. It is recorded as scoped third-party notice provenance, not a package-wide license conclusion.
- No `build.rs` is present in the published archive, and the refreshed queue has no native-build signal. This does not establish full transitive runtime/native-link absence.
- Exact PR-head Windows workflow [51724528628](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628) passed all steps. Exact-head artifact [17824652115](https://github.com/armanpreet-singh/meowCord/actions/runs/51724528628/artifacts/17824652115), 365,244 bytes, SHA-256 `1154ac906e747b5bff248f8af78ec5cfe810545d096e46dbc25f9db978d699b4`, was independently downloaded and ZIP-tested. PR #139 merged to `main` as `5e399006821bfe62b30db1c678ab6bbeb9bbc1ed`.
- Preserve raw `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`; the P1 human review remains OPEN. Evidence is not license approval, SPDX normalization or redistribution clearance. See `docs/P0-99_MINIMAL_LEXICAL_0_2_1_LICENSE_SOURCE_EVIDENCE.md`.

## P0.103 verified evidence result

- **Active task:** P0.103, `slint-tokio / foreign-types 0.5.0`, PR [#147](https://github.com/armanpreet-singh/meowCord/pull/147), branch `audit/p0-103-foreign-types-0-5-0-license-source-evidence`.
- **Latest code head at verification:** `59131aeff043cfa947e7188e6626f4c13704acdb`; parent `efebda0776ac64e7feadb3184585ee2888dcd9eb`. The latest code commit expands the offline fixture to all six original published files and all three upstream symlinks. The subsequent handoff/roadmap/evidence-note commit is documentation-only.
- **Windows CI:** exact PR run [51784212820](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820) passed all steps, including the script/fixture tests, production archive/source capture and artifact upload. Push run [51784205972](https://github.com/armanpreet-singh/meowCord/actions/runs/51784205972) also passed.
- **Artifact:** [17847384207](https://github.com/armanpreet-singh/meowCord/actions/runs/51784212820/artifacts/17847384207), 47,489 bytes, independently downloaded and ZIP-tested; SHA-256 `86521ef06dd208f3676e091a26b2a81ec556e519e0ea91c1644f44c07d6479fa`.
- **Archive:** `foreign-types-0.5.0.crate`, 7,824 bytes; SHA-256 equals Cargo.lock checksum `d737d9aa519fb7b749cbc3b962edcf310a8dd1f4b67c91c4f83975dbdd17d965`.
- **Crosswalk:** 8 archive members; 6 original members match the immutable upstream commit `c5a90ed3f39dd5fe8b5af6e9cee1bc446746272c` and 2 generated Cargo metadata members are separated. The Apache license, MIT license and README package entries are symlinks; the link blobs and resolved root-file targets are retained.
- **Source-path correction:** `.cargo_vcs_info.json` gives the pinned commit but omits optional `path_in_vcs`; exporter preserves `foreign-types/` and rejects a conflicting explicit path. Symlink resolution is restricted to the same pinned repository tree and rejects repository-root traversal.
- **Review boundary:** raw Cargo license expression remains `MIT/Apache-2.0`, classified `UNRESOLVED_LEGACY_SLASH`. Both candidates are preserved separately. The P1 human review row remains OPEN; no SPDX operator or legal approval is inferred.
- **Current PR check snapshot on code head `59131ae`:** 15 successful, 0 failed, 4 pending, 1 skipped (CodeRabbit). MergeGuard job succeeded, but PR #147 was still open and not merged. The documentation-only follow-up below triggers fresh exact-head checks.
- **Changed implementation files across the P0.103 work:** `scripts/windows/Export-ForeignTypes050SourceEvidence.ps1`, `scripts/windows/PinnedGitSourceEvidence.psm1`, `scripts/windows/Test-ForeignTypes050SourceEvidence.ps1`, `scripts/windows/Invoke-ForeignTypes050Evidence.ps1`, `scripts/windows/Test-ForeignTypes050EvidenceScripts.ps1`, `docs/P0-103_FOREIGN_TYPES_0_5_0_LICENSE_SOURCE_EVIDENCE.md`. No Rust runtime, Cargo manifest, Cargo.lock or dependency version changed.
- **Performance:** no performance or acoustic measurements were performed; the work is dependency provenance capture only.


## P0.104 merged evidence result

- **Status:** PR [#148](https://github.com/armanpreet-singh/meowCord/pull/148) merged to \`main\` as \`35f536a3ec361d4aff30d6ddd08b85973a627dfc\`.
- **Scope:** \`slint-tokio / foreign-types-macros 0.2.4\` and \`foreign-types-shared 0.3.1\`.
- **Exact-head checks:** P0.104 Windows evidence [51791346071](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346071), Dependency License Inventory [51791346032](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346032), LiveKit Windows [51791346003](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346003), workflow syntax/actionlint [51791345985](https://github.com/armanpreet-singh/meowCord/actions/runs/51791345985), and MergeGuard [51791346022](https://github.com/armanpreet-singh/meowCord/actions/runs/51791346022) passed.
- **Post-merge checks:** main Dependency License Inventory [51793066866](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866), LiveKit Windows [51793066927](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066927), workflow syntax/actionlint [51793067021](https://github.com/armanpreet-singh/meowCord/actions/runs/51793067021), and MergeGuard [51794018663](https://github.com/armanpreet-singh/meowCord/actions/runs/51794018663) passed.
- **Main inventory artifact:** [17851682321](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866/artifacts/17851682321), 18,687,688 bytes, SHA-256 \`d3ee901f711691ed96fafbd901ff1842b4857b11e46537a7d0983c63ec6bb87e\`; independent download, digest and ZIP checks passed. Queue remains 839 OPEN rows (45 P1, 88 P2, 706 P3).
- **Archive/source result:** macros archive 8,161 bytes and shared archive 6,006 bytes both match their independent Cargo.lock checksums. Six macros source files match \`2d5077646c441fb089662e9ac439bec45c0d84b5\`; four shared source files match \`bdce800c23ce73b33a337833611e0e5fdf83ce9f\`. Generated package metadata is separately classified. Both packages retain distinct Apache/MIT license candidates, with package symlink blobs and resolved root targets recorded.
- **Review boundary:** both P1 / LEGACY_SEPARATOR_SOURCE_TEXT rows remain OPEN. Preserve raw \`MIT/Apache-2.0\`; do not infer an SPDX operator or legal approval.
- **Evidence note:** \`docs/P0-104_FOREIGN_TYPES_INTERNAL_CRATES_LICENSE_SOURCE_EVIDENCE.md\`.

## P0.105 plain 0.2.3 evidence result

- **Target:** \`slint-tokio / plain 0.2.3\`, selected as the next uncovered P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN row from post-merge Dependency License Inventory [51793066866](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866), artifact [17851682321](https://github.com/armanpreet-singh/meowCord/actions/runs/51793066866/artifacts/17851682321). The queue has 839 OPEN rows: 45 P1, 88 P2 and 706 P3.
- **Branch and validation:** \`audit/p0-105-plain-0-2-3-archive-source-evidence\`, final code head \`182f1f51dd8baae3a15c7b7e727d3758b81aa4b5\`. Dedicated Windows run [51794686904](https://github.com/armanpreet-singh/meowCord/actions/runs/51794686904) passed every step: locked Cargo fetch, PowerShell syntax and positive/negative fixtures, production archive/source evidence, final assertions and artifact upload.
- **Evidence artifact:** [17852440635](https://github.com/armanpreet-singh/meowCord/actions/runs/51794686904/artifacts/17852440635), 61,926 bytes, SHA-256 \`7c4856f4351744ec6cc93d9a65b2f0de4c80d2bfa5a7983c2cc50d8c944ba9df\`. It was independently downloaded, its SHA-256 matched GitHub's artifact digest and ZIP integrity passed.
- **Archive:** \`plain-0.2.3.crate\`, 10,664 bytes; SHA-256 equals the unique Slint/Tokio Cargo.lock checksum \`b4596b6d070b27117e987119b4dac604f3c58cfb0b191112e24771b2faeac1a6\`. There are 12 archive members, including 11 original files and one generated \`Cargo.toml\` package manifest row.
- **License candidates:** \`LICENSE-APACHE\` SHA-256 \`a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2\`; \`LICENSE-MIT\` SHA-256 \`bc12b75fd81829814d843a03fa52aad0e53355b1f13665e309ff7fa33c66e5b5\`. Both match the refreshed inventory candidates.
- **Source identity:** the published crate has no \`.cargo_vcs_info.json\`. The upstream [randomites/plain](https://github.com/randomites/plain) \`v0.2.3\` tag resolves to immutable commit \`af19e083bf302343f3801afff35da660593ba504\`. All 11 original published files crosswalk to this Git tree by byte size, SHA-256 and Git blob SHA-1. Published \`Cargo.toml.orig\` maps to upstream \`Cargo.toml\`; generated Cargo metadata is separately classified. GitHub reports the release-tag commit unsigned.
- **Build context:** no \`build.rs\` is present in the published archive, and the inventory row has no native-build signal. This is not a complete transitive native-link or runtime payload audit.
- **Review boundary:** preserve raw \`MIT/Apache-2.0\` as \`UNRESOLVED_LEGACY_SLASH\`; keep the P1 human review row OPEN. Evidence is not SPDX normalization, license approval, compatibility approval or redistribution clearance.
- **PR status:** PR [#149](https://github.com/armanpreet-singh/meowCord/pull/149) merged to `main` as `4a41913969584d650ccfe1bed72e9aa94eb9e06a`. Exact-head dedicated evidence, Dependency License Inventory, LiveKit Windows and workflow syntax passed; MergeGuard merged the PR. The archive/source task did not change the P1 human review state.
- **Evidence note:** \`docs/P0-105_PLAIN_0_2_3_LICENSE_SOURCE_EVIDENCE.md\`.

## P0.106 quick-error 2.0.1 archive/source evidence result

- **Target:** \`slint-tokio / quick-error 2.0.1\`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. It was selected as the next uncovered P1 row from the refreshed main Dependency License Inventory [51801601723](https://github.com/armanpreet-singh/meowCord/actions/runs/51801601723), artifact [17854628133](https://github.com/armanpreet-singh/meowCord/actions/runs/51801601723/artifacts/17854628133), after the completed P0.105 row. The queue has 839 OPEN rows, including 45 P1.
- **Branch and validation:** \`audit/p0-106-quick-error-2-0-1-archive-source-evidence\`, current code head \`730d08209ac8835839db351eb5113f353b17512e\` before documentation commits. Dedicated Windows run [51805824614](https://github.com/armanpreet-singh/meowCord/actions/runs/51805824614) passed locked Cargo fetch, PowerShell parser, positive/negative fixtures, production archive/source capture, final assertions and artifact upload.
- **Evidence artifact:** [17856127154](https://github.com/armanpreet-singh/meowCord/actions/runs/51805824614/artifacts/17856127154), 68,999 bytes, SHA-256 \`7bebfd662805365567d23ad6bdf20dbee4a38dcb773e03a83bef7e95bf862a60\`. It was independently downloaded, its digest matched GitHub's digest and ZIP integrity passed.
- **Archive:** \`quick-error-2.0.1.crate\`, 14,265 bytes; SHA-256 equals the unique Slint/Tokio Cargo.lock checksum \`a993555f31e5a609f617c12db6250dedcac1b0a85076912c436e6fc9b2c8e6a3\`. Thirteen archive members include ten original package files and three generated Cargo metadata files.
- **License candidates:** \`LICENSE-APACHE\`, 11,358 bytes, SHA-256 \`c6596eb7be8581c18be736c846fb9173b69eccf6ef94c5135893ec56bd92ba08\`; \`LICENSE-MIT\`, 1,070 bytes, SHA-256 \`058f01fe181608d027fcde7e528fc03ea3cf90f30903c407644b0a9bbc54f500\`.
- **Source identity:** Published \`.cargo_vcs_info.json\` pins \`tailhook/quick-error@25ab982bb0c43130ae48485151f4a232eeab7d0c\`; the annotated upstream \`v2.0.1\` tag dereferences to the same commit. All ten original files crosswalk to that Git tree by size, SHA-256 and Git blob SHA-1; three generated metadata rows are separate. GitHub reports the commit/tag unsigned.
- **License wording:** the pinned README at that commit says “Licensed under either of” Apache 2.0 and MIT “at your option.” This updates the prior dependency-audit note that had not found explicit either-at-option wording. Preserve the raw Cargo expression \`MIT/Apache-2.0\`; keep the P1 row OPEN pending the separate human review.
- **Build context:** no \`build.rs\` is present in the published archive, and the refreshed inventory row has no native-build signal. This is not a full transitive native-code audit.
- **PR status:** PR [#152](https://github.com/armanpreet-singh/meowCord/pull/152) merged to `main` as `653ab15ba8dc629df3b6f790694d6d8a461e1c40`. Exact-head evidence, inventory, LiveKit Windows, workflow syntax/actionlint and MergeGuard passed. This evidence capture does not close the P1 human review row.
- **Evidence note:** \`docs/P0-106_QUICK_ERROR_2_0_1_LICENSE_SOURCE_EVIDENCE.md\`.


## P0.107 rustc-hash 1.1.0 archive/source evidence result

- **Target:** `slint-tokio / rustc-hash 1.1.0`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Selected after P0.106 from the prior post-merge main inventory; the P1 human review remains OPEN.
- **Exact-head PR validation:** PR [#153](https://github.com/armanpreet-singh/meowCord/pull/153) merged into `main` as `3e5548949b088dbcdb7c5054759a9e25b091a5f1`. Final head `c5d65bd3f1626de88551e0c50d0aae6160d9c3c9`; P0.107 evidence [51919583941](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583941), Dependency License Inventory [51919583961](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583961) (295/295), LiveKit Windows [51919583951](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583951), workflow YAML/actionlint [51919583952](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583952), and MergeGuard [51919583930](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583930) passed.
- **Evidence artifact:** [17901150929](https://github.com/armanpreet-singh/meowCord/actions/runs/51919583941/artifacts/17901150929), 54,182 bytes, SHA-256 `08c071da0b66ab7a4c330ee8fe77c3ccddf01c8e1091cd961a71f3ce1b1139ce`. It was independently downloaded; the digest matched GitHub and ZIP integrity passed.
- **Archive:** `rustc-hash-1.1.0.crate`, 9,331 bytes; archive SHA-256 equals Cargo.lock checksum `08d43f7aa6b08d49f382cde6a7982047c3426db949b1424bc4b7ec9ae12c6ce2`. Nine archive members include seven original published files and two generated metadata files.
- **Source identity:** published `.cargo_vcs_info.json` embeds `6fc9a706a9312ee801c7e77ca06c0782fa9eadef`. Android Gitiles ref `refs/tags/aml_sdk_311710000` repeats that commit in its own Cargo VCS metadata; all seven original published files match the snapshot by size, SHA-256 and Git blob SHA-1. This is expressly a mirror-backed snapshot crosswalk, not a direct fetch of the original GitHub commit.
- **License/build boundary:** candidates `LICENSE-APACHE` and `LICENSE-MIT` are captured. Pinned README has no explicit either-at-option statement. Preserve raw `Apache-2.0/MIT`; interpretation remains `UNRESOLVED_LEGACY_SLASH`. No `build.rs` was present, which is not a transitive native-code audit.
- **Post-merge verification:** main inventory [51921033060](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060) passed 295/295 on merge commit `3e5548949b088dbcdb7c5054759a9e25b091a5f1`. Artifact [17901497279](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060/artifacts/17901497279), 18,687,687 bytes, SHA-256 `a7040e1b04e4a2872b1e5594fdd31852fa1a68f7d61cce3e63129df08d032692`, was independently digest-verified and passed ZIP integrity. Queue: 839 OPEN rows (45 P1, 88 P2, 706 P3).
- **Evidence note:** `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`.

## P0.108 scoped-tls 1.0.1 archive/source evidence result

- **Target and selection:** `slint-tokio / scoped-tls 1.0.1`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. Selected as the next uncovered Slint/Tokio P1 row from post-merge main Dependency License Inventory [51921033060](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060), artifact [17901497279](https://github.com/armanpreet-singh/meowCord/actions/runs/51921033060/artifacts/17901497279). Queue: 839 OPEN rows, including 45 P1. `scoped-tls-hkt 0.1.5` is a separate subsequent row and is not in this task.
- **Archive identity:** Cargo.lock checksum `e1cf6437eb19a8f4a6cc0f7dca544973b0b78843adbfeb3683d1a94a0024a294`. Initial dedicated run [51922107129](https://github.com/armanpreet-singh/meowCord/actions/runs/51922107129) passed locked Cargo fetch, PowerShell parser/fixtures, archive and pinned source capture, and artifact upload. Its artifact [17902017515](https://github.com/armanpreet-singh/meowCord/actions/runs/51922107129/artifacts/17902017515), 48,033 bytes, SHA-256 `9271e55eb449f447cbbdc4da09a3be5876b2a196aefdb1c6253a31e6ad3a5578`, was independently digest-verified and passed ZIP integrity. It contains the 8,202-byte crate, whose SHA-256 equals the Cargo.lock checksum.
- **Pinned source:** upstream `alexcrichton/scoped-tls`, tag `1.0.1`, immutable commit `c0ff7bf6d33e568353ed863d90f893e7e80a0ed1` (GitHub reports unsigned). Seven original published package files crosswalk to the Git tree by byte size, SHA-256 and Git blob SHA-1; two generated Cargo metadata rows are separate. The two package-local candidates are `LICENSE-APACHE` and `LICENSE-MIT`.
- **License wording:** published and pinned README state that the project is licensed under either Apache License 2.0 or MIT at the recipient's option. Preserve Cargo's raw expression `MIT/Apache-2.0` as `UNRESOLVED_LEGACY_SLASH`; this source wording is evidence, not legal approval or an automatic queue disposition.
- **Corrected implementation and validation:** The first artifact exposed an inherited `V2_0_1` marker in the source identity basis. The exporter was corrected to use `V1_0_1`, and final assertions require release tag `1.0.1` plus the exact version-specific identity basis. Corrected dedicated Windows run [51922519613](https://github.com/armanpreet-singh/meowCord/actions/runs/51922519613) passed all 9 job steps on code head `e101ec5eda343b5be51bd3da090bf4846b2b0e65`. Artifact [17901274108](https://github.com/armanpreet-singh/meowCord/actions/runs/51922519613/artifacts/17901274108), 48,035 bytes, SHA-256 `a2b825dcfd3e0964a7364372e09fd89a48a2b0fc05053ef4b9aa41967a7d3335`, was independently downloaded, digest-verified and ZIP-tested. The corrected identity basis now records `PUBLISHED_CARGO_VCS_METADATA_CORROBORATED_BY_V1_0_1_RELEASE_TAG_AND_COMPLETE_PUBLISHED_FILE_GIT_BLOB_CROSSWALK`.
- **P0.108 integration:** PR [#154](https://github.com/armanpreet-singh/meowCord/pull/154) merged as `b39049809b47973e9a0be33278c2284b1435f46a` from final head `0cf9f5510f04d8bfb3e8c1d85c99f909115abd27`; exact-head evidence, Inventory, LiveKit Windows, workflow YAML/actionlint and MergeGuard passed. Post-merge main Inventory [51924218781](https://github.com/armanpreet-singh/meowCord/actions/runs/51924218781) passed 295/295; artifact [17903416076](https://github.com/armanpreet-singh/meowCord/actions/runs/51924218781/artifacts/17903416076) was independently digest- and ZIP-verified.
- **Evidence note:** `docs/P0-108_SCOPED_TLS_1_0_1_LICENSE_SOURCE_EVIDENCE.md`.


## P0.109 scoped-tls-hkt 0.1.5 archive/source evidence result

- **Target and selection:** `slint-tokio / scoped-tls-hkt 0.1.5`, P1 / LEGACY_SEPARATOR_SOURCE_TEXT / OPEN. It was selected as the next uncovered Slint/Tokio P1 row from the post-P0.108 refreshed Dependency License Inventory queue. The record listed exactly two package-local candidates and no native-build signal.
- **Archive identity:** Cargo.lock checksum and published archive SHA-256 both equal `e9603871ffe5df3ac39cb624790c296dbd47a400d202f56bf3e414045099524d`; archive size is 11,763 bytes. Raw expression `MIT/Apache-2.0` remains `UNRESOLVED_LEGACY_SLASH`. Candidates: `LICENSE-APACHE` SHA-256 `a60eea817514531668d7e00765731449fe14d059d3249e0bc93b36de45f759f2`; `LICENSE-MIT` SHA-256 `0c6dbd8f74667a3a9c112f7f87ec08d430c7ac9435012b06521ab09f1fb2b3ed`. No `build.rs` was present.
- **Pinned source:** repository `Diggsey/scoped-tls-hkt`; embedded Cargo VCS commit `75d420981893bce1e0a5c305898aa7f8c4255cda`; no release tag is asserted. All eight original published package files match the immutable Git tree by byte size, SHA-256 and Git blob SHA-1. `.cargo_vcs_info.json` and generated `Cargo.toml` metadata are separate. The published and pinned README both state Apache-2.0 or MIT at the recipient's option. This is source wording, not license approval.
- **PR and artifact:** PR [#156](https://github.com/armanpreet-singh/meowCord/pull/156) merged as `57e76b34d6dbbc9508cabaabfc1d5e49703ce1f2`. Exact-head evidence [51927745441](https://github.com/armanpreet-singh/meowCord/actions/runs/51927745441), Inventory [51927745402](https://github.com/armanpreet-singh/meowCord/actions/runs/51927745402), LiveKit Windows [51927745392](https://github.com/armanpreet-singh/meowCord/actions/runs/51927745392), workflow YAML/actionlint [51927745395](https://github.com/armanpreet-singh/meowCord/actions/runs/51927745395) and MergeGuard [51927745424](https://github.com/armanpreet-singh/meowCord/actions/runs/51927745424) passed on head `d4816b1cede3fcd2771ed1468c23693ebf7972b8`; CodeRabbit was skipped as advisory. Artifact [17903892327](https://github.com/armanpreet-singh/meowCord/actions/runs/51927745441/artifacts/17903892327), 60,893 bytes, SHA-256 `55ff79b708417992c508eca678f76cd35a421373bf4cf9d4d639e53d7ea9dac6`, independently matched GitHub's digest and passed ZIP integrity.
- **Post-merge verification:** main Dependency License Inventory [51929130551](https://github.com/armanpreet-singh/meowCord/actions/runs/51929130551) passed 295/295 on merge commit `57e76b34d6dbbc9508cabaabfc1d5e49703ce1f2`. Artifact [17904238666](https://github.com/armanpreet-singh/meowCord/actions/runs/51929130551/artifacts/17904238666), 18,687,688 bytes, SHA-256 `67308724265a753b6bf0b4f8121a660cd1bf7c2ffc2d62098422d95ef96b1627`, was independently digest- and ZIP-verified. The refreshed queue contains 839 OPEN rows (45 P1, 88 P2, 706 P3).
- **Evidence note:** `docs/P0-109_SCOPED_TLS_HKT_0_1_5_LICENSE_SOURCE_EVIDENCE.md`.


## Open work and blockers

- **P0.2:** manual Slint/Tokio UI acceptance passed on the project owner's Windows 10 Enterprise laptop on 2026-12-23. See `docs/WINDOWS_PHASE0_ACCEPTANCE.md`. The scripted Phase 0 collector report was not supplied.
- **P0.3:** device enumeration and twelve-case environment preflight passed on the same laptop. Actual two-client room join, microphone publication, audible bidirectional playback, mute propagation and disconnect/device lifecycle acceptance remain outstanding. The project owner requested deferring these physical checks on 2026-12-28; they are postponed, not waived.
- **P0.4:** combined acceptance remains blocked until the remaining P0.3 physical voice checks pass.
- **Dependency review:** P0.97 through P0.109 archive/source evidence tasks are merged; all corresponding P1 human license-review rows remain OPEN. P0.107 `Apache-2.0/MIT`, P0.108 `MIT/Apache-2.0` and P0.109 `MIT/Apache-2.0` remain raw legacy expressions pending human review. P0.109 post-merge main Inventory [51929130551](https://github.com/armanpreet-singh/meowCord/actions/runs/51929130551) passed 295/295; artifact [17904238666](https://github.com/armanpreet-singh/meowCord/actions/runs/51929130551/artifacts/17904238666) was independently verified. The refreshed queue has 839 OPEN rows (45 P1, 88 P2, 706 P3). The current queue identifies four P1 rows with zero package-local candidates: `from_variants 1.0.2`, `from_variants_impl 1.0.2`, `winapi-i686-pc-windows-gnu 0.4.0`, and `winapi-x86_64-pc-windows-gnu 0.4.0`. P0.84/P0.95 contain their archive/source evidence; upstream subdirectory files for the GNU helpers remain source-context evidence, not package-local candidates. The thirteen Slint custom-reference rows also need human terms/distribution-route review. Do not add a duplicate archive task or change any row to closed based only on automation.
- **Native/WebRTC third-party notice and human license review:** outstanding. The project license decision does not clear third-party packages or native/WebRTC notices.
- **Slint binary attribution:** implement the AboutSlint widget in an About dialog accessible from the top-level menu, or display the Slint attribution badge clearly on the public binary-download webpage, before distributing binaries.

## Testing and performance

- CI results above are verified GitHub Actions results on exact PR head and merge commit. The post-#159 mainline Dependency License Inventory [52056248976](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248976) passed 295/295 and LiveKit Windows [52056248943](https://github.com/armanpreet-singh/meowCord/actions/runs/52056248943) passed 31/31. These runs are automated validation and do not replace the outstanding two-client physical audio acceptance.
- Manual physical Windows acceptance was performed on 2026-12-23 and is recorded separately in `docs/WINDOWS_PHASE0_ACCEPTANCE.md`. P0.2 passed by tester report; P0.3 passed device enumeration and environment preflight only. The remaining two-client voice checks are not covered by CI or this manual result.
- No acoustic-quality or performance measurements were made. Do not infer runtime performance or voice quality from build times, configuration flags or device enumeration.

## Documentation status

- P0.92 evidence: `docs/P0-92_VERSION_CHECK_0_9_5_LICENSE_SOURCE_EVIDENCE.md`.
- P0.93 evidence: `docs/P0-93_SERDE_URLENCODED_0_7_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.94 evidence: `docs/P0-94_UNICODE_VO_0_1_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.95 evidence: `docs/P0-95_WINAPI_0_3_9_FAMILY_LICENSE_SOURCE_BUILD_EVIDENCE.md`.
- P0.97 evidence: `docs/P0-97_BITFLAGS_1_3_2_LICENSE_SOURCE_EVIDENCE.md`.
- P0.99 evidence: `docs/P0-99_MINIMAL_LEXICAL_0_2_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.100 evidence: `docs/P0-100_CEXPR_0_6_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.101 evidence: `docs/P0-101_CGL_0_3_2_LICENSE_SOURCE_EVIDENCE.md`.
- P0.102 evidence: `docs/P0-102_DOWNCAST_RS_1_2_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.103 evidence: `docs/P0-103_FOREIGN_TYPES_0_5_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.104 evidence: `docs/P0-104_FOREIGN_TYPES_INTERNAL_CRATES_LICENSE_SOURCE_EVIDENCE.md`.
- P0.105 evidence: `docs/P0-105_PLAIN_0_2_3_LICENSE_SOURCE_EVIDENCE.md`.
- P0.106 evidence: `docs/P0-106_QUICK_ERROR_2_0_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.107 evidence: `docs/P0-107_RUSTC_HASH_1_1_0_LICENSE_SOURCE_EVIDENCE.md`.
- P0.108 evidence: `docs/P0-108_SCOPED_TLS_1_0_1_LICENSE_SOURCE_EVIDENCE.md`.
- P0.109 evidence: `docs/P0-109_SCOPED_TLS_HKT_0_1_5_LICENSE_SOURCE_EVIDENCE.md`.
- P1 human license-review index: `docs/P1_HUMAN_LICENSE_REVIEW_INDEX.md`.
- P0.28 LiveKit workspace provenance and current transport fix: `docs/P0-28_LIVEKIT_WORKSPACE_LICENSE_PROVENANCE.md`.
- P0.83 implementation/decision record: `docs/P0-83_REPOSITORY_OWNED_POC_LICENSE_DECISION.md`.
- Product and beta distribution decisions: `docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md`.
- Windows acceptance procedure and 2026-12-23 laptop result: `docs/WINDOWS_PHASE0_ACCEPTANCE.md`.
- Architecture evaluation: `docs/architecture/TECHNOLOGY_EVALUATION.md`.
- The previous handoff incorrectly showed P0.92 as open and cited pre-merge commit `c2c7c700811952c6e25635695e89196c90c24e88`; this update corrects that discrepancy from the PR, merge commit, source records and workflow runs.

## Exact next action

- **Mainline checkpoint:** PR #166 merged on 2026-12-30 06:51:50 UTC as `ec3089582b78a9d72eff53bffd6c996d21b795ce`. Its merge reconciles the P0.134 handoff and roadmap.
- **Current implementation PR:** PR [#167](https://github.com/armanpreet-singh/meowCord/pull/167) proposes P0.135 on `feat/p0-135-spdx-catalogue-byte-limit`. It adds a 65,536-byte ceiling before catalogue parsing, with regressions for UTF-8 byte counting, the exact limit boundary and the 17,713-byte pinned catalogue.
- **Validation status:** Exact-head Dependency License Inventory, nested inventory regression, LiveKit Windows and MergeGuard results must be fetched for the final PR head. An empty workflow-run list is not a pass. No local Rust tests were run in this session.
- **Merge policy:** Do not bypass checks or merge manually. Once all required exact-head checks pass and GitHub confirms mergeability, let the repository's MergeGuard policy handle the merge; then verify main and the post-merge inventory/regression workflows.
- **Physical acceptance hold:** P0.3 two-client audio acceptance is deferred at the owner's request. Keep it partial and P0.4 blocked. Do not claim room join, audible bidirectional playback, mute propagation or device/disconnect lifecycle without actual Windows hardware evidence.
- **Other held work:** Third-party P1 human license reviews remain OPEN. Production Slint attribution is still required before distributing binaries.


## P0.121: Rust SPDX adapter and workflow build integration

P0.120's dependency-free crate, 3.29.0 TSV catalogue, generator, and third inventory target were copied forward onto a fresh branch based on merged main. P0.121 wires Validate-DependencyLicenseExpressions.ps1 to the CLI with the documented four-byte little-endian UTF-8 frame protocol. The adapter validates exactly six fields per record, checks the twenty frozen goldens against expected values, compares all six fields on every inventory row against the retained PowerShell parser, and only then serializes Rust records into the unchanged twelve-column CSV.

Both dependency-inventory-license-regression.yml and dependency-license-inventory.yml now build tools/spdx-validator using cargo build --release --locked --manifest-path tools/spdx-validator/Cargo.toml. The CLI is launched once per validator batch; missing executables, process failures, invalid/truncated/oversized frames, unsupported statuses, extra output, or any parity mismatch fail closed. The binary flushes each result record so the adapter can stream request/result pairs without pipe-buffer deadlock.

Validation state: testing remains deferred by the owner's latest implementation instruction. No build, format, test, Clippy, Actions workflow, or PR validation has been run for P0.121. The PowerShell parser remains in place as the parity oracle and the Rust crate remains a repository tooling utility, not a product binary. P0.122 adds source-level unit coverage for the CLI frame protocol. Continue implementation-only work while the testing pause remains active.


## P0.122: CLI transport contract coverage

The CLI now factors six-field serialization into write_record, ensuring the output order has one implementation point. Unit-test source in main.rs covers frame-boundary EOF, zero-length and consecutive frames, fragmented reads, retry of Interrupted, truncated input headers and payloads, invalid UTF-8, rejection above the 1 MiB expression limit, UTF-8 output frames, and exact six-field response ordering for a compound expression containing a standard exception and custom license/addition references.

These tests are source-only. No cargo test, build, format, Clippy, PowerShell validation, CI, or Actions run has been started. P0.122 remains unvalidated under the active testing pause.


## P0.123: independently testable PowerShell protocol module

The reusable byte framing and six-field record decoder are extracted into scripts/windows/SpdxValidatorProtocol.psm1. Validate-DependencyLicenseExpressions.ps1 imports the module and continues to own process lifecycle, inventory orchestration, parity checks, CSV/report serialization, and strict-failure policy. scripts/windows/Test-SpdxValidatorProtocol.ps1 uses in-memory streams to cover zero-length and UTF-8 payloads, sequential frames, six-field output mapping, truncated headers/payloads, invalid UTF-8, read/write size limits, and unsupported status rejection without a compiled Rust executable.

Both existing Windows inventory workflows watch the module/test script and invoke the offline PowerShell test before the Rust release build. The test and workflow wiring are source changes only. No PowerShell test, Cargo build/test/format/Clippy, Actions run, CI, or PR validation has been performed for P0.123; the owner-requested testing pause remains active.


## P0.124: inventory result mapping and CSV schema isolation

scripts/windows/SpdxInventoryMapping.psm1 now contains the canonical ordered twelve-column output schema and New-SpdxInventoryValidationRow, which maps the six package identity columns plus the six parser result fields. The validator imports this module, builds every output row through the mapper, and checks the row property order before Export-Csv. The parser result values and package iteration order are unchanged.

scripts/windows/Test-SpdxInventoryMapping.ps1 supplies synthetic package/parser objects and exercises exact schema order, all mapped fields, empty values, source row order, CSV conversion round-trip (including commas and quoted text), and missing required columns. It is independent of Cargo, Cargo metadata, and the Rust executable. Both established Windows workflows watch the mapping module/test and run the offline test before the Rust build. No test, PowerShell command, Cargo command, Clippy, Actions, CI, or PR validation has been performed for P0.124.

## P0.125 SPDX report and strict-failure policy extraction (2026-12-29)

- **Implementation:** Added `scripts/windows/SpdxValidationReport.psm1` with four pure projection helpers for sorted status groups, Markdown report lines, strict-failure row selection, and first-ten example formatting. `Validate-DependencyLicenseExpressions.ps1` delegates to the module after Rust/PowerShell parity and inventory row mapping.
- **Behavior preserved:** Only `INVALID_SYNTAX` and `UNKNOWN_IDENTIFIER` remain strict failures. The existing status count sort, report wording/line order, CSV/report paths, first-ten example limit, and thrown failure message are unchanged. No SPDX catalogue, parser, CSV schema, raw package expression, or review disposition changed.
- **Offline test source:** Added `scripts/windows/Test-SpdxValidationReport.ps1` for status counts/order, exact report lines, strict/non-strict classification, input row order, example truncation, and malformed-property rejection. Both inventory workflows include its path filters and run it before the Rust build.
- **Validation:** Test source is authored but has not been executed. No PowerShell validation, Cargo build/check/test/fmt/Clippy, GitHub Actions/CI, or PR validation was started. The owner-requested testing pause remains active.
- **Branch:** `feat/p0-125-spdx-report-policy-module`, based on P0.124 head `19361b6e994bd4563090283e953f6a097bb104cb`. No PR was opened.

## P0.126 PowerShell reference parser extraction (2026-12-29)

- **Implementation:** Moved the retained PowerShell SPDX parser from `Validate-DependencyLicenseExpressions.ps1` into `scripts/windows/SpdxPowerShellReferenceParser.psm1`. The module owns pinned catalogue initialization, private license/exception maps, token and parse state, grammar helpers, and the six-field parser result. The validator imports and initializes it using the already-loaded pinned SPDX 3.29.0 JSON.
- **Parity role preserved:** The reference parser remains active for the inline G01-G20 full-result assertions and per-inventory-row Rust/PowerShell six-field parity checks. The Rust result is still rejected on any field mismatch before CSV/report output.
- **Offline test source:** Added `scripts/windows/Test-SpdxPowerShellReferenceParser.ps1`, which uses the pinned catalogue to cover representative standard/custom/deprecated/unknown/invalid/slash cases, diagnostic text, identifier de-duplication, status precedence, catalogue-version rejection, and state reset. Both inventory workflows include the module/test in path filters and invoke the test before Rust build.
- **Validation:** Test source is authored but has not been executed. No PowerShell tests, Cargo commands, formatting, Clippy, Actions/CI, or PR validation were started. The testing pause remains active.
- **Branch:** `feat/p0-126-spdx-powershell-reference-parser`, based on P0.125 head `83eb9adf7e981a05afc457bae15c1d2b2043f744`. No PR was opened.

## P0.127 Rust process lifecycle and batch adapter extraction (2026-12-29)

- **Implementation:** Added `scripts/windows/SpdxRustBatchAdapter.psm1`. It imports the shared framed protocol module, builds a redirected `ProcessStartInfo`, and owns process startup, ordered expression-frame writes, six-field result reads, trailing-output rejection, exit-code handling, kill-on-error cleanup and disposal.
- **Adapter boundary:** The function takes the ordered expression array, executable path and working directory explicitly. `Validate-DependencyLicenseExpressions.ps1` no longer contains process lifecycle code or imports the low-level protocol module directly. It retains G01-G20 goldens, six-field Rust/PowerShell parity checks, inventory mapping, CSV/report output and strict-failure policy.
- **Protocol contract:** Preserves the little-endian host requirement, 1 MiB expression input bound, 4 MiB response field bound, UTF-8 framing, six-field ordering, flush-per-record behavior and trailing-byte rejection.
- **Offline test source:** Added `scripts/windows/Test-SpdxRustBatchAdapter.ps1` to check redirected process configuration, required paths and missing-executable fail-fast behavior without launching a process. Both inventory workflows path-filter and invoke it before Rust build.
- **Validation:** Test source is authored but not executed. No PowerShell tests, Cargo commands, formatting, Clippy, Actions/CI or PR validation were started. The testing pause remains active.
- **Branch:** `feat/p0-127-spdx-rust-batch-adapter-module`, based on P0.126 head `eac848449f2c42b3dd8f6365f092ebe34d4be96a`. No PR was opened.

## P0.128 SPDX golden compatibility contract extraction (2026-12-29)

- **Implementation:** Added `scripts/windows/SpdxParserCompatibility.psm1` to own the frozen twenty G01-G20 parser inputs/expected six-field results, the ordered six-field contract, and shared result comparison logic. `Validate-DependencyLicenseExpressions.ps1` now imports the module and obtains all golden cases and result-field names from it.
- **Comparison contexts:** The shared assertion helper is used for the retained PowerShell golden checks, Rust golden checks, and per-package Rust-versus-PowerShell parity checks. It retains the previous context-specific error text, including golden ID/expression or package ID, field name, expected value and actual value.
- **Offline test source:** Added `scripts/windows/Test-SpdxParserCompatibility.ps1` for G01-G20 identity/order, six-field schema, case completeness, and exact mismatch diagnostics for all three comparison contexts. Both Windows inventory workflows path-filter and invoke it before Cargo build.
- **Validation:** Test source is authored but not executed. No PowerShell tests, Cargo commands, formatting, Clippy, Actions/CI, or PR validation were started. The testing pause remains active.
- **Branch:** `feat/p0-128-spdx-golden-compatibility-module`, based on P0.127 head `c3b1ba1ad6f31001ab56534b0e288dc1a87a087f`. No PR was opened.


## P0.129 thin SPDX validator orchestration boundary (2026-12-29)

- **Implementation:** Added `scripts/windows/SpdxValidatorOrchestration.psm1`, composing the existing Rust batch adapter, inventory mapper, report-policy module, PowerShell reference parser and golden compatibility module at module import time. It exports one public function, `Invoke-SpdxDependencyLicenseValidation`.
- **Entrypoint:** Reduced `Validate-DependencyLicenseExpressions.ps1` to its existing parameters, strict error handling, orchestration-module import and a single function invocation. Pipeline order is preserved: resolve paths; load and initialize pinned SPDX 3.29.0 catalogue; assert PowerShell G01-G20 results; import package rows; invoke Rust batch; assert Rust goldens and per-package six-field parity; map and verify twelve-column schema; export CSV and Markdown; summarize statuses; fail closed for the existing strict-failure set.
- **Source defect corrected:** The first golden-success `Write-Host` string lacked its closing quote. The extracted source closes it. This was found by source inspection; no parser/runtime check was run.
- **Offline test source:** Added `scripts/windows/Test-SpdxValidatorOrchestration.ps1` for the single exported command, missing inventory argument, missing CSV, empty-inventory rejection before Rust execution, output-directory initialization and thin-entrypoint boundary. Both Windows inventory workflows path-filter and invoke this test before Cargo build.
- **Validation:** PowerShell/Cargo/fmt/Clippy tests remain unexecuted under the active pause. Implementation push automatically triggered Regression run [52507755725](https://github.com/armanpreet-singh/meowCord/actions/runs/52507755725), which failed with zero jobs after the workflow parser rejected the duplicate `run:` key. Follow-up commit `945a8eb6a60aa18156435c6e7d57641b5ed59b0b` corrected both workflows to use a separate named test step and `[skip ci]`; no Actions run was created for that fix SHA. No runtime validation is claimed.
- **Branch:** `feat/p0-129-spdx-validator-orchestration-module`; implementation commit `a4ac3c00962fe33daec114007269cc95c1632bc4`, workflow correction commit `945a8eb6a60aa18156435c6e7d57641b5ed59b0b`. No PR was opened.


## P0.130 standalone tooling native-signal policy (2026-12-29)

- **Finding:** PR #161 regression run [52509052888](https://github.com/armanpreet-singh/meowCord/actions/runs/52509052888) passed the P0.129 orchestration test and built the Rust validator, then failed during inventory export. The new one-package `spdx-validator` graph has no native build/link metadata signals, which is correct for this pure Rust CLI, but the existing exporter treated zero native rows as fatal for all targets.
- **Correction:** Added `scripts/windows/DependencyInventoryNativeSignalPolicy.psm1`. Slint/Tokio and LiveKit remain `Required`; only the SPDX tooling target is `NotRequired`. Any native rows found for the tooling target are still retained in the inventory.
- **Test:** Added `scripts/windows/Test-DependencyInventoryNativeSignalPolicy.ps1` to verify Required targets fail closed at zero, both PoC-style positive cases pass, the tooling target can have zero, and unsupported policy values are rejected. Both inventory workflows path-filter and run the test before inventory export.
- **Validation:** Authored and wired; not yet executed in Actions. Existing P0.129 orchestration and Rust build passes on the prior PR head remain valid, but both inventory workflows failed at inventory export before this policy correction. Do not treat P0.130 as validated until exact-head checks pass.


## P0.131 preserve zero-length SPDX expressions at the Rust adapter boundary (2026-12-29)

- **Finding:** Exact-head regression run [52509919652](https://github.com/armanpreet-singh/meowCord/actions/runs/52509919652) passed the P0.130 native-signal policy test and exported the three-project inventory successfully. It then failed during SPDX validation: PowerShell parameter binding rejected the empty-string G01 expression for the adapter's `[string[]]$Expressions` parameter, even though the protocol writer and Rust parser support zero-length expression frames.
- **Correction:** Added `[AllowEmptyString()]` to the Rust batch adapter's expression-array parameter. Added a preflight regression to `Test-SpdxRustBatchAdapter.ps1` that passes an empty string and verifies binding reaches the missing-executable check without launching a process.
- **Validation:** Source correction committed for exact-head re-run. P0.130 native-signal policy test passed 6 assertions; inventory export completed with 527 Slint/Tokio, 312 LiveKit and 1 SPDX-tool resolved package. Full Dependency License Inventory run remained in progress at this checkpoint. The SPDX validation stage failed before invoking the Rust process due to parameter binding; no parity result is claimed.




## P0.120-P0.131 final validation and merge checkpoint (2026-12-29)

- **Final PR head:** `31f000fcc0e7f5cad666042e725d175794b33c28`. PR [#161](https://github.com/armanpreet-singh/meowCord/pull/161) merged into `main` at 11:55:14 UTC as `47f5890cf2ebd840f2780a5988a687e72340b7be`, with `FunctionFox-star` as merger.
- **Merge timeline:** GitHub records `ready_for_review` by `FunctionFox-star` at 11:55:10 UTC, followed by `merged` at 11:55:14 UTC. The final source-head checks were already successful. MergeGuard validated exact-head checks and the merge was performed by the dedicated bot.
- **Nested inventory regression:** Run [52513621613](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621613) passed. The native-signal policy test passed 6 assertions. Inventory export generated 527 Slint/Tokio packages, 312 LiveKit packages and 1 SPDX tooling package. Native requirements remained enforced for both app targets (314 target-filtered packages / 56 signal rows; 234 / 36 signal rows); the tooling target had 1 package / 0 signal rows and was explicitly exempted. SPDX validation passed all 20 PowerShell goldens, all 20 Rust goldens and six-field parity for all 840 inventory rows. Review queue and Slint custom-reference checks passed. Artifact [18141901519](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621613/artifacts/18141901519), 3,371,946 bytes, SHA-256 `3b14141677b0e7a04a897712b8ddc07795edbd2dddc2d57f932a1b267f7e5b20`.
- **Full Dependency License Inventory:** Run [52513621743](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621743) passed. It repeated the 20 PowerShell goldens, 20 Rust goldens, six-field parity for all 840 rows and 840-row CSV export, and passed source-license, native-footprint and review-queue checks. Artifact [18142226067](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621743/artifacts/18142226067), 18,689,918 bytes, SHA-256 `4107847b2c8bd360fff207585368de3c439e8bd044c9043d6b431e206e68a54d`.
- **Workflow syntax:** Run [52513621636](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621636) passed GitHub Actions YAML schema and actionlint validation.
- **LiveKit Windows:** Run [52513621969](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621969) passed. Format, Cargo check, Rust tests, environment-preflight smoke, Clippy, release link, final MSVC linker-map capture, executable DLL import verification, WebRTC member-hash verification, static-library/Ninja mapping, linker-map source crosswalk, selected source/object/include captures and both evidence uploads succeeded. Compact provenance audit [18140794258](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621969/artifacts/18140794258), 11,067,430 bytes, SHA-256 `7b5651ff85a31f8baa1d02256be0684a9d1156104f58e3450c70c903d60256c7`; native binary/WebRTC payload [18142855169](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621969/artifacts/18142855169), 243,727,219 bytes, SHA-256 `ea7c32644cb674a501d868a6d19746b525d2b398e14a383c958dde068ae8d55b`.
- **Merge governance:** MergeGuard run [52513621737](https://github.com/armanpreet-singh/meowCord/actions/runs/52513621737) passed. The subsequent bot ready-for-review and merge events are recorded above. Main now points to merge commit `47f5890cf2ebd840f2780a5988a687e72340b7be`.
- **P0.129-P0.131 functional outcome:** The orchestration module test and all SPDX component tests passed in both inventory workflows. The P0.130 native-signal test passed with application fail-closed requirements preserved. The P0.131 adapter preflight accepted an empty G01 expression as a valid array element, and the real batch completed 20/20 Rust goldens plus all 840 row parity comparisons.
- **Remaining project gates:** P0.3 physical two-client voice acceptance remains postponed; P0.4 remains blocked. Third-party P1 human license reviews remain OPEN. SPDX parsing validates syntax and identifiers only; it does not establish license compatibility or legal approval.



## P0.132 recursive SPDX parser depth guard and Rust test execution

- **Finding:** The SPDX parser uses recursive descent for parenthesized groups with no maximum nesting depth. The standalone crate contains unit tests for both the parser and CLI framing, but the two Windows inventory workflows only ran a release build, so those Rust unit tests were not executed by CI.
- **Implementation:** `tools/spdx-validator/src/lib.rs` now rejects parenthesis nesting beyond 128 levels with a deterministic `INVALID_SYNTAX` diagnostic. The limit is checked before descending further, and depth accounting is restored when nested parsing returns an error.
- **Regression coverage:** Added tests proving exactly 128 nested groups remain valid and a much deeper expression fails closed without unbounded recursion. Existing twenty six-field parser goldens remain unchanged.
- **Workflow integration:** Both `.github/workflows/dependency-license-inventory.yml` and `.github/workflows/dependency-inventory-license-regression.yml` run `cargo test --locked --manifest-path tools/spdx-validator/Cargo.toml` before the release build. This exercises library parser tests and binary framing tests on the Windows runner.
- **Compatibility boundary:** No dependency, SPDX catalogue, operator precedence, PowerShell reference parser, parser output field, CSV schema, raw package expression, review disposition or legal conclusion changes.
- **Validation at this initial checkpoint:** Pending when this section was first written; final exact-head validation and merge outcome are recorded in the P0.132 merged implementation and validation section below.
- **Held work:** P0.3 physical voice acceptance and P0.4 remain postponed/blocked; P1 human license reviews and production Slint attribution remain unchanged and untouched.


## P0.132 merged implementation and validation

- **Merged:** PR [#163](https://github.com/armanpreet-singh/meowCord/pull/163) merged as `09c76eaf8b4098061b300c4374d57971251d7c71` at 12:37:18 UTC on 2026-12-29.
- **Implementation:** Rust SPDX parsing rejects parenthesis nesting beyond 128 levels with a deterministic `INVALID_SYNTAX` diagnostic. The exact-limit and deep-input regression cases are included in the library suite.
- **CI:** Both Windows inventory workflows now run `cargo test --locked` before the release build. Exact PR-head nested regression [52519253302](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253302), full inventory [52519253201](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253201), workflow syntax/actionlint [52519253358](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253358), LiveKit Windows [52519253183](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253183), and MergeGuard [52519253191](https://github.com/armanpreet-singh/meowCord/actions/runs/52519253191) passed. The added Rust tests and release builds succeeded in both inventory workflows.
- **Scope boundary:** Automated LiveKit CI is not physical voice acceptance. P0.3 and P0.4 remain held; third-party P1 license review and production Slint attribution remain open.

## P0.133 pinned SPDX catalogue count validation

- **Finding:** The catalogue parser parsed the header's declared license/exception counts and immediately used those values as `HashMap::with_capacity` reservations. Because SPDX 3.29.0 is the only supported catalogue and its projection is fixed at 740 licenses and 86 exceptions, accepting arbitrary header counts was unnecessary and could cause an avoidable capacity-overflow panic or excessive allocation for corrupted input.
- **Implementation:** `Catalogue::from_tsv` now rejects any header other than exactly 740 license and 86 exception rows before allocating either map. Actual parsed row counts continue to be checked at the end, and duplicate/invalid identifier checks remain unchanged.
- **Tests:** Adds a pinned-cardinality assertion and hostile-header cases using `usize::MAX` in either count, plus off-by-one license and exception counts. These verify that unsupported declared sizes fail deterministically before reservation.
- **Compatibility:** No data rows, parser grammar, identifier status, diagnostics for package expressions, six-field record, process framing, dependency, CSV/report, or licensing interpretation changes.
- **Validation:** Pending exact-head Windows CI on `feat/p0-133-spdx-catalogue-count-guard`.
- **Held work:** P0.3, P0.4, third-party P1 legal review, and production Slint attribution remain untouched.


## P0.133 merged validation

- **Merged:** PR [#164](https://github.com/armanpreet-singh/meowCord/pull/164) as `302219477ff17f446fd85074cee67b0284089955` at 13:18:44 UTC on 2026-12-29.
- **Implementation:** Requires exactly 740 SPDX 3.29.0 license identifiers and 86 exception identifiers before using TSV header counts as map allocation capacities.
- **Validation:** Both post-merge Windows workflows passed: full Dependency License Inventory [52529124097](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124097) and nested regression [52529124020](https://github.com/armanpreet-singh/meowCord/actions/runs/52529124020).



## P0.135 serialized catalogue byte ceiling

- **Finding:** P0.133 and P0.134 bound declared and actual catalogue row counts, but `Catalogue::from_tsv` did not have an overall serialized-input byte ceiling. A corrupted source file could therefore contain an excessively long header or row before the row-count checks rejected it.
- **Implementation:** `tools/spdx-validator/src/lib.rs` now rejects input larger than 65,536 UTF-8 bytes before reading the header or allocating lookup maps. The cap is measured with `str::len()` in bytes. The checked-in SPDX 3.29.0 TSV is 17,713 bytes.
- **Regression coverage:** Tests reject multibyte input whose character count is below the threshold but byte count exceeds it; prove an input of exactly 65,536 bytes reaches ordinary header validation; and assert the pinned catalogue stays within the limit.
- **Compatibility:** No catalogue row, identifier, deprecation flag, parser grammar, validation status, six-field record, process framing, inventory schema, dependency, package license metadata or legal disposition changes.
- **Implementation commit:** `0d00c38cda8a45925ce5792321f57fcb62c37ef9`.
- **PR:** [#167](https://github.com/armanpreet-singh/meowCord/pull/167), open on `feat/p0-135-spdx-catalogue-byte-limit`; final-head validation is pending.
- **Physical acceptance:** P0.3 remains deferred as requested; automated CI is not being treated as a substitute for two-client audible Windows testing. P0.4 remains blocked.
## P0.134 early catalogue row ceiling

- **Finding:** P0.133 validated the SPDX 3.29.0 header counts before reserving map capacity, but a TSV with the correct 740/86 header and excess unique rows could still grow a map beyond that reservation before the final count comparison.
- **Implementation:** `Catalogue::from_tsv` selects the per-category limit from the validated header, checks duplicates first to preserve the established diagnostic, then rejects a new row when the relevant map already contains the declared maximum. Rejection occurs before insertion.
- **Regression coverage:** Tests reject 741 unique license rows and 87 unique exception rows and verify duplicate-identifier diagnostic precedence at the boundary.
- **Compatibility:** No pinned catalogue rows, identifiers, deprecation flags, parser grammar, expression result fields, six-field process protocol, dependencies, CSV/report schemas, package license expressions or legal dispositions changed.
- **Implementation commit:** `245963f9885b7e101c68ae66fff8d496165b24c4`.
- **Merged:** PR [#165](https://github.com/armanpreet-singh/meowCord/pull/165) merged on 2026-12-29 14:26:12 UTC as `10b17afc0661d181dcbadaf0dca386b7368b4555`.
- **Exact-head validation:** The final PR head `822cebc1060f01f78e3a2962761ffa4e4cabf6a5` passed full inventory [52538396924](https://github.com/armanpreet-singh/meowCord/actions/runs/52538396924), nested regression [52538396928](https://github.com/armanpreet-singh/meowCord/actions/runs/52538396928), LiveKit Windows [52538396943](https://github.com/armanpreet-singh/meowCord/actions/runs/52538396943), and MergeGuard [52538600942](https://github.com/armanpreet-singh/meowCord/actions/runs/52538600942).
- **Post-merge validation:** Dependency License Inventory [52541066709](https://github.com/armanpreet-singh/meowCord/actions/runs/52541066709) passed all 304 steps; nested inventory regression [52541066539](https://github.com/armanpreet-singh/meowCord/actions/runs/52541066539) passed all 24 steps. Both ran the standalone Rust unit suite and release build and completed the inventory/compatibility pipelines.
- **Performance:** No performance benchmark was run; no performance claim is made.
- **Held work:** P0.3 physical acceptance, P0.4 combined acceptance, third-party P1 human license reviews and production Slint attribution remain outstanding.
