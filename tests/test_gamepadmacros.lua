-- GamepadMacros: added only on request; account-wide macros except the
-- class heal; the Quest Item macro follows the bags; the minimap button
-- only once a controller is used.

-- What this test adds to the fake game: bags, gear sets, leaving a party,
-- editing a macro, and controllers.
BAGS = {}            -- [bag][slot] = { itemID =, questID =, isActive =, isQuestItem = }
C_Container = {
    GetContainerNumSlots = function(bag) return bag <= 4 and 16 or 0 end,
    GetContainerItemInfo = function(bag, slot) local i = BAGS[bag] and BAGS[bag][slot]; return i and { itemID = i.itemID } end,
    GetContainerItemQuestInfo = function(bag, slot)
        local i = BAGS[bag] and BAGS[bag][slot]
        return { isQuestItem = i and i.isQuestItem or false, questID = i and i.questID, isActive = i and i.isActive or false }
    end,
}
ITEM_SPELLS = {}
C_Item = { GetItemSpell = function(id) return ITEM_SPELLS[id] end }
C_EquipmentSet = { CreateEquipmentSet = function() end, SaveEquipmentSet = function() end, GetEquipmentSetID = function() end }
C_PartyInfo = { LeaveParty = function() end }
C_GamePad = {}
EditMacro = function(index, name, icon, body)
    assert(not IN_COMBAT, "EditMacro in combat")
    MACROS[index].body = body
    if icon then MACROS[index].icon = icon end
end
local function Body(name) return MACROS[GetMacroIndexByName(name)].body end

local ns = LoadAddon(ADDON_DIR, "GamepadMacros")
local function check(cond, what) if not cond then error("CHECK FAILED: " .. what, 2) end; io.write("pass  ", what, "\n") end
-- GamepadMacros waits a moment after bag, quest and spell changes: run what's waiting.
local function Settle() for _ = 1, 5 do if #AFTERS == 0 then break end local l = AFTERS; AFTERS = {}; for _, fn in ipairs(l) do fn() end end end
local function Has(name) return GetMacroIndexByName(name) > 0 end

SPEC = nil
Learn("Holy Light", "Blessing of Might", "Redemption")
-- MacroKit 0.6 added Hello for this account before the pack moved here.
CreateMacro("Hello", 1, "/wave", false)
MacroKitDB = { generalMade = { Hello = true, Seal = true } }
Fire("ADDON_LOADED", "GamepadMacros")
Fire("PLAYER_LOGIN")
check(not Has("Heal Me") and not Has("Thanks"), "nothing is added by itself")
check(ns.db.generalMade.Hello and not MacroKitDB.generalMade.Hello and MacroKitDB.generalMade.Seal,
    "the macros MacroKit 0.6 added are taken over, and nothing else of MacroKit's")

