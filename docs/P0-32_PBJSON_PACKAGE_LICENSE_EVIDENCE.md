# P0.32 pbjson Package License Evidence

## 1. Scope

P0.32 captures exact crates.io archive evidence and pinned upstream source provenance for the three standard-SPDX P0.17 queue records in `livekit-windows`:

| Project | Package | Version | Cargo SPDX | Native/build signal |
|---|---|---:|---|---|
| livekit-windows | pbjson | 0.9.0 | MIT | No |
| livekit-windows | pbjson-build | 0.9.0 | MIT | No |
| livekit-windows | pbjson-types | 0.9.0 | MIT | Yes, Cargo build-script/build-dependency signal |

All three target package versions occur once in `poc/livekit-windows/Cargo.lock`. The P0.17 source review identifies `pbjson-types` as build-signalled. The capture preserves that distinction. It does not turn the build-script signal into a conclusion that a native binary is produced.

## 2. Exact registry package identities

| Package | Version | Cargo.lock SHA-256 |
|---|---:|---|
| pbjson | 0.9.0 | `e8edd1efdd8ab23ba9cb9ace3d9987a72663d5d7c9f74fa00b51d6213645cf6c` |
| pbjson-build | 0.9.0 | `2ed4d5c6ae95e08ac768883c8401cf0e8deb4e6e1d6a4e1fd3d2ec4f0ec63200` |
| pbjson-types | 0.9.0 | `a14e2757d877c0f607a82ce1b8560e224370f159d66c5d52eb55ea187ef0350e` |

The archive exporter retains the original `.crate` bytes, matches each SHA-256 to Cargo.lock, validates safe TAR paths and regular-file/directory entry types, checks the normalized package name/version/license, and records package-contained license/notice candidates with paths, byte sizes and SHA-256. An absent package-contained license candidate is not a finding that the upstream workspace license or other notices do not apply.

## 3. Pinned upstream source provenance

- Repository: `influxdata/pbjson`
- Tag: `0.9.0`
- Immutable commit: `48ee5989564e0ace82ad71b87736d3d1b2e0e1cd`

The capture includes seven files:

| Evidence | Upstream path | Git blob SHA-1 | Bytes |
|---|---|---|---:|
| Workspace manifest | `Cargo.toml` | `e040b10759c8db3c264b36d828da6fcefb2fc14b` | 811 |
| Workspace LICENSE | `LICENSE` | `42d41dfd83f6fd1083a41ed35f6d2d994a2e9dcc` | 1,054 |
| pbjson manifest | `pbjson/Cargo.toml` | `5e04a015c6ad2543b45ff0e8a893f4225c21c9ed` | 383 |
| pbjson-build manifest | `pbjson-build/Cargo.toml` | `90c50033d14840356ce0b2ce8ec6de906076167b` | 468 |
| pbjson-types manifest | `pbjson-types/Cargo.toml` | `76858d09a4d0f467a1485d141fbeb77ef5b7dbd6` | 621 |
| pbjson-types build script | `pbjson-types/build.rs` | `4430fca813570f7360f5f2b3b0ca71b67c5786e1` | 1,533 |
| pbjson-types descriptor input | `pbjson-types/descriptors.bin` | `1b0a47beb00b91946e8b3af1d5a402346d946788` | 136,945 |

The workspace declares version `0.9.0` and MIT. Each of the three selected package manifests inherits both workspace version and license. The workspace LICENSE is captured as upstream provenance; it is not assumed to be present in the individual published crate archives.

### pbjson-types build context

The package manifest includes `prost-build` and `pbjson-build` under `[build-dependencies]`. The pinned `build.rs` reads `descriptors.bin`, configures `prost_build` with `skip_protoc_run()`, registers the descriptor set with `pbjson_build::Builder`, and generates serde support. The task captures the exact build script and descriptor-set bytes as build-input provenance because they explain the native/build footprint signal and generated-code flow. This does not claim the build produces a native binary or close the source/notice obligations of every transitive build dependency.

All seven files are verified against their expected Git blob SHA-1 values and byte sizes, then included in a SHA-256/size evidence manifest.

