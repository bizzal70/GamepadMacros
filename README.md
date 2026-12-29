# GamepadMacros

Ready-made macros for playing World of Warcraft: Forever (client 1.60.x) with a controller, on a PC or a handheld like the Legion Go or Steam Deck: things a controller makes awkward, each turned into one button for your gamepad's action bar.

## The macros

| Macro | What it does |
|---|---|
| Heal Me | Heals the friendly player you have targeted, otherwise yourself, even with an enemy targeted (Holy Light, Lesser Heal or Heal, Healing Touch, Healing Wave; paladins, priests, druids and shamans) |
| Heal Nearest | Heals the friendly player under your mouse (or your soft target with a controller); otherwise the friendly player nearest to you, never yourself, and nothing is cast with nobody else near. Your target is put back afterwards (it uses the focus, so a focus you set is cleared) |
| Rez Nearest | Brings back a dead friendly player: the one under your mouse, else the one you've targeted, else the nearest if they're dead (Resurrection, Redemption, Ancestral Spirit or Rebirth; priests, paladins, shamans, druids) |
| Buff Nearest | Your best buff on the friendly player nearest to you, never yourself: Power Word: Fortitude, Arcane Intellect, Mark of the Wild, or Blessing of Kings or Might (priests, mages, druids, paladins) |
| Quest Item | Uses the quest item in your bags: one that starts a quest first, else a quest item you can use. GamepadMacros keeps it pointing at the right item as your bags change |
| Bandage | Uses your best bandage |
| Eat & Drink | Starts with what you need most: a paladin, priest, shaman or druid drinks first (you can heal yourself); a mage, warlock or hunter starts with the lower bar; a warrior or rogue only eats. Once you are sitting, a second press uses the other one. Back to the first when you move or stand up. Skips buff (Well Fed) food |
| Potion | Drinks your best healing potion |
| Recover | Potion in a fight, Eat & Drink out of one: one button in place of those two |
| Mana Potion | Drinks your best mana potion (classes with mana) |
| Healthstone | Uses the Healthstone in your bags, whichever kind |
| Mount | Gets on your mount (a favorite first), or off it on the next press; leaves travel form first. Mounts come at level 40 |
| Hearth | Uses your Hearthstone |
| Fish | Puts on your fishing pole if it is in your bags, then casts Fishing. In a fight, or with an enemy targeted, it puts your weapons back instead, so Done Fishing can come off your bars. If the cast misses the water, your weapons go back on by themselves (Options can turn that off) |
| Done Fishing | Takes the pole off and puts back the weapon and off hand you held before it (and a hat, gloves or boots you changed while fishing). Nothing to save first |
| Save Gear | Saves what you are wearing as the gear set "GamepadMacros" |
| Wear Gear | Puts that gear set back on (not in combat) |
| Mark Target | Puts a skull over your target; press again to take it off |
| Ready Check | Asks your group if everyone is ready |
| Leave Group | Leaves your party or raid |
| Hello, Thanks, Follow Me, Need Help | The /wave, /thank, /followme and /helpme emotes, for when there is no keyboard to type on |
| Screenshot | Takes a screenshot, the same as the Print Screen key, for when there is no keyboard |

The macros that use something from your bags (Quest Item, Bandage, Eat & Drink, Potion, Recover, Mana Potion, Healthstone, Mount, Fish) follow your bags as they change, outside combat, and always pick the best item your character is high enough to use. Done Fishing follows what you wear in the same way. All but Heal Me, Heal Nearest, Buff Nearest and Rez Nearest are account-wide General macros, so they use none of a character's 18 macro slots and every character shares them.

## Using it

New here? **How to use**, at the top of the window (or `/gpm how`), is one short page with the few things to know. It shows by itself the first time a new player opens the window.

Type `/gpm` (or `/gamepadmacros`), or use the minimap button, which shows once you use a controller (press a button or move a stick), so it stays out of the way when you play with mouse and keyboard.