-- What is in it.
local names = {}
for _, macro in ipairs(ns.List()) do
    names[#names + 1] = macro.name
    check(#macro.name <= 16, macro.name .. " fits the game's name limit")
    local body = macro.Body and macro.Body() or macro.body
    check(#body <= 255, macro.name .. " fits the game's macro size")
end
check(table.concat(names, ",") == "Heal Me,Heal Nearest,Buff Nearest,Rez Nearest,Quest Item,Bandage,Eat & Drink,Potion,Recover,Mana Potion,Healthstone,Mount,Hearth,Fish,Done Fishing,Save Gear,Wear Gear,Mark Target,Ready Check,Leave Group,Hello,Thanks,Follow Me,Need Help,Screenshot",
    "a paladin's macros: " .. table.concat(names, ","))
CLASS = "WARRIOR"
check(ns.List()[1].name == "Quest Item", "a class with no heal gets them without Heal Me")
CLASS = "PALADIN"

-- The minimap button waits for a controller.
local mb = ns.MinimapButton()
check(not mb:IsShown(), "the minimap button stays hidden until a controller is used")
Fire("GAME_PAD_ACTIVE_CHANGED", false)
check(not mb:IsShown(), "mouse and keyboard keep it hidden")
Fire("GAME_PAD_ACTIVE_CHANGED", true)
check(mb:IsShown(), "using a controller shows it")
Fire("GAME_PAD_ACTIVE_CHANGED", false)
check(mb:IsShown(), "and it stays for the session")
SlashCmdList.GAMEPADMACROS("button"); check(not mb:IsShown(), "/gpm button turns it off")
SlashCmdList.GAMEPADMACROS("button"); check(mb:IsShown(), "and on")

-- Adding them.
Learn("Fishing")
SetRaidTarget = function() end
local _, charBefore = GetNumMacros()
SlashCmdList.GAMEPADMACROS("add")
for _, name in ipairs(names) do check(Has(name), name .. " is added by /gpm add") end
local account, character = GetNumMacros()
check(character == charBefore + 4, "only Heal Me, Heal Nearest, Buff Nearest and Rez Nearest take character macro slots")
check(account == 21, "the other twenty-one are account-wide General macros: " .. account)
check(Body("Heal Me") == "#showtooltip\n/cast [help,nodead][@player] Holy Light",
    "Heal Me heals a friend you have targeted, else yourself, with the paladin's heal by name: " .. Body("Heal Me"))
check(Body("Heal Nearest") == "#showtooltip Holy Light\n/cast [@mouseover,help,nodead][@softfriend,help,nodead] Holy Light\n/stopmacro [@mouseover,help,nodead][@softfriend,help,nodead]\n/focus\n/cleartarget\n/targetfriendplayer\n/cast [help,nodead] Holy Light\n/target focus\n/clearfocus",
    "Heal Nearest heals the friend you point at first, else the nearest friendly player, never you, and puts your target back: " .. Body("Heal Nearest"))
check(Body("Buff Nearest"):find("/cast [help,nodead] Blessing of Might", 1, true) and not Body("Buff Nearest"):find("@player", 1, true),
    "Buff Nearest buffs them with the paladin's blessing, never you")
SlashCmdList.GAMEPADMACROS("add")
check(GetNumMacros() == 21, "asking again adds nothing twice")

-- The quest item macro follows the bags.
check(Body("Quest Item"):find("no quest item", 1, true), "with no quest item it says so when pressed")
BAGS[1] = { [3] = { itemID = 5000, isQuestItem = true } }
ITEM_SPELLS[5000] = "Use: dig"
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Quest Item") == "#showtooltip item:5000\n/use item:5000", "a quest item with a use goes in when it reaches the bags")
BAGS[2] = { [1] = { itemID = 6000, questID = 77, isActive = false } }
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Quest Item"):find("item:6000", 1, true), "an item that starts a quest comes first")
IN_COMBAT = true
BAGS[2] = nil
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Quest Item"):find("item:6000", 1, true), "in combat the macro is left alone")
IN_COMBAT = false
Fire("PLAYER_REGEN_ENABLED"); Settle()
check(Body("Quest Item"):find("item:5000", 1, true), "and brought up to date when combat ends")
ns.db.generalMade["Quest Item"] = nil
MACROS[GetMacroIndexByName("Quest Item")].body = "/use item:5000\n/say quest!"   -- written by the player
BAGS[1] = nil
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Quest Item") == "/use item:5000\n/say quest!", "a Quest Item macro this addon did not make is left alone")
ns.db.generalMade["Quest Item"] = true

-- Bandage, Eat & Drink and Potion follow the bags too, picking the best
-- item this character can use.
ITEM_LEVELS = {}     -- itemID -> { itemLevel, minLevel }
UnitLevel = function() return 20 end
C_Item.GetItemInfo = function(id)
    local l = ITEM_LEVELS[id]
    if l then return "item" .. id, "link", 1, l[1], l[2] end
end
check(Body("Bandage"):find("no bandage", 1, true) and Body("Eat & Drink"):find("no food or drink", 1, true)
    and Body("Potion"):find("no healing potion", 1, true), "with nothing in the bags, each says so when pressed")
check(MACROS[GetMacroIndexByName("Potion")].icon == "INV_Potion_51" and MACROS[GetMacroIndexByName("Bandage")].icon == "INV_Misc_Bandage_15",
    "with nothing to use, a bag macro shows its own icon, not a question mark")
BAGS[0] = {
    [1] = { itemID = 1251 }, [2] = { itemID = 2581 }, [3] = { itemID = 8545 },   -- bandages: linen, heavy linen, heavy mageweave
    [4] = { itemID = 117 }, [5] = { itemID = 159 }, [6] = { itemID = 4536 },     -- tough jerky, refreshing spring water, apple
    [7] = { itemID = 118 }, [8] = { itemID = 929 },                               -- minor and healing potion
}
for _, id in ipairs({ 1251, 2581, 8545 }) do ITEM_SPELLS[id] = "First Aid" end
ITEM_SPELLS[117], ITEM_SPELLS[4536], ITEM_SPELLS[159] = "Food", "Food", "Drink"
ITEM_SPELLS[118], ITEM_SPELLS[929] = "Healing Potion", "Healing Potion"
ITEM_LEVELS[1251], ITEM_LEVELS[2581], ITEM_LEVELS[8545] = { 1, 1 }, { 20, 1 }, { 50, 1 }
ITEM_LEVELS[117], ITEM_LEVELS[4536] = { 5, 1 }, { 15, 5 }
ITEM_LEVELS[118], ITEM_LEVELS[929] = { 5, 1 }, { 25, 22 }   -- the healing potion needs level 22
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Bandage") == "#showtooltip item:8545\n/use item:8545", "Bandage uses the best bandage")
check(Body("Eat & Drink") == "#showtooltip item:4536\n/use item:4536", "Eat & Drink starts with the best food")
check(MACROS[GetMacroIndexByName("Eat & Drink")].icon == 134400 and MACROS[GetMacroIndexByName("Bandage")].icon == 134400,
    "the bag macros have the question-mark icon, so the button shows the item they use")
check(MACROS[GetMacroIndexByName("Potion")].icon == 134400, "a potion arriving switches Potion back to showing it")
-- One made before 0.2.6 with a fixed icon gets the question mark once.
MACROS[GetMacroIndexByName("Eat & Drink")].icon = "INV_Misc_Food_15"; ns.db.iconSet["Eat & Drink"] = nil
Fire("BAG_UPDATE_DELAYED"); Settle()
check(MACROS[GetMacroIndexByName("Eat & Drink")].icon == 134400 and ns.db.iconSet["Eat & Drink"], "an older fixed icon is switched to the question mark")
-- Eat, then drink, then back to the food; the button shows each step.
CLOCK = 1000
GetTime = function() return CLOCK end
SPELL_NAMES = { [433] = "Food", [430] = "Drink", [1] = "Fireball", [9999] = "Nutritious Food" }
C_Spell.GetSpellName = function(id) return SPELL_NAMES[id] end
local FOOD_BODY, DRINK_BODY = "#showtooltip item:4536\n/use item:4536", "#showtooltip item:159\n/use item:159"
local function Cast(id) Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", id) end
Cast(1)
check(Body("Eat & Drink") == FOOD_BODY, "another spell changes nothing")
Cast(433)
check(Body("Eat & Drink") == DRINK_BODY, "once the food's cast finishes, the button turns into the drink")
Cast(430)
check(Body("Eat & Drink") == FOOD_BODY, "after drinking, back to the food for next time")
Cast(433); Fire("PLAYER_STARTED_MOVING")
check(Body("Eat & Drink") == FOOD_BODY, "not pressing twice: moving puts it back to the food")
Cast(433)
Fire("UNIT_AURA", "player", { addedAuras = { { auraInstanceID = 77, spellId = 433, name = "Food" } } })
check(Body("Eat & Drink") == DRINK_BODY, "the eating buff arriving keeps the drink")
Fire("UNIT_AURA", "player", { removedAuraInstanceIDs = { 76 } })
check(Body("Eat & Drink") == DRINK_BODY, "another buff going changes nothing")
Fire("UNIT_AURA", "player", { removedAuraInstanceIDs = { 77 } })
check(Body("Eat & Drink") == FOOD_BODY, "standing up (the eating buff goes) puts it back to the food")
AFTERS = {}
Cast(433)
for _, fn in ipairs(AFTERS) do fn() end; AFTERS = {}
check(Body("Eat & Drink") == FOOD_BODY, "if the eating buff is never seen, it goes back to the food after 30 seconds")
Cast(433)
Fire("UNIT_AURA", "player", { addedAuras = { { auraInstanceID = 78, spellId = 433, name = "Food" } } })
for _, fn in ipairs(AFTERS) do fn() end; AFTERS = {}
check(Body("Eat & Drink") == DRINK_BODY, "but not while the eating buff is still up")
IN_COMBAT = true; Fire("PLAYER_REGEN_DISABLED"); IN_COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); Settle()
check(Body("Eat & Drink") == FOOD_BODY, "going into combat puts it back to the food (once combat is over)")
-- 0.12.0: what you need most comes first.
do
    local HP, MP, MPMAX, PTYPE = 100, 100, 100, 0
    UnitHealth = function() return HP end; UnitHealthMax = function() return 100 end
    UnitPower = function() return MP end; UnitPowerMax = function() return MPMAX end
    UnitPowerType = function() return PTYPE end
    local knows = ns.Knows
    local healer = false
    ns.Knows = function(name) if name == "Holy Light" then return healer end return knows(name) end
    local was = CLASS
    CLASS = "MAGE"
    HP, MP = 90, 30; Fire("UNIT_POWER_UPDATE", "player"); Settle()
    check(Body("Eat & Drink") == DRINK_BODY, "a mage low on mana drinks first")
    HP, MP = 30, 90; Fire("UNIT_HEALTH", "player"); Settle()
    check(Body("Eat & Drink") == FOOD_BODY, "and eats first when health is lower")
    HP, MP = 33, 30; Fire("UNIT_HEALTH", "player"); Settle()
    check(Body("Eat & Drink") == FOOD_BODY, "nearly even: the button stays as it is")
    CLASS = "PALADIN"; healer = true
    HP, MP = 20, 80; Fire("UNIT_HEALTH", "player"); Settle()
    check(Body("Eat & Drink") == DRINK_BODY, "a paladin who can heal drinks first even with low health")
    Cast(430)
    check(Body("Eat & Drink") == FOOD_BODY, "then eats on the next press")
    Cast(433)
    check(Body("Eat & Drink") == DRINK_BODY, "and the sitting ends with the food")
    HP, MP = 20, 100; Fire("UNIT_HEALTH", "player"); Settle()
    check(Body("Eat & Drink") == FOOD_BODY, "with full mana it eats")
    HP, MP = 100, 50; Fire("UNIT_POWER_UPDATE", "player"); Settle()
    Cast(430)
    check(Body("Eat & Drink") == DRINK_BODY, "drinking at full health doesn't offer the food")
    -- The game hides mana from addons: a paladin still drinks first.
    local hide = true
    issecretvalue = function(v) return hide and v == MP end
    HP, MP = 90, 41; Fire("UNIT_POWER_UPDATE", "player"); Settle()
    check(ns.UsesMana() and Body("Eat & Drink") == DRINK_BODY, "with mana hidden from addons, a paladin still drinks first (0.12.3)")
    issecretvalue = nil; hide = false
    CLASS = "WARRIOR"; healer = false; MPMAX = 0; PTYPE = 1
    HP = 40; Fire("UNIT_HEALTH", "player"); Settle()
    check(Body("Eat & Drink") == FOOD_BODY, "a warrior eats")
    Cast(433)
    check(Body("Eat & Drink") == FOOD_BODY, "and is never offered a drink")
    CLASS = was; ns.Knows = knows; MPMAX = 100; PTYPE = 0; HP, MP = 100, 100
    UnitHealth, UnitHealthMax, UnitPower, UnitPowerMax, UnitPowerType = nil, nil, nil, nil, nil
    Fire("PLAYER_STARTED_MOVING"); Settle()
end
-- Buff food (Well Fed) is skipped.
C_TooltipInfo = { GetItemByID = function(id)
    return { lines = { { leftText = "item" }, { leftText = id == 4536 and "Use: Restores 243 health. If you spend at least 10 seconds eating you will become well fed." or "Use: Restores 61 health." } } }
end }
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Eat & Drink") == "#showtooltip item:117\n/use item:117", "buff food is skipped for the best plain food")
C_TooltipInfo = nil
SlashCmdList.GAMEPADMACROS("debug")
SlashCmdList.GAMEPADMACROS("debug")
check(Body("Potion") == "#showtooltip item:118\n/use item:118", "Potion skips one the character is too low to drink")
BAGS[0][4], BAGS[0][6] = nil, nil
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Eat & Drink") == "#showtooltip item:159\n/use item:159", "with only a drink left, it uses the drink")
do
    -- A count changing (an arrow fired, a drink taken) does not re-read the
    -- bags; a new kind of item does.
    local realSpell, asked = C_Item.GetItemSpell, 0
    C_Item.GetItemSpell = function(id) asked = asked + 1; return realSpell(id) end
    Fire("BAG_UPDATE_DELAYED"); Settle()
    Body("Eat & Drink")
    check(asked == 0, "a bag change that only changes counts doesn't re-read every item: " .. asked)
    BAGS[0][9] = { itemID = 117 }
    Fire("BAG_UPDATE_DELAYED"); Settle()
    check(asked > 0 and Body("Eat & Drink") == "#showtooltip item:117\n/use item:117", "a new kind of item is read, and used")
    BAGS[0][9] = nil
    Fire("BAG_UPDATE_DELAYED"); Settle()
    check(Body("Eat & Drink") == "#showtooltip item:159\n/use item:159", "and its going is noticed too")
    C_Item.GetItemSpell = realSpell
end
check(Body("Hearth") == "#showtooltip item:6948\n/use item:6948", "Hearth uses the Hearthstone")

-- Food whose details the game has not loaded yet reports no spell; it is
-- asked for, and picked up once it arrives. And food is recognised by its
-- Food & Drink category, whatever the client calls eating.
CATEGORY = { [2287] = { 0, 5 }, [159] = { 0, 5 }, [118] = { 0, 1 } }
C_Item.GetItemInfoInstant = function(id) local c = CATEGORY[id]; if c then return id, "Consumable", "Food & Drink", "", 0, c[1], c[2] end end
local requested = {}
C_Item.RequestLoadItemDataByID = function(id) requested[id] = true end
BAGS[0][4] = { itemID = 2287 }       -- haunch of meat, details not loaded yet
ITEM_LEVELS[2287] = { 15, 5 }
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Eat & Drink") == "#showtooltip item:159\n/use item:159" and requested[2287], "food the game has not loaded yet is asked for")
requested = {}
Fire("BAG_UPDATE_DELAYED"); Settle()
check(requested[2287] == nil, "and only asked for once, not on every bag change")
Fire("GET_ITEM_INFO_RECEIVED", 999999, true)
check(#AFTERS == 0, "an item another addon asked for starts nothing")
ITEM_SPELLS[2287] = "Eating"
Fire("GET_ITEM_INFO_RECEIVED", 2287, true)
Fire("GET_ITEM_INFO_RECEIVED", 2287, true)
check(#AFTERS == 1, "items arriving together bring the macros up to date once")
for _, fn in ipairs(AFTERS) do fn() end; AFTERS = {}
check(Body("Eat & Drink") == "#showtooltip item:2287\n/use item:2287",
    "when it arrives, Eat & Drink eats it too; food is known by its category, not only a spell called Food")
check(Body("Potion") == "#showtooltip item:118\n/use item:118", "a potion is not taken for food")

-- The record that a macro was made here can be lost (the game closed
-- without saving). A macro in exactly this addon's shape is taken back and
-- kept up to date; one a player wrote is still left alone.
ns.db.generalMade["Eat & Drink"] = nil
MACROS[GetMacroIndexByName("Eat & Drink")].body = "#showtooltip\n/castsequence reset=30 item:2287, item:159"   -- from 0.2.2
Fire("BAG_UPDATE_DELAYED"); Settle()
check(ns.db.generalMade["Eat & Drink"] and Body("Eat & Drink") == "#showtooltip item:2287\n/use item:2287",
    "a macro in GamepadMacros' own shape is recognized again after its record was lost, and updated")
ns.db.generalMade["Eat & Drink"] = nil
MACROS[GetMacroIndexByName("Eat & Drink")].body = "#showtooltip item:159\r\n/use item:159\n"   -- as the game may hand it back
Fire("BAG_UPDATE_DELAYED"); Settle()
check(not ns.db.generalMade["Eat & Drink"] and Body("Eat & Drink"):find("item:159", 1, true),
    "a plain use-this-item macro (it could be the player's own) is not taken over by itself")
local eatDrink
for _, m in ipairs(ns.List()) do if m.name == "Eat & Drink" then eatDrink = m end end
check(ns.CanAdopt(eatDrink), "but it is offered back, even with a line break or carriage return the game adds after the text")
ns.Adopt("Eat & Drink")
check(ns.db.generalMade["Eat & Drink"] and Body("Eat & Drink") == "#showtooltip item:2287\n/use item:2287",
    "Keep updated takes it back and brings it up to date")
check(not ns.CanAdopt(eatDrink), "and then isn't offered again")
SlashCmdList.GAMEPADMACROS("debug")
ns.db.generalMade["Eat & Drink"] = nil
MACROS[GetMacroIndexByName("Eat & Drink")].body = "/use Haunch of Meat\n/say yum"
Fire("BAG_UPDATE_DELAYED"); Settle()
check(not ns.db.generalMade["Eat & Drink"] and Body("Eat & Drink") == "/use Haunch of Meat\n/say yum", "a player's own Eat & Drink is still left alone")
ns.db.generalMade["Eat & Drink"] = true
-- Running out of drink: the macro switches to the food alone, and back.
BAGS[0][5] = nil
Fire("BAG_UPDATE_DELAYED"); Settle()
check(Body("Eat & Drink") == "#showtooltip item:2287\n/use item:2287", "out of drinks, it just eats")
BAGS[0][5] = { itemID = 159 }
Fire("BAG_UPDATE_DELAYED"); Settle()
ITEM_SPELLS[2287] = "Nutritious Food"
Cast(9999)
check(Body("Eat & Drink") == "#showtooltip item:159\n/use item:159", "Forever's Nutritious Food counts as eating too")
Fire("PLAYER_STARTED_MOVING")
BAGS[0] = nil

-- At login every macro this addon made is brought up to date with this
-- version, but only while it still has the text the addon last gave it.
local function Fixed(name) return ns.db.written[name] end
check(Fixed("Leave Group") == Body("Leave Group"), "the text of each macro added is recorded")
MACROS[GetMacroIndexByName("Leave Group")].body = "/leaveparty"           -- an older version's text
ns.db.written["Leave Group"] = "/leaveparty"
MACROS[GetMacroIndexByName("Thanks")].body = "/thank\n/say thanks a lot!" -- the player's own edit
printed_before = #PRINTED
Fire("PLAYER_LOGIN")
check(Body("Leave Group") ~= "/leaveparty" and Fixed("Leave Group") == Body("Leave Group"), "at login, a macro still as an older version wrote it is updated")
check(Body("Thanks") == "/thank\n/say thanks a lot!", "one the player has edited is left alone")
check(PRINTED[#PRINTED]:find("Brought 1 of your macros up to date: Leave Group", 1, true), "and it says which were updated: " .. tostring(PRINTED[#PRINTED]))
-- Logging in during combat: it waits until the fight is over.
MACROS[GetMacroIndexByName("Leave Group")].body = "/leaveparty"; ns.db.written["Leave Group"] = "/leaveparty"
IN_COMBAT = true; Fire("PLAYER_LOGIN")
check(Body("Leave Group") == "/leaveparty", "logging in during combat, nothing is changed then")
IN_COMBAT = false; Fire("PLAYER_REGEN_ENABLED"); Settle()
check(Body("Leave Group") ~= "/leaveparty", "and the update happens when combat ends")

-- A client without gear sets.
DeleteMacro(GetMacroIndexByName("Save Gear")); ns.db.generalMade["Save Gear"] = nil
C_EquipmentSet = nil
local saveGear
for _, macro in ipairs(ns.List()) do if macro.name == "Save Gear" then saveGear = macro end end
local status, missing = ns.Status(saveGear)
check(status == "needs" and missing == "gear sets in this game", "without gear sets, Save Gear waits and says why")
SlashCmdList.GAMEPADMACROS("add")
check(not Has("Save Gear"), "and is not added")

-- "How to use": first, once, for a new player (HowTo.lua).
do
    check(ns.db.howToDue == true, "how to use: due for a new install")
    SlashCmdList.GAMEPADMACROS("")
    local page = ns.howToPage
    check(page and page:IsShown() and not ns.WindowShown() and not ns.db.howToDue, "how to use: first, before the window")
    local steps = ns.HOWTO.steps()
    check(#steps == 5 and page.steps[1].head:GetText() == steps[1].head, "how to use: five steps")
    for _, step in ipairs(steps) do check(not (step.head .. step.text):find("{", 1, true), "how to use: no unfilled button name: " .. step.head) end
    local function Close() page.__scripts.OnHide(page) end      -- the game says so when a window closes
    page.done.__scripts.OnClick(page.done)
    Close()
    check(not page:IsShown() and ns.WindowShown(), "how to use: Got it opens the window")
    GamepadMacrosWindow.how.__scripts.OnClick(GamepadMacrosWindow.how)
    check(page:IsShown() and not ns.WindowShown(), "how to use: its button brings it back")
    page:Hide()
    Close()
    check(ns.WindowShown(), "how to use: closed with B, the window comes back")
    ns.ToggleWindow()
end

-- The window.
SlashCmdList.GAMEPADMACROS("")
check(GamepadMacrosWindow:IsShown(), "/gpm opens the window")
local found = {}
for _, r in ipairs(regions) do if r.__text then found[#found + 1] = r.__text end end
check(table.concat(found, "|"):find("Gamepad macros", 1, true), "titled Gamepad macros")
local shown = {}
for _, f in ipairs(Frames()) do
    if rawget(f, "macro") and rawget(f, "status") and f.__shown then shown[#shown + 1] = f.macro.name end
end
check(#shown == 25, "it lists every macro: " .. table.concat(shown, ","))
local parts = ns.WindowParts()
local heads = {}
for _, head in ipairs(parts.list.heads) do if head.__shown then heads[#heads + 1] = head.text.__text end end
check(table.concat(heads, ", ") == "Healing and help, From your bags, Travel and fishing, Gear and group, Say and show",
    "under five headings: " .. table.concat(heads, ", "))
local saveRow
for _, f in ipairs(Frames()) do if rawget(f, "macro") and f.macro.name == "Save Gear" and f.__shown then saveRow = f end end
check(saveRow.status.__text:find("Needs gear sets", 1, true) and not saveRow.add.__shown, "a waiting macro says what it needs")
saveRow.__scripts.OnClick(saveRow)
check(parts.details.name.__text == "Save Gear" and parts.details.status.__text:find("Needs gear sets", 1, true)
    and not parts.details.first.__shown, "choosing it shows its details, with no button to press")
local mountRow
for _, f in ipairs(Frames()) do if rawget(f, "macro") and f.macro.name == "Mount" and f.__shown then mountRow = f end end
mountRow.__scripts.OnEnter(mountRow)
check(parts.details.name.__text == "Mount" and parts.details.codeText.__text:find("/dismount [mounted]", 1, true),
    "hovering a row shows its macro text")
mountRow.__scripts.OnLeave(mountRow)
check(parts.details.name.__text == "Save Gear", "and leaving it goes back to the chosen one")
-- 0.14.0: Options has the grey-out switch, once /gpm dim only.
parts.options:Show()
ns.RefreshWindow()
local dimTick = parts.ticks.dim
check(dimTick.tick.__shown == true, "Options' gray-out tick starts on")
dimTick.__scripts.OnClick(dimTick)
check(ns.db.dimIdle == false and dimTick.tick.__shown == false, "unticking it turns the gray-out off at once")
dimTick.__scripts.OnClick(dimTick)
check(ns.db.dimIdle == true and dimTick.tick.__shown == true, "and on again")
parts.options:Hide()
-- The window fits the screen: on a short screen the list gets shorter (and scrolls) before anything is scaled.
do
    local width1, height1, scale1 = ns.LayoutWindow()
    check(width1 == 780 and scale1 == 1 and height1 > 400, "on a usual screen it is 780 wide, full size: " .. width1 .. " x " .. height1)
    UIParent.GetWidth = function() return 1000 end
    UIParent.GetHeight = function() return 500 end
    local _, height2, scale2 = ns.LayoutWindow()
    check(height2 < height1 and scale2 == 1 and height2 <= 500, "on a short screen the list is shorter, not the text smaller: " .. height2)
    UIParent.GetWidth = function() return 600 end
    local _, _, scale3 = ns.LayoutWindow()
    check(scale3 < 1 and 780 * scale3 <= 600, "too narrow, it is scaled down to fit: " .. scale3)
    UIParent.GetWidth, UIParent.GetHeight = nil, nil
    ns.LayoutWindow()
end
mb.__scripts.OnClick(mb)
check(not GamepadMacrosWindow:IsShown(), "the minimap button toggles the window")
GamepadMacros_OnAddonCompartmentClick()
check(GamepadMacrosWindow:IsShown(), "and so does the minimap's addon list")

-- Remove takes away only what this addon added.
CreateMacro("Mine", 1, "/say mine", true)
SlashCmdList.GAMEPADMACROS("remove")
check(not Has("Hello") and not Has("Heal Me") and not Has("Thanks") and Has("Mine"), "/gpm remove deletes its macros and only those")
check(next(ns.db.generalMade) == nil and next(ns.char.made) == nil, "and forgets them")
SlashCmdList.GAMEPADMACROS("help")

-- The controller's B button closes the addon's windows while they are shown.
do
    local bound = {}
    SetOverrideBinding = function(owner, _, key, command) bound[owner] = { key = key, command = command } end
    ClearOverrideBindings = function(owner) bound[owner] = nil end
    local w = CreateFrame("Frame", "PadCloseTestWindow", UIParent)
    w.HookScript = function(self, event, fn)
        local previous = self.__scripts[event]
        self.__scripts[event] = previous and function(...) previous(...); fn(...) end or fn
    end
    w:Hide()
    ns.CloseWithPadB(w, "PadCloseTestWindow")
    w:Show(); w.__scripts.OnShow(w)
    check(bound[w] and bound[w].key == "PAD2" and bound[w].command == "CLICK PadCloseTestWindowPadClose:LeftButton",
        "while a window is shown, the controller's B button is set to close it")
    w.padClose.__scripts.OnClick(w.padClose)
    check(not w:IsShown(), "pressing B closes it")
    w.__scripts.OnHide(w)
    check(bound[w] == nil, "and B gets its usual job back once it is closed")
end

-- When a fight starts, B is handed back at once, even with the window open.
do
    local bound = {}
    SetOverrideBinding = function(owner, _, key) bound[owner] = key end
    ClearOverrideBindings = function(owner) bound[owner] = nil end
    local w = CreateFrame("Frame", "PadFightTestWindow", UIParent)
    w.HookScript = function(self, event, fn)
        local previous = self.__scripts[event]
        self.__scripts[event] = previous and function(...) previous(...); fn(...) end or fn
    end
    w.GetName = function() return "PadFightTestWindow" end
    w:Hide()
    ns.CloseWithPadB(w, "PadFightTestWindow")
    w:Show(); w.__scripts.OnShow(w)
    check(bound[w] == "PAD2", "with the window open, B closes it")
    Fire("PLAYER_REGEN_DISABLED")
    check(bound[w] == nil, "when a fight starts, B is handed back at once")
    Fire("PLAYER_REGEN_ENABLED"); Settle()
    for _ = 1, 12 do ns.DPad.WaitTick(nil, 0.1) end   -- thumbs still for a second
    check(bound[w] == "PAD2", "and borrowed again once the fight is over")
    w:Hide(); w.__scripts.OnHide(w)
end

-- 0.5.0: To bar, Remove pressed twice, key binding, debug.
do
    local function FakeButton(slot, visible)
        return { action = slot, IsObjectType = function(_, kind) return kind == "Button" end,
            IsVisible = function() return visible end }
    end
    local BUTTONS = { FakeButton(1, true), FakeButton(2, true) }
    EnumerateFrames = function(after)
        if after == nil then return BUTTONS[1] end
        for i, b in ipairs(BUTTONS) do if b == after then return BUTTONS[i + 1] end end
    end
    ACTIONS = { [1] = { kind = "spell", id = 5 } }
    HasAction = function(slot) return ACTIONS[slot] ~= nil end
    ClearCursor = function() PICKED = nil end
    PlaceAction = function(slot)
        if PICKED then ACTIONS[slot] = { kind = "macro", id = GetMacroIndexByName(PICKED), text = PICKED } end
    end
    IN_COMBAT = false
    if not GamepadMacrosWindow:IsShown() then ns.ToggleWindow() end
    ns.AddAll()
    local row
    for _, f in ipairs(Frames()) do
        if rawget(f, "macro") and f.macro.name == "Hello" and f.__shown then row = f end
    end
    check(row and row.add.__shown and row.add.label.__text == "To bar", "a macro in the list but not on a bar has To bar")
    row.add.__scripts.OnClick(row.add)
    check(ACTIONS[2] and ACTIONS[2].text == "Hello", "To bar puts it on the first empty button on screen")
    check(row.status.__text:find("On your bars", 1, true) and not row.add.__shown, "and the row then says it's on your bars")

    local remove
    for _, f in ipairs(Frames()) do
        if rawget(f, "label") and f.label.__text and f.label.__text:find("^Remove GamepadMacros") then remove = f end
    end
    remove.__scripts.OnClick(remove)
    check(Has("Hello") and remove.label.__text == "Press again to remove them", "Remove in the window asks for a second press")
    remove.__scripts.OnClick(remove)
    check(not Has("Hello"), "and removes on the second")

    check(BINDING_NAME_GAMEPADMACROS_WINDOW and type(GamepadMacros_ToggleWindow) == "function", "a key binding opens the window")
    local before = #PRINTED
    SlashCmdList.GAMEPADMACROS("debug")
    check(PRINTED[before + 1]:find("version", 1, true), "/gpm debug starts with the version")
end

-- 0.6.0: Heal Nearest tries who you point at first; Rez Nearest.
do
    for _, entry in ipairs(ns.List()) do
        if entry.body then check(#entry.body <= 255, entry.name .. " fits the game's 255-letter macro limit (" .. #entry.body .. ")") end
    end
    local long = ns.NearestBody({ spell = "Power Word: Fortitude", casts = { "Power Word: Fortitude" } })
    check(#long <= 255 and long:find("@mouseover", 1, true), "a long spell name still fits, keeping the mouseover: " .. #long)
    local rez
    for _, entry in ipairs(ns.List()) do if entry.name == "Rez Nearest" then rez = entry end end
    check(rez and rez.body == "#showtooltip Redemption\n/cast [@mouseover,help,dead][help,dead] Redemption\n/stopmacro [@mouseover,help,dead][help,dead]\n/focus\n/cleartarget\n/targetfriendplayer\n/cast [help,dead] Redemption\n/target focus\n/clearfocus",
        "a paladin's Rez Nearest: a dead friend under the mouse, targeted, else the nearest if dead")
    check(rez.spells[1] == "Redemption", "and it waits until Redemption is learned")
end

-- 0.6.1: the last input used is remembered for the minimap button.
do
    Fire("GAME_PAD_ACTIVE_CHANGED", true)
    check(ns.db.lastPad == true, "a controller used is remembered on this computer")
    Fire("GAME_PAD_ACTIVE_CHANGED", false)
    check(ns.db.lastPad == false, "and so is the mouse")
end

-- 0.6.2: a client in another language (German here). The English spell
-- names mean nothing to it; the spells are found by their IDs, and the
-- macros are written with the German names.
do
    local saved = { name = C_Spell.GetSpellName, ids = SPELL_IDS, known = KNOWN, isPlayerSpell = IsPlayerSpell,
        category = CATEGORY, getInstant = C_Item.GetItemInfoInstant }
    local DE = {
        [635] = "Heiliges Licht", [2050] = "Geringes Heilen", [2054] = "Heilen", [5185] = "Heilende Berührung",
        [331] = "Welle der Heilung", [1243] = "Machtwort: Seelenstärke", [1459] = "Arkane Intelligenz",
        [1126] = "Mal der Wildnis", [19740] = "Segen der Macht", [20217] = "Segen der Könige",
        [2006] = "Auferstehung", [7328] = "Erlösung", [2008] = "Geist der Ahnen", [20484] = "Wiedergeburt",
        [433] = "Essen", [430] = "Trinken", [439] = "Heiltrank", [19705] = "Wohlgenährt",
    }
    C_Spell.GetSpellName = function(id) return DE[id] end
    -- The client knows its spells by their German names only.
    local function LearnDE(...)
        for _, id in ipairs({ ... }) do SPELL_IDS[DE[id]] = id; KNOWN[id] = true end
    end
    SPELL_IDS, KNOWN = {}, {}
    CLASS = "PALADIN"
    LearnDE(635, 19740, 7328)
    local function Entry(name)
        for _, macro in ipairs(ns.List()) do if macro.name == name then return macro end end
    end
    for _, name in ipairs({ "Heal Me", "Heal Nearest", "Buff Nearest", "Rez Nearest" }) do
        check(not Has(name) and ns.Status(Entry(name)) == "ready", name .. " is offered on a German client once the spell is known")
    end
    check(Entry("Heal Me").body == "#showtooltip\n/cast [help,nodead][@player] Heiliges Licht",
        "Heal Me casts the German name: " .. Entry("Heal Me").body)
    check(Entry("Heal Nearest").body == "#showtooltip Heiliges Licht\n/cast [@mouseover,help,nodead] Heiliges Licht\n/stopmacro [@mouseover,help,nodead]\n/focus\n/cleartarget\n/targetfriendplayer\n/cast [help,nodead] Heiliges Licht\n/target focus\n/clearfocus",
        "so does Heal Nearest (the longer name keeps the mouseover only, to fit)")
    check(Entry("Buff Nearest").body:find("/cast [help,nodead] Segen der Macht", 1, true), "Buff Nearest casts the German blessing the paladin knows")
    check(Entry("Rez Nearest").body:find("/cast [help,dead] Erlösung", 1, true), "Rez Nearest casts Erlösung")
    check(Entry("Heal Me").desc:find("^Heiliges Licht on a friend"), "the description names the spell as the client does")
    SlashCmdList.GAMEPADMACROS("add")
    check(Has("Heal Me") and Body("Heal Me") == "#showtooltip\n/cast [help,nodead][@player] Heiliges Licht", "and it is added with the German name")
    SlashCmdList.GAMEPADMACROS("remove")
    -- Known only by the German name (no IsPlayerSpell to ask by ID).
    IsPlayerSpell = nil
    check(ns.Knows("Holy Light") and ns.Knows("Blessing of Might") and not ns.Knows("Blessing of Kings"),
        "a spell known by its German name counts as known; one the client has no name for does not")
    IsPlayerSpell = saved.isPlayerSpell
    -- Known only by ID (the client gives no name for it yet).
    SPELL_IDS = {}
    check(ns.Knows("Holy Light") and not ns.Knows("Heal"), "a spell learned by its ID counts as known")
    -- A priest who knows Lesser Heal only, then Heal too; and one who knows neither.
    CLASS = "PRIEST"
    SPELL_IDS, KNOWN = {}, {}
    local status, missing = ns.Status(Entry("Heal Me"))
    check(status == "needs" and missing == "Geringes Heilen", "a spell not learned yet is named as the client names it: " .. tostring(missing))
    LearnDE(2050, 1243, 2006)
    check(Entry("Heal Me").body == "#showtooltip\n/cast [help,nodead][@player] Geringes Heilen", "a priest heals with Geringes Heilen")
    LearnDE(2054)
    check(Entry("Heal Me").body == "#showtooltip\n/cast [help,nodead][@player] Heilen", "and with Heilen once learned")
    for _, macro in ipairs(ns.List()) do
        local body = macro.Body and macro.Body() or macro.body
        check(#body <= 255, macro.name .. " fits the game's macro size with German names (" .. #body .. ")")
    end
    check(Entry("Buff Nearest").body:find("Machtwort: Seelenstärke", 1, true), "Buff Nearest casts Machtwort: Seelenstärke")
    local long = ns.RezBody({ spell = "Geist der Ahnen der Alten", casts = { "Geist der Ahnen der Alten" } })
    check(#long <= 255 and not long:find("@mouseover", 1, true) and long:find("[help,dead] Geist der Ahnen der Alten", 1, true),
        "a long rez name drops the mouseover to stay within the limit: " .. #long)
    -- Names longer still in bytes (letters outside English take two each).
    local veryLong = string.rep("\208\175", 22)
    local heal = ns.NearestBody({ spell = veryLong, casts = { veryLong } })
    local rez = ns.RezBody({ spell = veryLong, casts = { veryLong } })
    check(#heal <= 255 and heal:find("^#showtooltip\n") and heal:find("[help,nodead] " .. veryLong, 1, true),
        "a very long name still fits Heal Nearest, with a plain #showtooltip: " .. #heal)
    check(#rez <= 255 and rez:find("^#showtooltip\n") and rez:find("[help,dead] " .. veryLong, 1, true),
        "and Rez Nearest: " .. #rez)
    CLASS = "PALADIN"

    -- Bag items with German spell names.
    BAGS[0] = {
        [1] = { itemID = 3001 },   -- a bandage casting "Erste Hilfe"
        [2] = { itemID = 3002 },   -- a healing potion casting "Heiltrank"
        [3] = { itemID = 3003 },   -- plain food casting "Essen"
        [4] = { itemID = 3004 },   -- buff food casting "Essen" (makes you Wohlgenährt)
        [5] = { itemID = 3005 },   -- a drink casting "Trinken", in Food & Drink
    }
    ITEM_SPELLS[3001], ITEM_SPELLS[3002], ITEM_SPELLS[3003], ITEM_SPELLS[3004], ITEM_SPELLS[3005] =
        "Erste Hilfe", "Heiltrank", "Essen", "Essen", "Trinken"
    ITEM_LEVELS[3001], ITEM_LEVELS[3002], ITEM_LEVELS[3003], ITEM_LEVELS[3004], ITEM_LEVELS[3005] =
        { 10, 1 }, { 10, 1 }, { 5, 1 }, { 15, 1 }, { 5, 1 }
    CATEGORY = { [3001] = { 0, 7 }, [3005] = { 0, 5 } }
    C_Item.GetItemInfoInstant = function(id) local c = CATEGORY[id]; if c then return id, "Verbrauchbar", "", "", 0, c[1], c[2] end end
    C_TooltipInfo = { GetItemByID = function(id)
        return { lines = { { leftText = "item" }, { leftText = id == 3004 and "Benutzen: Wenn Ihr mindestens 10 Sek. esst, werdet Ihr Wohlgenährt." or "Benutzen: Stellt Gesundheit wieder her." } } }
    end }
    ns.eatStep = "food"
    Fire("BAG_UPDATE_DELAYED"); Settle()
    check(ns.BandageBody() == "#showtooltip item:3001\n/use item:3001", "a bandage is found by its Bandage category")
    check(ns.PotionBody() == "#showtooltip item:3002\n/use item:3002", "a healing potion is found by the German name of its spell")
    local food, drink = ns.FoodAndDrink()
    check(food == 3003, "food is found by the German name of eating, and Wohlgenährt buff food is skipped: " .. tostring(food))
    check(drink == 3005, "a drink is found by the German name of drinking, and not taken for food")
    C_TooltipInfo = nil

    -- Back to the English client: English names, exactly as before.
    C_Spell.GetSpellName, SPELL_IDS, KNOWN, IsPlayerSpell = saved.name, saved.ids, saved.known, saved.isPlayerSpell
    CATEGORY, C_Item.GetItemInfoInstant = saved.category, saved.getInstant
    BAGS[0] = nil
    Fire("BAG_UPDATE_DELAYED"); Settle()
    SlashCmdList.GAMEPADMACROS("remove")
    check(Entry("Heal Me").body == "#showtooltip\n/cast [help,nodead][@player] Holy Light" and Entry("Heal Me").desc:find("^Holy Light"),
        "on an English client the macros still say Holy Light")
    check(ns.Status(Entry("Heal Me")) == "ready" and ns.Status(Entry("Buff Nearest")) == "ready", "and are offered as before")
end

-- On an English client, a spell is known by its English name only.
do
    local realLocale = GetLocale
    GetLocale = function() return "enUS" end
    local realIsPlayerSpell = IsPlayerSpell
    IsPlayerSpell = function() return true end
    check(not ns.Knows("Some Spell Nobody Knows") and not ns.Knows("Rebirth") == not ns.KnowsByName("Rebirth"),
        "on an English client, a spell ID never makes an unknown spell count as known")
    GetLocale, IsPlayerSpell = realLocale, realIsPlayerSpell
end

-- 0.9.1: Screenshot in 3s is retired; an untouched one is removed at login.
do
    CreateMacro("Screenshot in 3s", "INV_Misc_PocketWatch_01", "/run C_Timer.After(3, Screenshot)", nil)
    ns.db.generalMade["Screenshot in 3s"] = true
    local removed = ns.RemoveRetired()
    check(#removed == 1 and GetMacroIndexByName("Screenshot in 3s") == 0 and not ns.db.generalMade["Screenshot in 3s"],
        "a retired macro left as GamepadMacros wrote it is removed")
    CreateMacro("Screenshot in 3s", "INV_Misc_PocketWatch_01", "/run C_Timer.After(5, Screenshot)", nil)
    ns.db.generalMade["Screenshot in 3s"] = true
    removed = ns.RemoveRetired()
    check(#removed == 0 and GetMacroIndexByName("Screenshot in 3s") > 0 and not ns.db.generalMade["Screenshot in 3s"],
        "but one you changed is yours to keep")
end

-- 0.11.0: Mount, Mana Potion, Healthstone, Fish.
do
    local savedBags, savedInstant, savedInfo = BAGS, C_Item.GetItemInfoInstant, C_Item.GetItemInfo
    BAGS = { [0] = { [1] = { itemID = 9001 }, [2] = { itemID = 9002 }, [3] = { itemID = 9003 }, [4] = { itemID = 9004 } } }
    ITEM_SPELLS[9001], ITEM_SPELLS[9002], ITEM_SPELLS[9003] = "Restore Mana", "Use: heal", "Use: ride"
    local NAMES = { [9001] = "Lesser Mana Potion", [9002] = "Minor Healthstone", [9003] = "Brown Horse Bridle" }
    C_Item.GetItemInfo = function(id) return NAMES[id], nil, nil, 1, 1 end
    C_Item.GetItemInfoInstant = function(id)
        if id == 9003 then return id, nil, nil, nil, nil, 15, 5 end
        if id == 9004 then return id, nil, nil, nil, nil, 2, 20 end
        return id, nil, nil, nil, nil, 0, 0
    end
    ns.BagsChanged(true)
    check(ns.ManaBody() == "#showtooltip item:9001\n/use item:9001", "Mana Potion uses the mana potion in the bags")
    check(ns.HealthstoneBody() == "#showtooltip item:9002\n/use item:9002", "Healthstone finds any Healthstone by name")
    check(ns.MountBody() == "#showtooltip item:9003\n/dismount [mounted]\n/stopmacro [mounted]\n/use item:9003",
        "with no mount collection, Mount uses a mount item from the bags, and gets off on the next press: " .. ns.MountBody())
    C_MountJournal = {
        GetMountIDs = function() return { 1, 2 } end,
        GetMountInfoByID = function(id)
            if id == 1 then return "Brown Horse", 1, 1, false, true, 0, false, false, 0, false, true end
            return "Swift Gray Wolf", 2, 2, false, true, 0, true, false, 0, false, true
        end,
    }
    check(ns.MountBody():find("/cast Swift Gray Wolf", 1, true), "with a collection, Mount calls a favorite first")
    C_MountJournal = nil
    GetInventoryItemID = function() return nil end
    Learn("Fishing")
    check(ns.FishBody() == "#showtooltip Fishing\n/equip item:9004\n/cast Fishing", "Fish puts the pole from the bags on first")
    GetInventoryItemID = function() return 9004 end
    check(ns.FishBody() == "#showtooltip Fishing\n/cast Fishing", "and just fishes with one already held")
    BAGS = {}
    ns.BagsChanged(true)
    check(ns.MountBody():find("no mount yet", 1, true), "with no mount at all, Mount says so")
    BAGS, C_Item.GetItemInfoInstant, C_Item.GetItemInfo = savedBags, savedInstant, savedInfo
    ns.BagsChanged(true)
    -- Remove one from the window's details.
    local hello = { name = "Hello", general = true, body = "/wave" }
    if not Has("Hello") then CreateMacro("Hello", 1, "/wave", false); ns.db.generalMade.Hello = true end
    check(ns.RemoveOne("Hello") and not Has("Hello") and not ns.db.generalMade.Hello, "one macro can be removed on its own")
end

-- 0.15.0: Done Fishing puts back what was held before the pole.
do
    local savedInstant, savedWorn, savedTime = C_Item.GetItemInfoInstant, GetInventoryItemID, GetTime
    local WORN, now = {}, 1000
    GetTime = function() return now end
    GetInventoryItemID = function(_, slot) return WORN[slot] end
    C_Item.GetItemInfoInstant = function(id)
        if id == 6256 then return id, nil, nil, nil, nil, 2, 20 end
        return id, nil, nil, nil, nil, 4, 0
    end
    ns.char.gear, ns.char.fishing = nil, false
    if not Has("Done Fishing") then CreateMacro("Done Fishing", 1, "", false); ns.db.generalMade["Done Fishing"] = true end
    local function Change(worn) WORN = worn; Fire("PLAYER_EQUIPMENT_CHANGED", 16); ns.BringUpToDate() end
    local function Now() return Body("Done Fishing") end

    Change({ [16] = 6256 })
    check(Now():find("no weapons noted yet", 1, true), "a pole already on at first use: it says so")
    Change({ [16] = 100, [17] = 200, [1] = 300 })
    check(Now():find("^/run print%(\"GamepadMacros: no "), "not fishing: nothing to put back, and the button grays")
    Change({ [16] = 6256, [1] = 300 })
    check(Now() == "#showtooltip item:100\n/stopcasting\n/equipslot 16 item:100\n/equipslot 17 item:200",
        "with the pole on: the weapon and shield held before it: " .. Now())
    Change({ [16] = 6256, [1] = 301 })
    check(Now():find("/equipslot 1 item:300", 1, true), "a fishing hat put on since goes back too")
    -- 0.29.0: Fish does Done Fishing's job when it's time to fight.
    Change({ [16] = 6256, [1] = 300 })
    check(ns.FishBody() == "#showtooltip [combat][harm,nodead] item:100; Fishing\n/stopcasting [combat][harm,nodead]\n"
        .. "/equipslot [combat][harm,nodead] 16 item:100\n/equipslot [combat][harm,nodead] 17 item:200\n/cast [nocombat,noharm][nocombat,dead] Fishing",
        "with the pole on, Fish puts the weapons back in a fight or at an enemy, and fishes otherwise: " .. ns.FishBody())
    Change({ [16] = 6256, [1] = 301 })
    IN_COMBAT = true; WORN = { [16] = 100, [1] = 301 }; ns.BringUpToDate(); IN_COMBAT = false
    check(ns.char.gear[17] == 200, "swapping back in a fight forgets nothing")
    Change({ [16] = 100, [1] = 301 })
    check(Now() == "#showtooltip item:200\n/stopcasting\n/equipslot 17 item:200\n/equipslot 1 item:300",
        "weapon back but not the shield: a second press finishes: " .. Now())
    Change({ [16] = 100, [17] = 200, [1] = 300 })
    check(not ns.char.fishing and Now():find("not holding a fishing pole", 1, true), "all back: done")
    -- The off hand leaves a moment before the pole shows.
    Change({ [16] = 100 }); now = now + 0.5; Change({ [16] = 6256 })
    check(Now():find("/equipslot 17 item:200", 1, true), "the shield is still remembered when it leaves just before the pole shows")
    -- Another weapon put on by hand is your choice.
    Change({ [16] = 111 })
    check(not ns.char.fishing and ns.char.gear[16] == 111, "a different weapon put on by hand is the new one")
    -- What you leave off stops being offered after a while.
    Change({ [16] = 111, [17] = 200 }); Change({ [16] = 6256 }); Change({ [16] = 111 })
    check(ns.char.fishing, "the shield left off is offered")
    now = now + 31; ns.BringUpToDate()
    check(not ns.char.fishing and not ns.char.gear[17], "but not for ever")
    -- Bare hands are not remembered as the weapon.
    Change({}); Change({ [16] = 6256 })
    check(Now():find("/equipslot 16 item:111", 1, true), "with empty hands before the pole, the last weapon comes back")
    -- A relog with the pole on.
    Fire("PLAYER_LOGIN")
    check(Now():find("/equipslot 16 item:111", 1, true), "logging in with the pole on still knows the weapon")
    C_Item.GetItemInfoInstant, GetInventoryItemID, GetTime = savedInstant, savedWorn, savedTime
    ns.char.gear, ns.char.fishing = nil, false
    Settle(); ns.BringUpToDate()
end

-- 0.29.0: Recover is Potion in a fight and Eat & Drink out of one.
do
    local potion, eat = ns.PotionBody, ns.EatDrinkBody
    local P, E = "#showtooltip item:858\n/use item:858", "#showtooltip item:4540\n/use item:4540"
    local none = "/run print(\"GamepadMacros: no x in your bags.\")"
    ns.PotionBody, ns.EatDrinkBody = function() return P end, function() return E end
    check(ns.RecoverBody() == "#showtooltip [combat] item:858; item:4540\n/use [combat] item:858; item:4540", "Recover: potion in a fight, food out of one")
    E = none
    check(ns.RecoverBody():find("^#showtooltip item:858\n/use %[combat%] item:858\n/run ") and ns.RecoverBody():find("no food or drink", 1, true), "with no food it still drinks the potion in a fight, and says so outside")
    P, E = none, "#showtooltip item:4540\n/use item:4540"
    check(ns.RecoverBody():find("^#showtooltip item:4540\n/use %[nocombat%] item:4540\n/run ") and ns.RecoverBody():find("no healing potion", 1, true), "with no potion it eats outside a fight, and says so in one")
    E = none
    check(ns.RecoverBody():find("^/run print"), "with neither it says so (and grays)")
    for _, m in ipairs(ns.List()) do if m.name == "Recover" then check(m.general and m.Body == ns.RecoverBody, "Recover is offered and kept up to date") end end
    ns.PotionBody, ns.EatDrinkBody = potion, eat
end

-- 0.18.0: a cast that misses the water puts your weapons back.
do
    Settle(); IN_COMBAT = false
    local saved = { GetInventoryItemID, C_Item.EquipItemByName, C_Item.GetItemInfoInstant, UnitChannelInfo, UnitCastingInfo, GetTime }
    local WORN, equips, now = { [16] = 100, [17] = 200, [1] = 300 }, {}, 5000
    GetTime = function() return now end
    GetInventoryItemID = function(_, slot) return WORN[slot] end
    C_Item.GetItemInfoInstant = function(id) return id, nil, nil, nil, nil, id == 6256 and 2 or 4, id == 6256 and 20 or 0 end
    C_Item.EquipItemByName = function(id, slot) assert(not IN_COMBAT, "equip in a fight"); equips[#equips + 1] = slot; WORN[slot] = id end
    local channel
    UnitChannelInfo = function() return channel end
    UnitCastingInfo = function() end
    ns.char.gear, ns.char.fishing = nil, false
    for _, m in ipairs(ns.List()) do if m.name == "Fish" and not Has("Fish") then ns.AddOne(m, true) end end
    local function Error(words) ns.fishWatch.__scripts.OnEvent(ns.fishWatch, "UI_ERROR_MESSAGE", 50, words) end
    local function Pole() WORN = { [16] = 6256, [1] = 301 } end
    local MISS = "Your cast didn't land in fishable water"
    ns.TrackGear()
    -- The error can come before the pole shows in your hands.
    Error(MISS); check(#equips == 0, "miss: nothing in the same moment")
    Pole(); Settle()
    check(WORN[16] == 100 and WORN[17] == 200 and WORN[1] == 301, "miss: weapon and shield go back; the hat you chose stays")
    check(PRINTED[#PRINTED]:find("your weapons are back on", 1, true), "miss: and it says so")
    -- Another language: by the game's own words.
    ns.char.fishing = false; WORN[1] = 300; ns.TrackGear(); Pole(); equips = {}
    Error("Kein Wasser"); Settle(); check(#equips == 0, "miss: other errors change nothing")
    SPELL_FAILED_NOT_FISHABLE = "Kein Wasser"
    Error("Kein Wasser"); Settle(); check(WORN[16] == 100, "miss: the game's own words count in any language")
    SPELL_FAILED_NOT_FISHABLE = nil
    -- A fight, a cast that worked after all, or the option off: hands off.
    local function Again() ns.char.fishing = false; WORN = { [16] = 100, [17] = 200 }; ns.TrackGear(); Pole(); equips = {} end
    Again(); Error(MISS); IN_COMBAT = true; Settle(); check(#equips == 0, "miss: never in a fight"); IN_COMBAT = false
    Again(); Error(MISS); channel = "Fishing"; Settle(); check(#equips == 0, "miss: not when you're fishing again already"); channel = nil
    Again(); ns.db.missBack = false; Error(MISS); Settle(); check(#equips == 0, "miss: not with the option off"); ns.db.missBack = nil
    -- No pole put on: nothing to do, nothing said.
    WORN = { [16] = 100, [17] = 200 }; ns.TrackGear(); local said = #PRINTED
    Error(MISS); Settle(); check(#equips == 0 and #PRINTED == said, "miss: with your weapons on, nothing happens")
    WORN = {}
    GetInventoryItemID, C_Item.EquipItemByName, C_Item.GetItemInfoInstant, UnitChannelInfo, UnitCastingInfo, GetTime = unpack(saved, 1, 6)
    ns.char.gear, ns.char.fishing = nil, false
end

-- 0.18.0: Set button: press the button you want a macro on.
do
    Settle()
    IN_COMBAT = false
    local saved = { InputUtil, C_GamepadUI, C_GamePad, GetBindingKey, GetActionInfo, GetActionText }
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    ACTIONS = { [201] = { kind = "macro", text = "Potion" }, [210] = { kind = "spell", id = 5 } }
    GetActionInfo = function(slot) local a = ACTIONS[slot]; if a then return a.kind, a.id end end
    GetActionText = function(slot) local a = ACTIONS[slot]; return a and a.text end
    local placed = 0
    PlaceAction = function(slot) placed = placed + 1; if PICKED then ACTIONS[slot] = { kind = "macro", text = PICKED } end end
    ClearCursor = function() PICKED = nil end
    PickupMacro = function(name) PICKED = name end
    C_GamepadUI = { IsValidGamepadActionStorageSlotIndex = function(slot) return slot >= 201 and slot <= 400 end,
        GetFirstGamepadActionStorageSlotIndex = function() return 201 end,
        GetFirstGamepadActionBarStorageSlotIndexForActiveStance = function() return 301 end }
    local savedPickup = PickupAction
    PickupAction = function(slot) ACTIONS[slot] = nil end
    -- Forever's bars: 28 slots a page (the round buttons alone are the game's).
    local function Bar(first)
        local bar = { actionButtons = {} }
        for i = 1, 8 do
            local id = first and first + i - 1 or i <= 4 and 200 + i or 0
            bar.actionButtons[i] = { GetID = function() return id end }
        end
        return bar
    end
    local unit = { actionBars = { topBar = Bar(), leftBar = Bar(205), rightBar = Bar(213), bottomBar = Bar(221), stanceBar = Bar(301) } }
    local thePage, stanceOver = 1, nil
    unit.GetCurrentPage = function() return thePage end
    unit.actionBars.stanceBar.IsBarActivelyOverridingActionBar = function(_, bar) return bar == stanceOver end
    GamepadMainActionBarFrame = { PageUnit = unit }
    local BUTTONS = { "PADLTRIGGER", "PADRTRIGGER" }
    local held = {}
    C_GamePad = { GetDeviceMappedState = function() return { buttons = { held.LT or false, held.RT or false } } end,
        ButtonIndexToBinding = function(i) return BUTTONS[i + 1] end }
    GetBindingKey = function() end

    local S, w = ns.SetButton, GamepadMacrosWindow
    for _, m in ipairs(ns.List()) do if (m.name == "Hello" or m.name == "Potion") and not Has(m.name) then ns.AddOne(m, true) end end
    if not w:IsShown() then ns.ToggleWindow() end
    Settle(); ns.RefreshWindow()
    local function Row(name) for _, f in ipairs(Frames()) do if rawget(f, "macro") and f.macro.name == name and f.__shown then return f end end end
    check(Row("Potion").status.__text:find("On D%-pad left"), "set: the list says which button a macro is on: " .. Row("Potion").status.__text)
    local row = Row("Hello")
    check(row.add.label.__text == "Set button", "set: with a controller the row offers Set button")
    row.add.__scripts.OnClick(row.add)
    check(S.Shown() and w:IsShown(), "set: it opens the page")
    local press = S.page.catcher.__scripts.OnGamePadButtonDown
    local answer = function() return S.page.answer.__text or "" end
    check(press(nil, "PADLTRIGGER") == true and press(nil, "PADLSHOULDER") == true and placed == 0, "set: triggers and shoulders pass through")
    check(press(nil, "PAD2") == true and placed == 0, "set: B alone is let through, to cancel")
    check(press(nil, "PAD3") == false and placed == 0 and answer():find("the game's own", 1, true), "set: X alone is the game's, and it says so")
    held.LT = true
    check(press(nil, "PADDUP") == false and placed == 1 and ACTIONS[206] and ACTIONS[206].text == "Hello", "set: LT and D-pad up puts it there")
    check(PRINTED[#PRINTED]:find("Hello is on LT + D-pad up now.", 1, true), "set: and says so: " .. PRINTED[#PRINTED])
    press(nil, "PAD1")
    check(placed == 1 and S.Shown(), "set: a press while it says so does nothing")
    Settle()
    check(not S.Shown() and w:IsShown(), "set: then it goes back to the list")
    ns.RefreshWindow()
    check(Row("Hello").status.__text:find("On LT + D-pad up", 1, true) and not Row("Hello").add.__shown, "set: which names the button")

    -- A taken button: named, and only on the second press.
    S.Open("Hello"); held.LT, held.RT = true, true
    local spare = ACTIONS[228]; ACTIONS[228] = { kind = "macro", text = "Potion" }
    press(nil, "PAD1")
    check(placed == 1 and answer():find("has Potion", 1, true) and answer():find("Press it again", 1, true), "set: a taken button asks first")
    press(nil, "PADDLEFT")
    check(placed == 2 and ACTIONS[221].text == "Hello" and ACTIONS[228].text == "Potion", "set: another button instead leaves it alone")
    check(not ACTIONS[206] and PRINTED[#PRINTED]:find("Cleared its old place: LT + D-pad up.", 1, true), "set: the old button is cleared, and it says so: " .. PRINTED[#PRINTED])
    check(ACTIONS[210] and ACTIONS[201].text == "Potion", "set: nothing else is touched")
    ACTIONS[240] = { kind = "macro", text = "Hello" }; ACTIONS[301] = { kind = "macro", text = "Hello" }; ACTIONS[5] = { kind = "macro", text = "Hello" }
    Settle(); S.Open("Hello")
    press(nil, "PAD1"); press(nil, "PAD4"); Settle(); S.Open("Hello"); press(nil, "PAD1")
    check(ACTIONS[228].text == "Potion", "set: asking starts again after another button")
    check(not ACTIONS[240] and ACTIONS[301] and ACTIONS[5], "set: another page is cleared too; a stance's bar and the keyboard bars aren't")
    press(nil, "PAD1")
    check(ACTIONS[228].text == "Hello" and PRINTED[#PRINTED]:find("in place of Potion", 1, true), "set: the second press replaces it, and says what it was")
    Settle(); S.Open("Hello"); local n = placed; press(nil, "PAD1")
    check(placed == n and answer():find("already on", 1, true), "set: where it is already, nothing changes")

    -- A stance's own bar in the place of another.
    held.RT = nil; stanceOver = unit.actionBars.leftBar
    press(nil, "PAD2")
    check(ACTIONS[307] and ACTIONS[307].text == "Hello" and not ACTIONS[211], "set: LT and B in a stance goes on the stance's bar")
    check(not ACTIONS[301] and ACTIONS[228], "set: and clears only that stance's bar")
    Settle(); stanceOver = nil; held.LT = nil

    -- B, the window closing and a fight all let go of the controller.
    S.Open("Hello")
    check(w.padBack() == true and not S.Shown() and w:IsShown() and w.padBack() == false, "set: B cancels to the list, then B closes the window")
    S.Open("Hello"); check(w.padHints().close == "Cancel", "set: the hint line says B cancels")
    S.page.catcher.__scripts.OnEvent(S.page.catcher)
    check(not S.Shown(), "set: a fight closes the page")
    IN_COMBAT = true; S.Open("Hello")
    check(not S.Shown() and PRINTED[#PRINTED]:find("in a fight", 1, true), "set: not in a fight, and it says so")
    IN_COMBAT = false; thePage = 4; S.Open("Hello")
    check(not S.Shown(), "set: not while the bars are for something else")
    thePage = 2; S.Open("Hello"); check(S.page.how.__text:find("page 2", 1, true), "set: another page of the bars is named")
    thePage = 1
    -- First free: the first empty one, never one that is taken.
    check(press(nil, "PAD1") == false, "set: A alone is First free button")
    check(ACTIONS[202] and ACTIONS[202].text == "Hello", "set: First free button takes the first empty one")
    Settle()
    -- The game refusing: said, not claimed.
    S.Open("Hello"); PlaceAction = function() end; held.LT = true; press(nil, "PADDDOWN")
    check(answer():find("didn't let it", 1, true) and S.Shown(), "set: if the game refuses, it says so")
    S.Close(); held.LT = nil

    InputUtil = nil; ns.RefreshWindow()
    check(not S.Ready() and not (Row("Hello") and Row("Hello").add.label.__text == "Set button" and Row("Hello").add.__shown), "set: with mouse and keyboard it's To bar as before")
    InputUtil, C_GamepadUI, C_GamePad, GetBindingKey, GetActionInfo, GetActionText = unpack(saved, 1, 6)
    GamepadMainActionBarFrame, ACTIONS, PickupAction = nil, {}, savedPickup
    if w:IsShown() then w:Hide() end
end

-- 0.11.2: a burst of changes brings the macros up to date once, reading
-- the bags and mounts once.
do
    Settle()
    if GamepadMacrosWindow then GamepadMacrosWindow:Hide() end   -- an open window lists them again to show them
    local lists, original = 0, ns.List
    ns.List = function(...) lists = lists + 1; return original(...) end
    Fire("BAG_UPDATE_DELAYED"); Fire("PLAYER_EQUIPMENT_CHANGED", 1); Fire("PLAYER_EQUIPMENT_CHANGED", 2)
    Fire("QUEST_ACCEPTED", 5); Fire("SPELLS_CHANGED")
    check(#AFTERS == 1 and lists == 0, "bags, gear, quests and spells changing together wait for one update")
    Settle()
    check(lists == 1, "and that update makes the macro list once: " .. lists)
    ns.List = original
end

-- Where the controller's cursor starts, at every opening.
do
    local w = GamepadMacrosWindow
    if w:IsShown() then ns.ToggleWindow() end
    for turn = 1, 3 do
        ns.ToggleWindow()
        local first = w.padFirst()
        check(w:IsShown() and first and first.macro and first:IsShown(), "cursor: opening " .. turn .. " starts on a macro")
        ns.ToggleWindow()
    end
end
