# Multiplayer screen redesign (pass 217)

Branch `claude/multiplayer-screen`, built on `claude/ui-16`. Only `src/ReplicatedStorage/RTS/RTSHomeScreen83.luau` changes in code.

## What changed
- **Match speed**: two large tiles with icon, name, length and rules. The separate "Swiftplay rules" row is gone; its numbers still come from `C.Match.Swiftplay`.
- **Battle size**: picture cards with Blender-rendered stud-voxel knights in team colours (1v1, 2v2, 3v3, FFA), from `art/modecards/modecards.py`. The picked card is gold-tinted; the others are dimmed; blocked or unavailable cards are dimmed more.
- **Playstyle**: a chip with the playstyle portrait beside the Find button, instead of a row at the bottom of the scroll. It still opens Playstyles.
- **Sheet**: on Play and Skirmish the sheet is lighter at the top and dense behind the button, so the battlefield shows. Other pages are unchanged; `render()` resets the footer.
- **Sizing**: the cards take the height that is left. On phones (height under 480) the captions and descriptions hide so everything fits one screen.

Remote calls are unchanged: `O.Join`, `O.Navigate`, `O.Refresh` and the queue paths are the same calls.

## Images (uploaded with the owner's OK)
| Card | Asset |
|---|---|
| 1v1 | rbxassetid://122005912838790 |
| 2v2 | rbxassetid://126321997462437 |
| 3v3 | rbxassetid://139697686821310 |
| FFA | rbxassetid://122369756769382 |

Render: `blender -b --factory-startup --python art/modecards/modecards.py -- 1v1|2v2|3v3|FFA` writes `art/modecards/out/<card>.png` (640x400, transparent).

## Build and test
- `lune` compile check of the module: OK.
- Live place: hash-checked before each patch (live matched the repo). Backups are in `ServerStorage.RTSBackups`: `RTSHomeScreen83_pre217_multiplayer_*`, `_pre217b_cardart_*` and `_pre217c_phone_*`. After each patch, the live source hash matched the repo file. The place has not been saved.
- Studio playtest: Swiftplay at 1914x764, the Full war toggle (shows 3v3 and the footnote changes), and a phone emulated at 844x390 by resizing the menu root. No new console errors.
- Screenshots are in `docs/research/ui/`: `multiplayer-before-desktop.jpg`, `multiplayer-after-desktop-swiftplay.jpg`, `multiplayer-after-desktop-fullwar.jpg`, `multiplayer-after-phone-844x390.jpg`, and `multiplayer-draft-castles-rejected.jpg` (the first draft, rejected).

## Not tested
- The queued state, Practice > Skirmish, and party-blocked cards were not playtested. They share the same code path.
- No real phone device.

## For the owner
- Save the place to keep the live patch. The `RTSHomeShell112` repo copy differs from live by one trailing byte; it is untouched here.
