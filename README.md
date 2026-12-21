# MindYourSpec

A lightweight **World of Warcraft: Forever** addon (`Interface: 16001`) that gives you a crisp, spec-aware **"Remember this:"** reminder:

* **On login** (`PLAYER_ENTERING_WORLD`) — shows the hint for your active spec (`Solo` or `Group`).
* **On dual-spec swap** (`ACTIVE_TALENT_GROUP_CHANGED` / `PLAYER_TALENT_UPDATE`) — detects your newly active spec from talent points and shows its hint immediately.
* **On entering a group** (`GROUP_ROSTER_UPDATE`, solo → party/raid only) — shows your active spec's **Group** reminder without spamming.

Covers **all 9 classes / 27 specializations** (plus pre-talent `General` leveling defaults):

* **Druid** — Balance, Feral, Restoration
* **Hunter** — Beast Mastery, Marksmanship, Survival
* **Mage** — Arcane, Fire, Frost
* **Paladin** — Holy, Protection, Retribution
* **Priest** — Discipline, Holy, Shadow
* **Rogue** — Assassination, Combat, Subtlety
* **Shaman** — Elemental, Enhancement, Restoration
* **Warlock** — Affliction, Demonology, Destruction
* **Warrior** — Arms, Fury, Protection

## Display
* **Chat output** — compact, class-colored reminder.
* **Popup banner** — movable, auto-fading frame (drag with Left-Click to reposition, Right-Click or `X` to dismiss). Position is saved between sessions. Includes **"Do not show again today"** (daily snooze per character) and **"Do not show for this spec and character again"** buttons.
* Both outputs can be toggled independently.

## Slash Commands (`/mys` or `/mindyourspec`)
| Command | Action |
| :--- | :--- |
| `/mys` | Re-show the hint for your current spec & mode |
| `/mys solo` | Preview your current spec's **Solo** hint |
| `/mys group` | Preview your current spec's **Group** hint |
| `/mys all` | Show both **Solo** and **Group** hints in chat and in a single combined banner |
| `/mys set solo <text>` | Save a custom **Solo** hint for your current `Class + Spec` |
| `/mys set group <text>` | Save a custom **Group** hint for your current `Class + Spec` |
| `/mys reset` | Reset your current spec back to the default hints |
| `/mys reset all` | Clear all custom overrides |
| `/mys unmute [all]` | Re-enable muted automatic reminders for the current spec (or all specs) on this character |
| `/mys chat` | Toggle chat output on/off |
| `/mys banner` | Toggle popup banner on/off |
| `/mys leave` | Toggle showing the **Solo** hint when leaving a group |
| `/mys help` | Show command help in chat |

## Installation
Copy the `MindYourSpec` folder (containing `MindYourSpec.toc`, `HintsData.lua`, and `Core.lua`) into your WoW: Forever `Interface\AddOns\` directory and run `/reload`.

## Running Tests
Requires `lua` and `luac` on `PATH`:

```powershell
luac -p HintsData.lua
luac -p Core.lua
lua tests\test_mindyourspec.lua .
```

## Notes & References
Default hints are short, original one-line summaries of general gameplay mechanics and spell priorities (no verbatim guide prose copied), cross-checked against public **WoW: Forever** class resources on [Icy Veins](https://www.icy-veins.com) and [Method.gg](https://www.method.gg/guides/wow-forever). Every hint can be customized in-game via `/mys set`.

## License
Released under the [MIT License](LICENSE).
