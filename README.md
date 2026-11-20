# IRONVALE | Castles & Conquest

Private source repository for Roblox place **78519905614067**. The initial commit captures 297 Luau scripts from the Studio Edit session after Claude saved draft **v1593**.

## Claude Code and Codex

| Agent | Starting branch | Role |
| --- | --- | --- |
| Claude Code | `claude/work` | Implement and test a focused change, then open a pull request to `main`. |
| Codex | `codex/review` | Review the pull request and verify the build and gameplay changes. Start a separate feature branch when implementing. |

Open each agent in its own checkout. Tell the reviewer the pull request URL and expected behavior. The author addresses review findings on the same branch, and the owner merges and publishes when ready. Both agents read [AGENTS.md](AGENTS.md). Use fresh branches from `main` for later tasks.

## Studio testing

1. Install Rojo 7.7.1 with `rokit install` or the official release. Use `rojo plugin install` on a new machine. [Rojo installation](https://rojo.space/docs/v7/getting-started/installation/)
2. Check the branch with `rojo sourcemap default.project.json` and `rojo build default.project.json --output ironvale-scripts.rbxlx`.
3. Open a disposable local copy of the current IRONVALE place in Studio. The copy supplies maps, models, animations, Workshop content, and the private admin configuration. The `rojo build` output is a script-only build check. Player profiles in an unpublished copy are kept in memory for the duration of the playtest.
4. Run `rojo serve default.project.json` from the agent's checkout. In the copy, open **Plugins → Rojo**, connect to **localhost:34872**, and review the proposed changes. Cancel if the patch targets an unexpected instance or deletes Studio content.
5. Test the affected behavior, stop the playtest, and disconnect Rojo before switching branches or closing the copy. Record the result in the pull request.

Rojo manages scripts in the paths listed in [default.project.json](default.project.json). The project points at local place ID `0` and preserves unknown instances in shared containers. Studio owns the live place, including Workspace, maps, assets, animation data, and the admin allowlist. See [Roblox's partially managed Rojo guide](https://create.roblox.com/docs/projects/rojo/partially-managed).
