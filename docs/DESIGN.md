# IRONVALE design notes

One page every session (Claude, Codex, the owner) builds toward. Change it when the owner decides something new.
Research behind it: `docs/research/` and `docs/audit/`.

## What IRONVALE is

A medieval castle RTS on Roblox: build an economy, train an army, take the enemy castle. It is the only real
base-building RTS on the platform with story, ranked play and a sandbox. Players come for the battles and stay for
the armies they collect and the friends they play with.

## Pillars (in priority order)

1. **A battle in under a minute.** The first fight happens within 60 seconds of pressing Play. Nothing in the
   first session asks the player to read before they act.
2. **Short matches that always end.** Swiftplay is the default and ends by 15 minutes (sudden death at 12).
   Full war (30-45 min) stays for veterans.
3. **Nobody waits alone.** Every queue offers bots after 20 seconds. Friends get one obvious way to play together.
4. **Battles feel heavy.** Every hit, death and castle break has a visible and audible response. Armies read as
   armies at the default camera on a phone.
5. **Fair to everyone.** Money buys looks, never in-match power. Losing a match still earns something; surrender is
   always one tap away.
6. **Something to come back for.** Daily rewards, a weekly live siege, story chapters with named enemies, pets and
   skins with visible collection progress, a welcome-back gift after a week away.

## Feel targets

| Moment | Target |
| --- | --- |
| Join to first control | under 20 s |
| Play to first fight | under 60 s |
| First reward | within 3 min |
| Swiftplay match | 8-15 min |
| Queue wait before a bot offer | 20 s |
| Hit feedback | flash + sound on every hit, under 0.1 s |
| Unit at default zoom (1080p phone) | 24 px tall or more |
| Phone frame rate in a 60 vs 60 sandbox | 30 fps or more |

## Decided (do not re-open without the owner)

- Pets and playstyles do not get stronger paid in-match power (item 6 of the December research was declined).
- The live place is only saved and published by the owner. Code lives on `claude/*` and `codex/*` branches.
- Work and playtests happen in the one main place in Studio (no test copies). Nobody but the owner saves or publishes it.
- Original art, sounds and music only; no copying other games or creators.

## How we check work

- `bash tools/check/check.sh`: Selene, luau-lsp (unknown globals and syntax) and the rule modules' own tests (Lune).
  Tools install with `rokit install`.
- Feel changes: a short playtest in the main place (stop play, save nothing), with what was tried and what it felt like written in the PR.
- Player numbers: Creator Hub analytics (retention D1/D7, session length, funnel).
- Player words: the in-game Feedback button (read with `tools/check/read_feedback.lua` in Studio).

## Open questions

- Phone frame rate with 120 units has not been measured.
- Is 15 minutes the right Swiftplay limit? Check average match length in analytics after a week.