## 4. Tooling and workflow

- `scripts/windows/Export-PbjsonCrateArchiveEvidence.ps1`: capture the three exact published archives and package-contained candidates.
- `scripts/windows/Test-PbjsonCrateArchiveEvidence.ps1`: create positive archive fixtures and reject a corrupted lockfile checksum.
- `scripts/windows/Export-PbjsonWorkspaceSourceEvidence.ps1`: capture seven pinned workspace, package, license and build-input source files.
- `scripts/windows/Test-PbjsonWorkspaceSourceEvidence.ps1`: test Git blob identity and mutation detection.
- `.github/workflows/dependency-license-inventory.yml`: syntax-check both exporters and fixtures, fetch the lockfile-pinned registry archives, run evidence capture and independent hash/size verification, and attach the outputs to the dependency inventory artifact.

Archive outputs:

- `pbjson-crate-archives.csv`
- `pbjson-crate-evidence-files.csv`
- `pbjson-crate-archive-summary.md`
- `pbjson-crate-evidence-sha256.csv`
- `crate-archives/` and `package-evidence/`

Upstream source outputs:

- `pbjson-workspace-source-evidence.csv`
- `pbjson-workspace-source-sha256.csv`
- `pbjson-workspace-source-summary.md`
- `pbjson-source-evidence/`

## 5. Evidence boundaries and disposition

This is automated package/archive and pinned upstream source evidence only. It is not legal advice, a license compatibility analysis, proof of complete copyright/notice obligations, or approval to redistribute. It does not select a project distribution license, and it does not resolve protobuf, generated-code, transitive build dependency or native-component licensing beyond the described source evidence.

All **three P0.17 pbjson queue records remain OPEN** pending human review of applicable notices and licensing scope. The `pbjson-types` build-script signal remains visible in the generated archive evidence and must be considered in the separate build/dependency review. No Cargo manifest or lockfile is changed.

## 6. Acceptance criteria

- Three exact published crate archives match their Cargo.lock SHA-256 values.
- Each normalized manifest matches package name, version and MIT.
- Original archives, normalized/original manifests and package-contained candidates are retained with file size and SHA-256.
- Seven pinned upstream files match exact immutable Git blob SHA-1 values and expected byte sizes.
- Three package manifests inherit the versioned workspace MIT declaration.
- The workspace LICENSE is kept distinct from the individual package archive contents.
- The pbjson-types build script and descriptor-set input are captured and hash-verified.
- Positive and negative archive/source fixtures pass.
- All three P0.17 queue records remain OPEN.

 
## 7. Completed integration and CI result

P0.32 is complete and merged. PR [#48](https://github.com/armanpreet-singh/meowCord/pull/48) merged to `main` as `e250903abb33458333e46b4f6480d605a7019019`.

- Exact-head Windows dependency inventory: [47804851128](https://github.com/armanpreet-singh/meowCord/actions/runs/47804851128), passed.
- Exact-head LiveKit Windows MSVC validation: [47804851162](https://github.com/armanpreet-singh/meowCord/actions/runs/47804851162), passed.
- Exact-head dependency artifact: [16051863416](https://github.com/armanpreet-singh/meowCord/actions/runs/47804851128/artifacts/16051863416), 5,851,021 bytes, digest `sha256:1adecf811abeb5fc1fedc554da2bf110f0d8c675aae03bcb5c8ba1da435ac6f6`.
- Post-merge main dependency inventory: [47806675663](https://github.com/armanpreet-singh/meowCord/actions/runs/47806675663), passed.
- Post-merge artifact: [16053731965](https://github.com/armanpreet-singh/meowCord/actions/runs/47806675663/artifacts/16053731965), 5,851,021 bytes, digest `sha256:c499159590c848e209d2c56f4f9cc00c8fa32aff2dc18bc2fe7070b7af1e681c`.

The three archive checksums match Cargo.lock. Three normalized manifests match package name, version and MIT. All seven upstream files match the immutable InfluxData Git blob identities and byte sizes. The compact archive/source manifests were independently verified. All three P0.17 pbjson rows remain OPEN; evidence capture is not a legal disposition or redistribution approval.
