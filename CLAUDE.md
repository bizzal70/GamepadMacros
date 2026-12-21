# GamepadMacros

Ready-made macros for controller and Steam Deck players. One addon, one repository: `bizzal70/GamepadMacros`. Split out of MacroKit on 2026-11-08 at the user's request ("rename the tab to Gamepad macros and make sure it is a separate addon"): MacroKit 0.6.0-0.6.2 had these as a Controller tab; MacroKit 0.7.0 removed them.

## Workflow

- **No local `.git`.** GitHub holds all history; work in a throwaway clone.
- **Never write Lua through a shell heredoc**: it collapsed `\\` to `\` once (ZoomPad's invisible minimap button). Use the Write/Edit tools. `tests/run.py` fails on single-backslash texture paths.
- **Tests:** `python tests/run.py` runs `tests/test_gamepadmacros.lua` in Lua 5.1 (lupa) against `tests/wow_stub.lua` (a copy of MacroKit's). They prove the addon's own logic only.
- **Releases:** a `v*` tag runs the BigWigs packager; the CurseForge token secret may be `CF_API_KEY` or `CF_KEY`.
- **Client install:** `C:\Program Files (x86)\World of Warcraft\_forever_\`.

## How it works

- `Pack.lua`: `ns.List()` builds the macros for the character's class; `ns.ControllerInUse()` is true once `GAME_PAD_ACTIVE_CHANGED` has fired with true this session (connected devices are not enough: the user's PC reports two with none in use). Without `C_GamePad`, true.
- `Core.lua`: add (only on request), add all, remove (only what it made: `GamepadMacrosDB.generalMade` for account-wide General macros, `GamepadMacrosCharDB.made` for Heal Me), the Quest Item updater (`EditMacro`, out of combat, only if this addon made it), and taking over `MacroKitDB.generalMade` entries on `PLAYER_LOGIN`.
- Bag reading (0.3.8, lag fix after a CurseForge report): `Snapshot()` in Pack.lua reads bags 0-4 once into { id, spell, level, min } per item kind, kept until `ns.BagsChanged()` (BAG_UPDATE_DELAYED, or GET_ITEM_INFO_RECEIVED for an item in `requested`). Items with no use spell are requested once, only if not `C_Item.IsItemDataCachedByID`. GET_ITEM_INFO_RECEIVED for our items is coalesced with a 0.3 s C_Timer. Never go back to scanning bags per macro.
- Bag-item macros (0.2.0): `ns.BestBagItem(spells)` picks the highest item level usable item whose use spell (C_Item.GetItemSpell) is one of the given names: "First Aid" (bandages), "Food"/"Drink"/"Refreshment", "Healing Potion". Hearthstone is item 6948. `ns.UpdateItemMacros()` rewrites every macro with a `Body` function that this addon made. These spell names are classic ones, unchecked in Forever.
- Heal Me (0.3.6): one line, `/cast [help,nodead][@player] Name` (0.3.7: a living friendly target, else yourself) for the first spell in `casts` the character knows. No ranks: Forever's /cast by name casts the highest rank (combat log 2026-11-22: macro Smite hit in Rank 2's range). 0.3.4-0.3.5 wrote `Name(Rank N)`, which also works, then reverted at the user's request.
- Done Fishing (0.15.0): `ns.TrackGear()` (Pack.lua) runs before the macros are updated: with no pole held it notes slots 16, 17, 1, 10, 8 in `GamepadMacrosCharDB.gear`; with a pole on (`fishing`) the note is frozen; once the pole is off it stays frozen up to 30 s while something is still missing, so a second press can finish. `ns.DoneFishingBody()` writes `/equipslot` lines for the slots that differ.
- `Window.lua`: the "Gamepad macros" window. Since 0.3.3 nothing has a fixed size: `Layout` measures every FontString (GetStringWidth/GetStringHeight, falling back to an estimate from the font size) and sizes rows, buttons and the window to fit; width grows with GameFontHighlight's size over 12; the window is SetScale'd down if taller/wider than UIParent (0.92 / 0.95). Re-laid out on show, a frame later, and on UI_SCALE_CHANGED / DISPLAY_SIZE_CHANGED. Written because text overlapped on the Legion Go 2 but not on the PC (cause never seen). `MinimapButton.lua`: shown only once a controller is used.
- None of the macros' game commands (`C_EquipmentSet`, `/equipset`, `C_PartyInfo.LeaveParty`, the emotes, `item:ID` in `/use`) have been checked in Forever yet.

## Client facts

See MacroKit's CLAUDE.md: Forever is Retail-based (Midnight 12.x API), TOC interface 16001, secret values active in combat, wrap first-time API use in `pcall`.

## Other languages (0.6.2, 2026-11-28)

- Union, never replace: every English name stays, and the client's own name from a spell ID is ADDED. `SPELL_IDS` in Pack.lua (English name -> rank-1 ID of the original game, unverified on Forever) for HEALS/BUFFS/REZ. `ns.Knows(name)` (Core.lua) = `ns.KnowsByName(name)` (the old check, asked first) OR `IsPlayerSpell(id)` OR knows `ns.LocalSpellName(name)`. Macro text and descriptions use `CastName(name)`: English when known by the English name (always on an English client), else the localized name if known, else English, so English bodies are byte-identical and no existing macro is rewritten. `ns.Status` names a missing spell as the client does. Window icons fall back to `GetSpellTexture(id)`.
- Length: NearestBody/RezBody drop the soft target / mouseover and then the name after `#showtooltip` when over 255 bytes (German "Heiliges Licht" already drops the soft target).
- Items: bandages also by `GetItemInfoInstant` class 0 subclass 7; potions also by the name of spell 439; food/drink also by spells 433/430; Well Fed also by the lower-cased name of spell 19705. Tests: a fake German client at the end of `tests/test_gamepadmacros.lua`.

## Controller B closes windows (2026-11-22)

- `ns.CloseWithPadB(window, name)` in PadClose.lua (first in the TOC): every window listed in `UISpecialFrames` also calls it. While the window is shown, `SetOverrideBinding(window, true, "PAD2", "CLICK <name>PadClose:LeftButton")` points the controller's B at an invisible, mouse-disabled button that hides it; `ClearOverrideBindings(window)` on hide. On PLAYER_REGEN_DISABLED (still allowed then) every override is cleared, so B is never borrowed in a fight; PLAYER_REGEN_ENABLED borrows it again for open windows. Any new window: add it to UISpecialFrames and call `ns.CloseWithPadB` right after. Not yet confirmed in game.