The window lists the macros under headings (Healing and help, From your bags, Travel and fishing, Gear and group, Say and show), with counts along the top and the macro you choose shown in full beside the list: what it does, its text as it is now, and its buttons. Nothing has to be hovered, so it works the same on a controller.

1. Click **Add** on a macro, or **Add all** (the controller's **Y**).
2. Click **To bar**: the macro goes on the first empty button of your action bars. Or drag it from the window onto a slot (or click it once to pick it up, then click the slot). Rows say *On your bars* once it's there.

With a controller there is **Set button** in place of To bar: choose it, then press the button you want the macro on. That can be a D-pad direction, or any of the eight buttons while you hold the left trigger, the right, or both. If the button has something already, it says what, and only replaces it when you press the button again. If the macro was on another button, that one is cleared (a stance's own bar is kept separate). **First free button** picks one for you, and B cancels. Nothing is cast while the page is open. The list then says which button each macro is on.

Nothing is added until you ask. A macro you made yourself with the same name is never overwritten: if one only looks like GamepadMacros' own (a plain "use this item" Potion, say), it's left alone, and its row offers **Keep updated** in case GamepadMacros really made it and lost track. **Remove** in the window asks you to press it twice. Each time you log in, the macros GamepadMacros added are brought up to date with the version you have installed (it says in chat which ones changed); one you have edited yourself is left alone. If the game cannot do something (gear sets, for example), that macro says what it needs instead of being added.

| Command | What it does |
|---|---|
| `/gpm` | Open the window |
| `/gpm add` | Add every macro you are missing |
| `/gpm remove` | Delete the macros GamepadMacros added (your own stay) |
| `/gpm dim` | Gray out bag macros with nothing to use in your bags (food, potions, bandage, healthstone, quest item), on or off. Also in the window's **Options** |
| `/gpm button` | Minimap button on or off |
| `/gpm debug` | Version and what the bag macros use, for a bug report ([issues](https://github.com/bizzal70/GamepadMacros/issues)) |

GamepadMacros is also in Esc > Options > AddOns, and has a key binding to open the window (Options > Keybindings > AddOns). The window remembers where you drag it.

These macros were part of MacroKit 0.6; they moved here in their own addon. Ones MacroKit added are taken over.

## Controller

With the game's controller menus on, a line under the window says what each button does right now, with pictures that match your controller (Xbox, PlayStation or Nintendo). This page uses the Xbox names: on a PlayStation controller A is Cross, B is Circle, X is Square and Y is Triangle, and on a Nintendo one A and B, and X and Y, are the other way around.

With a game controller, the **B** button closes the Gamepad macros window, like the X and Escape do. While a window is open, B closes it; once it is closed, B goes back to whatever you have it set to. When a fight starts, B goes straight back to its usual job, even with the window open.

On a small screen (a handheld such as the Steam Deck or Legion Go) the list gets shorter and scrolls, rather than the text getting smaller.

## Found a bug?

If something goes wrong, GamepadMacros notes the Lua error and says so in chat once. Type `/gamepadmacros errors` to see what it noted, or `/gamepadmacros errors copy` to open it ready to copy (Ctrl+C), then paste it into a comment on the addon's CurseForge page or an [issue on GitHub](https://github.com/bizzal70/GamepadMacros/issues). Read it first: it can name items or characters. `/gamepadmacros errors clear` empties the log.

## More from this author

Other small addons for World of Warcraft: Forever, all free:

- **[Bizzal's Forever Toolkit](https://www.curseforge.com/wow/addons/bizzals-forever-toolkit)** installs all of these at once with the CurseForge app, and shows in one window which you have, what each adds to the others, and when one needs updating.
- **[MailMate Forever](https://www.curseforge.com/wow/addons/mailmate-forever)** gives you a clean mail window: take everything in a press, and send to your own characters in a press.
- **[BagMate](https://www.curseforge.com/wow/addons/bagmate)** gives you a clean bank window and clean bags: move things in a press, put materials in all at once, and see what each of your characters keeps. Gear your SecondOpinion plan wants gets its own group.
- **[GatherLog](https://www.curseforge.com/wow/addons/gatherlog)** remembers ore, herbs, fishing pools, skinning spots, chests and rares across all your characters, and guides you back to the best spots.
- **[MouseTip](https://www.curseforge.com/wow/addons/mousetip)** shows tooltips at your mouse cursor, or in a corner of the screen when you use a controller.
- **[JunkMate](https://www.curseforge.com/wow/addons/junkmate)** sells junk and repairs at vendors, makes room for loot when your bags are full, and tidies your bank.
- **[AltGlance](https://www.curseforge.com/wow/addons/altglance)** shows all your characters at a glance: level, gold, rested and where you left them, with a profession planner that says what to send to whom.
- **[SwiftQuest](https://www.curseforge.com/wow/addons/swiftquest)** accepts quests and hands them in as soon as you talk to the quest giver, without ever choosing a reward for you, and points out which reward is an upgrade.
- **[SessionRecap](https://www.curseforge.com/wow/addons/sessionrecap)** keeps a running tally of your play session: gold, experience per hour, quests, gathering and loot.
- **[MacroKit](https://www.curseforge.com/wow/addons/macrokit)** adds ready-made macros for your class and spec, for all nine classes, and never overwrites your own.
- **[ZoomPad](https://www.curseforge.com/wow/addons/zoompad)** puts big + and - buttons on screen that zoom the camera, made for handheld touchscreens like the Legion Go and Steam Deck.
- **[FDR - Flight Data Recorder](https://www.curseforge.com/wow/addons/fdr-flight-data-recorder)** times every flight-master flight and counts your next one down to landing.
- **[AuctionMate](https://www.curseforge.com/wow/addons/auctionmate)** gives you a clean auction house window: what to price things at, shopping lists, and which of your auctions are undercut. With SecondOpinion, its Upgrades tab shows the gear for sale that your AI picked.
- **[TalentMate](https://www.curseforge.com/wow/addons/talentmate)** picks a leveling talent build for your class and the tree you want, from Forever community guides, and says which talent to take with each new point, and why.
- **[SecondOpinion](https://www.curseforge.com/wow/addons/secondopinion)** records your fights, shows what to fix first with the evidence, and writes a report your own AI (Claude, ChatGPT, any chat) can coach you from. Its plan picks your gear: first at the auction house with AuctionMate, and grouped first in your bags with BagMate.
- **[RangeShade](https://www.curseforge.com/wow/addons/rangeshade)** shades action buttons red when your target is out of range, and flashes them when they're ready again.
- **[CooldownMate](https://www.curseforge.com/wow/addons/cooldownmate)** shows only your abilities on cooldown, in one bar you can drag anywhere, with a countdown, and your missing buffs above it. It works with macros and in fights.

## Installing

Install it from [CurseForge](https://www.curseforge.com/wow/addons/gamepadmacros) with the CurseForge app, or by hand: copy this folder into `World of Warcraft\_forever_\Interface\AddOns\` as `GamepadMacros`, restart the game, and enable GamepadMacros on the character select screen.

## Developing

- `tools\Link-Addon.ps1` links this folder into the game's AddOns folder, so edits are live after `/reload`.
- `python tests/run.py` runs the tests (`pip install lupa` once). They run the addon in real Lua 5.1 against a fake of the game's API.
- `tools\Publish.ps1 -Message "..."` runs the tests and pushes to GitHub.

## Releasing

`tools\Publish.ps1 -Message "Release x.y.z" -Tag vx.y.z` publishes and tags. The tag makes GitHub package the addon, attach the zip to a GitHub release and, once the CurseForge project ID is in `GamepadMacros.toc` and a `CF_API_KEY` or `CF_KEY` secret is in this repository, upload it to CurseForge.

Before each release: raise `## Version:` in `GamepadMacros.toc` and add the version to `CHANGELOG.md`.

## License

MIT. See `LICENSE`.
