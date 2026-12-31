# meowCord
A lightweight, Rust-first, cross-platform voice chat application focused on real-time communication, minimal resource consumption, and a clean native interface. Built with Slint, Tokio, and LiveKit, with Windows-first development and future Android and iOS support.

## Product scope

- Windows-first, audio-first group voice chat for two to four participants.
- Guest-first rooms, with no mandatory account in V1.
- Public source and public GitHub Releases.
- Official beta room creation, room joining, and LiveKit token issuance require invitation/participant authorization.
- The official beta backend enforces access. This service gate does not remove rights granted by the MIT license to independent forks or self-hosted deployments.

## Licensing

Original MeowCord-authored source code is licensed under the MIT License. See [LICENSE](LICENSE).

Copyright © 2027 Armanpreet Singh.

The Slint framework used by the desktop application follows the [Slint Royalty-free Desktop, Mobile, and Web Applications License 2.0](https://slint.dev/legal/royalty-free/2.0/), separately from the project's MIT license. Before distributing binaries, MeowCord must display the AboutSlint widget in an accessible top-level About dialog, or display the Slint attribution badge clearly on the public download webpage. Third-party components retain their own licenses and notices. See [Product and Distribution Decisions](docs/PRODUCT_AND_DISTRIBUTION_DECISIONS.md).

This repository currently contains isolated proof-of-concepts, not a complete end-user application or production backend. Invitation enforcement and token issuance are approved requirements for the future official beta service; they are not implemented by the current PoCs.

## Project handoff and completion plan

The authoritative [Project Handoff](docs/PROJECT_HANDOFF.md) records the verified implementation status, owner-approved requirements, remaining blockers, and the small, dependency-ordered tasks required to reach a Windows V1 release. Start there before taking on new work.
