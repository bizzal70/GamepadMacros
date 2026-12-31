# GamepadMacros

## 0.19.2

- **Fixed: the controller's yellow arrow could float outside the window** when the list was scrolled with the mouse wheel or the scroll bar. The cursor now moves along to the nearest macro you can see.

## 0.19.1

- **With a controller, the cursor starts on your macros,** on the one you looked at last, not on Options.
- **Fixed: the cursor could hang in empty space** after you closed a page. It now goes back to the button that opened it.
- **Easier to find in the game's addon list:** it now sits under one heading with the other addons, Bizzal's Forever Toolkit.

## 0.19.0

- **New: How to use.** One short page with pictures: adding macros, putting them on a button, a good one to start with, and fishing. New players see it once, the first time they open the window. Everyone can open it with **How to use** at the top of the window, or `/gpm how`.
- New file: needs a full restart of the game (not just /reload).

## 0.18.1

- **Your controller's own button names everywhere.** The Fish macro's explanation still said X. A PlayStation controller now shows Cross, Circle, Square and Triangle there, and a Nintendo one its own letters.
- Also with the game's controller menus turned off: the names then follow the controller you hold.

## 0.18.0

- **Set button: put a macro on the button you press.** With a controller, choose a macro, choose **Set button**, and press the button you want it on: a D-pad direction, or any of the eight while you hold the left trigger, the right, or both. No dragging, and nothing is cast while you choose.
- **Choosing a new button clears the old one,** so a macro is in one place. A stance's own bar is kept separate.
- **It never replaces something without asking.** If the button has something, it says what, and you press it again to replace it or press another. "First free button" picks one for you.
- **The list says which button a macro is on,** with your controller's own pictures, not just "On your bars".
- **Fish: no water there? Your weapons go back on by themselves.** Fish puts your pole on first, so a cast that missed the water used to leave you holding it. Never in a fight. Options can turn it off.
- **The window leaves your buttons alone after a fight** until you've let go of them for a moment.
- New file: needs a full restart of the game (not just /reload).

## 0.17.0

- **With a controller, a line under the window says what each button does right now,** and changes as you move. The pictures match your controller: Cross and Circle on PlayStation, A and B on Xbox, Nintendo's own letters. They only show while the game's controller cursor is on the window.
- New file: needs a full restart of the game (not just /reload).

## 0.16.0

- **Fewer buttons: Fish now does Done Fishing's job too.** With your pole on, Fish puts your weapons (and shield) back when you're in a fight or have an enemy targeted, and fishes the rest of the time. Done Fishing can come off your bars.
- **New: Recover.** One button for getting your health back: your best healing potion in a fight, Eat & Drink out of one. Use it in place of Potion and Eat & Drink. Add it from /gpm.

## 0.15.2

- **B, A, X and Y no longer stop working after you close a window by touching the screen.** Back on the controller, the closed window still held them.

## 0.15.1

- "On your bars" now sees every button of the controller layout. Macros on its second and third pages, or on a stance's own buttons, still said "To bar", and could be put on twice.

## 0.15.0

- **New macro: Done Fishing.** One press takes the fishing pole off and puts back what you held before it: your weapon, and your shield or off hand. A hat, gloves or boots you changed while fishing go back too. There is nothing to save first: GamepadMacros notes your weapons before the pole goes on, for each character. It is gray on your bar when there is nothing to put back. Add it in the window (/gpm), under Travel and fishing.

## 0.14.3

- Less lag on a handheld: switching between the trackpad or screen and the controller no longer looks through every frame of the game's interface each time (a short stall, twice, on every switch). It now looks once for controller on and once for off.

## 0.14.2

- The details show the whole explanation when it fits: the last line or two was cut off with "..." even with room to spare.
- Long conditions in a macro wrap instead of being cut off.
- Read all: when something still doesn't fit, a button opens the whole explanation and macro on a page of its own.
- The hint at the bottom fits its lines.
- The minimap button's tooltip goes away when you press the button, so it no longer covers the window it opens (seen with a controller).

## 0.14.1

- Chat lines now start with the suite's gold-brown name color, the same as the rest of Bizzal's Forever addons. (it was blue).
- With a controller, B closes the loot window again while one of GamepadMacros's windows is open (it used to close GamepadMacros's window and leave the loot up).
- With the D-pad, the cursor no longer gets stuck on the Options page: Up from its top row reaches the title bar (Options, close), and Down from the title bar goes into it.
- **The addon list's description names the Legion Go too:** for a controller on a PC or a handheld like the Legion Go or Steam Deck (README too).
- Under the hood: the shared controller files (PadClose.lua, DPad.lua) are now the same in every addon of the suite.
- Under the hood: when something inside the addon goes wrong, the error log keeps every answer the code was giving back (a function returning a gap, like 1, nil, 3, lost the 3).

