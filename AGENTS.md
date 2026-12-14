# IRONVALE | Castles & Conquest

Read [README.md](README.md) for the source layout and Studio test workflow. The repository starts from the Studio Edit session after draft v1593.

- Claude Code implements on its feature branch. Codex reviews the proposed diff, runs the build and relevant tests, and can implement a separate task on its own branch. Swap roles when the other agent authors a change.
- Before editing, check the active Git branch and working directory. Coordinate ownership of shared files such as `RTSServer`, `RTSClient` and `Constants`. Use focused changes and preserve unrelated work.
- Keep Studio-authored content in Studio. Keep the live admin allowlist in the Studio place and follow the [sync instructions](README.md#studio-testing) for disposable copies.
- Preserve authored maps, Workshop canvases, art, and saved profiles. Review server authority, remote validation, and persistence behavior when a change touches those systems. Check that configuration changes reach the final assembled values in `ReplicatedStorage.RTS.Constants`.
- Record the exact build and playtest steps and their results in the pull request. Flag any manual Studio content changes the owner needs for integration.
- The owner approves merges and controls Roblox saves and publication.

## Design and checks

Read [docs/DESIGN.md](docs/DESIGN.md) for the pillars, feel targets and decisions. Run `bash tools/check/check.sh` before opening a pull request (`rokit install` provides Selene, luau-lsp and Lune).