## 0.14.0

- **New switch in Options:** "Gray out bag macros with nothing to use" (was only `/gpm dim`). It takes effect as soon as you tick it.
- **Clearer words:** the gray-out covers every bag macro with nothing for it in your bags (food, potions, bandage, healthstone, quest item), and now says so.
- **Grayed-out buttons on the controller layout:** turning your controller on or off now finds its round buttons again, without a reload.
- **Smoother on a handheld:** graying out now reads your macros once each time they change instead of on every button redraw, and no longer searches every frame at each loading screen.
- **With MacroKit too:** each addon only lights up the buttons it grayed, so one no longer undoes the other's gray.

## 0.13.0

- **Buttons with nothing to use are grayed out.** Eat & Drink, Potion and Quest Item go gray and faded while your bags have nothing for them, and light up again as soon as they do. Works on the standard bars and the controller layout's buttons. `/gpm dim` turns it off or on.

## 0.12.3

- **Fix: a paladin's Eat & Drink showed only food.** When the game hides your mana from addons, 0.12.0 took that as "no mana" and dropped the drink. Now your class decides then: only warriors and rogues go without a drink, and a paladin, priest, shaman or druid drinks first.
- `/gpm eat` says what Eat & Drink sees (health, mana, what it will use first), for a bug report.

## 0.12.2

- Mount shows a horse too before you have a mount (0.12.1 missed it).

## 0.12.1

- **No more question-mark buttons.** Potion, Quest Item, Bandage, Mana Potion, Healthstone, Eat & Drink and Mount show their own icon while there's nothing in your bags to use, and the item itself as soon as there is.

## 0.12.0

- **Eat & Drink starts with what you need most.** A paladin, priest, shaman or druid drinks first (you can heal yourself, so mana is what you sit for) and eats first only with full mana. A mage, warlock or hunter starts with whichever bar is lower. A warrior or rogue only eats: no drink step.
- The second press is skipped when that bar is already full, and between sittings the button follows your health and mana (outside combat; the game allows no macro change in a fight).
- **Potion:** a character with mana and no healing potion left drinks a mana potion instead.

## 0.11.5

- **Its page in the game's Options > AddOns is back:** the game refused to place the page's button (an error at every login), so the page wasn't listed. Fixed.

## 0.11.4

- **Smoother for hunters (and anyone eating or drinking):** your bags are only read again when they hold a different kind of item. Firing an arrow or taking a drink only changes a count, so Eat & Drink and the other bag macros no longer look every item over each time.

## 0.11.3

- **The controller cursor does less in the background:** it only looks the window over while a controller is in use, and once a second (not four times) while it stays on one button.

## 0.11.2

- **Smoother when looting, swapping gear or changing form.** Bag, gear, quest and spell changes come in bursts. The macros are now brought up to date once, a moment after the last one, instead of once per change. Each update also reads your bags and mounts once instead of up to three times.
- Errors from other addons cost less.

## 0.11.1

- **The button on the game's Settings page closes that window cleanly.** It now presses the Settings window's own Close button, as you would, instead of closing it from the addon. Closing it from an addon could leave the controller stuck afterwards.

## 0.11.0

- **A new window.** The macros in one scrolling list under headings (Healing and help, From your bags, Travel and fishing, Gear and group, Say and show), with the one you choose shown in full beside it: what it does, its text as it is now, and its buttons. Nothing has to be hovered, so it works the same on a controller. Counts along the top show what is ready and how full your General macro slots are. On a small screen the list gets shorter and scrolls instead of the text shrinking.
- **New macros:** Mount (gets on your mount, a favorite first, or off it; mounts come at level 40), Mana Potion, Healthstone (any kind, by name), Fish (puts your fishing pole on first if it's in your bags), Mark Target (skull on your target, press again to clear) and Ready Check.
- **Remove one macro** from its details (press twice).
- **Options page** for the minimap button.

## 0.10.1

- **The controller's Y:** a grayed-out button no longer takes the Y (pressing it did nothing, and the game took the press for its own), and the game's yellow pointer is put away if it stays on screen after a window closes (it held the stick and D-pad until the screen was tapped).

## 0.10.0

- **Y presses Add all,** with a controller; the button shows a Y.
- **The controller's D-pad moves through the window:** A presses, B closes, and the cursor goes where you look: Up and Down keep to the same column, Left and Right to the same row, and back the way you came returns you.

## 0.9.2

- **Text no longer overlaps in the window on a handheld:** wrapped text (the line under the title, a long description such as Eat & Drink's) is measured the way that holds on Forever, so each row is as tall as its text and nothing runs into the row below. "On your bars" stays on one line.

## 0.9.1

- **Screenshot in 3s is gone again:** it couldn't catch an item's tooltip after all (in gamepad mode a bag item's tooltip doesn't open just by selecting it). If you added it, it's removed at login, unless you changed its text. The plain Screenshot macro stays.

## 0.9.0

- **Screenshot in 3s:** takes the screenshot 3 seconds after you press it, so you can move the controller back onto an item first and catch its tooltip in the picture (pressing any button closes a tooltip).

## 0.8.1

- **Every failure goes in the error log:** when a part of GamepadMacros runs into trouble and carries on (the ones it used to catch quietly), that's now noted in the error log too, with which part it was, as well as Lua errors. `/gamepadmacros errors` shows them; with your saved data shared, they can be read from either device.

## 0.8.0

- **Screenshot:** a new macro that takes a screenshot, the same as the Print Screen key, for a handheld or controller with no keyboard. Put it on a bar you reach with the controller; the game says "Screen captured" in chat.

## 0.7.0

- **Found a bug? Copy it:** when GamepadMacros hits a Lua error it now notes it (the last 25, repeats counted rather than repeated) and says so in chat once. `/gamepadmacros errors` lists them, `/gamepadmacros errors copy` opens them ready to copy into a comment on CurseForge or an issue on GitHub, and `/gamepadmacros errors clear` empties the log. The game's own error handling is unchanged.

## 0.6.2

- Works on non-English game clients too: Heal Me, Heal Nearest, Buff Nearest and Rez Nearest are offered once your character knows the spell, and cast it by the name your game uses (for example "Heiliges Licht" on a German client). Bandage, Potion and Eat & Drink find your bandages, healing potions, food and drink, and still leave Well Fed food for you, in any language.
- Nothing changes on an English client: your macros stay exactly as they are.

## 0.6.1

- The minimap button can be turned on or off in Esc > Options > AddOns > GamepadMacros, not only with `/gpm button`.
- On a handheld the minimap button is back straight after a /reload or login: GamepadMacros remembers that the controller was the last thing used on this computer.

## 0.6.0

- **Heal Nearest heals the friend you point at first:** the friendly player under your mouse, or with a controller the game's soft target, when they're alive. Only with nobody pointed at does it go for the nearest friendly player as before. Heal Nearest and Buff Nearest macros you already have are brought up to date by themselves (outside combat).
- **New: Rez Nearest** for priests, paladins, shamans and druids: brings back a dead friendly player, the one under your mouse, else the one you have targeted, else the nearest if they're dead. Offered once your character knows the spell (Resurrection, Redemption, Ancestral Spirit, Rebirth); added only when you ask, as a character macro.

## 0.5.0

- **To bar:** a macro in your list but not on your bars has a To bar button that puts it on the first empty action button on screen, no dragging needed. Rows say "On your bars" once it's there.
- **Your own macros are safer:** a Potion, Bandage, Quest Item or Eat & Drink macro that only looks like GamepadMacros' (a plain "use this item" macro) is no longer taken over by itself. If it really is one GamepadMacros made and lost track of, its row has a Keep updated button.
- **Remove asks you to press it twice,** so a slip can't delete your macros.
- When your character macros are full and MacroKit is installed, it says you can make room there.
- The window remembers where you put it.
- GamepadMacros is listed in Options > AddOns, and has a key binding to open its window.
- A one-time welcome line, and `/gpm debug` now starts with the version, for bug reports.

## 0.4.0

- **Heal Nearest:** your heal on the friendly player nearest to you, never yourself (Heal Me is for that). With nobody else near, nothing is cast.
- **Buff Nearest:** your best buff on the friendly player nearest to you: Power Word: Fortitude (priest), Arcane Intellect (mage), Mark of the Wild (druid), Blessing of Kings or else Might (paladin). Never yourself.
- Both put your own target back straight afterwards, so you can keep fighting. They use the game's focus to do that, so any focus you had set is cleared.

## 0.3.9

- **Controller:** when a fight starts, B goes straight back to its usual job, even with a GamepadMacros window open (it used to stay on closing the window until the fight ended). It closes the window again once the fight is over.

## 0.3.8

- **Fixed lag when opening your bags**, worst on the first opening after logging in (thanks SaltyBob for the report). Each bag change used to read every bag slot about ten times over and ask the game to load every item without a use, which then started it all again as each item arrived. Now the bags are read once and kept until they change, an item is asked for only once and only if the game has not loaded it, and a burst of arriving items brings the macros up to date once.

## 0.3.7

- **Heal Me heals your friend too.** With a friendly player targeted, it heals them; otherwise it heals you, including with nothing or an enemy targeted (your target stays on the enemy) or a dead friend targeted. A Heal Me you have not edited is updated by itself when you log in.

## 0.3.6

- Heal Me names the heal without a rank again ("/cast [@player] Lesser Heal"). Forever's combat log shows that casting a spell by name already casts your highest rank, so the rank is not needed.

## 0.3.5

- Heal Me is tidier: just the one heal, your best, at its best rank ("/cast [@player] Lesser Heal(Rank 3)"; a priest switches to Heal once learned). It still moves up by itself when you learn a new rank.

## 0.3.4

- **Heal Me casts your best rank.** In Forever, casting a heal by name alone casts Rank 1. Heal Me now names your highest learned rank ("/cast [@player] Lesser Heal(Rank 3)"), followed by the name alone in case a rank is not accepted. When you learn a new rank, Heal Me moves up to it by itself, and chat says so. A Heal Me you have edited yourself is left alone.

## 0.3.3

- **The window now sizes itself to its text.** Each time it opens, every name, description, status and button is measured, and the rows, buttons and window are made as big as their text needs, so nothing overlaps whatever text size, font or screen you play with (a handheld like the Legion Go or Steam Deck included). Long descriptions wrap onto a second line, the bottom buttons stack if they do not fit side by side, and if the window would still be taller or wider than your screen it is scaled down to fit.

## 0.3.2

- **Controller:** the B button now closes GamepadMacros's window, like the X and Escape. While one is open, B closes it; once it is closed, B does whatever you have it set to again.

## 0.3.1

- When you log in, GamepadMacros checks every macro it added and brings it up to date with the installed version, so improvements in later versions reach macros you added before. It says in chat which ones it updated. A macro you have edited yourself is left as it is.

## 0.3.0

Eat & Drink, rebuilt around two simple steps:

- **First press: your best plain food.** As soon as its short cast finishes and you are eating, the button turns into **your best plain drink**, so the second press drinks too.
- **Back to the food** when you drink, move, stand up, or go into combat (or after 30 seconds if the game never shows the eating buff).
- **Buff food and drink are skipped:** anything that makes you Well Fed is left for you to use yourself.
- The button always shows the item the next press uses.

## 0.2.7

- Eat & Drink turns into your drink as soon as you finish the short cast of eating, even when GamepadMacros cannot recognize Forever's eating buff (before, it could stay on the food, and a second press only said a more powerful spell was already active). It turns back into the food 30 seconds later or when you get up.
- `/gpm debug` also lists your food, your drink, whether you count as eating or drinking, and your buffs.

## 0.2.6

- Fixed: the buttons for Eat & Drink, Bandage, Potion and Quest Item kept their fixed picture (Eat & Drink always showed a turkey), whatever item they were set to use. They now have the question-mark icon, which makes the button show the item the macro uses right now: your food, then your drink once you are eating, or your next food when one runs out. Macros added before are switched over by themselves.

## 0.2.5

- Eat & Drink's button now shows what the next press does: your food until you are eating, then your drink, then the food again once you get up. It no longer uses a /castsequence (whose icon did not change) or a 30-second reset, and a second press during the food's short cast can no longer cancel it.

## 0.2.4

- Fixed: 0.2.3 still did not take back its own macros when the game handed their text back with a line break after it. That is now ignored.
- `/gpm debug` lists, for each macro that follows your bags, what the game reports and what GamepadMacros wants it to be.

## 0.2.3

- Fixed: the macros that follow your bags (Eat & Drink, Bandage, Potion, Quest Item) could stop updating for good. GamepadMacros only updates macros it made, and the game only saves that record when it closes normally, so after a crash it forgot them. It now also recognizes its own macros by their text, so they update again, while a macro you wrote yourself is still never touched.
- Hovering over a macro in the window now shows the macro as it really is in your macro list.

## 0.2.2

- Eat & Drink now takes two presses: the first eats your best food, the second drinks your best drink while you keep eating. In Forever, eating starts with a short cast, and drinking in the same press canceled it, so you only drank. After 30 seconds it starts with the food again.

## 0.2.1

- Fixed: Eat & Drink could miss your food and only drink. Food is now recognized by the game's Food & Drink item category, not only by a use called "Food", and food the game has not finished loading when you log in is picked up as soon as it arrives.

## 0.2.0

- New macros for things in your bags, each one button: **Bandage** (your best bandage), **Eat & Drink** (your best food and drink in one press), **Potion** (your best healing potion) and **Hearth** (your Hearthstone). Like Quest Item, they follow your bags as they change, outside combat, and pick the best item your character is high enough to use.

## 0.1.0

- First version. The gamepad macros from MacroKit 0.6 (Heal Me, Quest Item, Save Gear, Wear Gear, Leave Group, Hello, Thanks, Follow Me, Need Help), now an addon of their own with a **Gamepad macros** window (`/gpm`). The minimap button shows once you use a controller. Macros MacroKit 0.6 added are taken over.
