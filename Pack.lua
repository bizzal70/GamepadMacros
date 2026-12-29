local addonName, ns = ...

-- The gamepad macros: things a controller makes awkward in World of
-- Warcraft: Forever, from what controller players asked for (heal yourself
-- without targeting, use a quest item from the bags, save and wear a set of
-- gear, leave a group, say hello or thanks without a keyboard). Put one on
-- the gamepad's action bar and it is one button.
--
-- Macros every character can share go in the account-wide General macros
-- (120 slots), so they cost none of a character's 18. Only Heal Me, Heal
-- Nearest, Buff Nearest and Rez Nearest, whose spells are the class's, are
-- character macros.
--
-- A macro has name, desc, how and body, and may have:
--   general  true: an account-wide General macro
--   spells   spells it needs (waits until all are known)
--   icon     the icon to show (the question mark with #showtooltip if none)
--   needs    a function returning what is missing on this client, or nil
--   Body     a function giving the body now (the quest item macro)

ns.QUEST_ITEM = "Quest Item"
local GEAR_SET = "GamepadMacros"

-- Whether a controller is in use: a controller button or stick has been
-- used since logging in (GAME_PAD_ACTIVE_CHANGED). Being connected is not
-- enough: the author's PC reports two controllers with none in use
-- (2026-11-08). Once used it stays true for the session, so a Steam Deck
-- touchscreen tap (which counts as the mouse) does not hide anything.
-- Without C_GamePad the answer is yes.
ns.controllerUsed = false
function ns.ControllerInUse()
    if not C_GamePad then return true end
    return ns.controllerUsed
end

-- Spell IDs for the spells below, by their English names, so a client in
-- another language works too: the client's own name for the ID is used
-- beside the English one (never in its place). These are the original
-- game's IDs (rank 1) and unverified on Forever; an ID the client doesn't
-- know just gives nothing and the English name is used as before.
local SPELL_IDS = {
    ["Holy Light"] = 635, ["Lesser Heal"] = 2050, ["Heal"] = 2054,
    ["Healing Touch"] = 5185, ["Healing Wave"] = 331,
    ["Power Word: Fortitude"] = 1243, ["Arcane Intellect"] = 1459, ["Mark of the Wild"] = 1126,
    ["Blessing of Might"] = 19740, ["Blessing of Kings"] = 20217,
    ["Resurrection"] = 2006, ["Redemption"] = 7328, ["Ancestral Spirit"] = 2008, ["Rebirth"] = 20484,
}
-- Spells some items cast, and the Well Fed buff, by ID.
local FOOD_SPELL, DRINK_SPELL, POTION_SPELL, WELL_FED_SPELL = 433, 430, 439, 19705

function ns.SpellID(name)
    return SPELL_IDS[name]
end

-- The client's name for a spell ID, or nil (no such spell, not loaded yet,
-- a secret value, or the lookup failed).
local function SpellNameByID(id)
    if not (id and C_Spell and C_Spell.GetSpellName) then return nil end
    local ok, name = pcall(C_Spell.GetSpellName, id)
    if ok and name ~= nil and not (issecretvalue and issecretvalue(name)) and type(name) == "string" and name ~= "" then
        return name
    end
end
ns.SpellNameByID = SpellNameByID

-- The client's own name for a spell given by its English name, when it is
-- a different name (a client in another language); else nil.
function ns.LocalSpellName(name)
    local localName = SpellNameByID(SPELL_IDS[name])
    if localName and localName ~= name then return localName end
end

-- The name to write in a macro for a spell given by its English name: the
-- English name when the character knows it by that name (always, on an
-- English client), else the client's own name if the character knows the
-- spell, else the English name.
local function CastName(name)
    local localName = ns.LocalSpellName(name)
    if not localName or ns.KnowsByName(name) then return name end
    if ns.Knows(name) then return localName end
    return name
end
ns.CastName = CastName

-- The heal each class can cast on itself, from level 1, best first. A
-- priest learns Heal later: its line casts it once known, else Lesser Heal
-- goes off.
local HEALS = {
    PALADIN = { spell = "Holy Light", casts = { "Holy Light" } },
    PRIEST = { spell = "Lesser Heal", casts = { "Heal", "Lesser Heal" } },
    DRUID = { spell = "Healing Touch", casts = { "Healing Touch" } },
    SHAMAN = { spell = "Healing Wave", casts = { "Healing Wave" } },
}

-- The buff each class can put on someone else, best first.
local BUFFS = {
    PRIEST = { spell = "Power Word: Fortitude", casts = { "Power Word: Fortitude" } },
    MAGE = { spell = "Arcane Intellect", casts = { "Arcane Intellect" } },
    DRUID = { spell = "Mark of the Wild", casts = { "Mark of the Wild" } },
    PALADIN = { spell = "Blessing of Might", casts = { "Blessing of Kings", "Blessing of Might" } },
}

-- The spell each class can bring a dead friend back with.
local REZ = {
    PRIEST = { spell = "Resurrection", casts = { "Resurrection" } },
    PALADIN = { spell = "Redemption", casts = { "Redemption" } },
    SHAMAN = { spell = "Ancestral Spirit", casts = { "Ancestral Spirit" } },
    DRUID = { spell = "Rebirth", casts = { "Rebirth" } },
}

-- The best of `entry.casts` this character knows (else the first spell),
-- as the name to write in the macro.
local function BestKnown(entry)
    for _, spell in ipairs(entry.casts) do
        if ns.Knows(spell) then return CastName(spell) end
    end
    return CastName(entry.spell)
end

-- Heal Nearest and Buff Nearest: the spell on the closest friendly player,
-- never yourself (with nobody else near, nothing is cast). The game's
-- "nearest friendly player" moves on to the next one when the nearest is
-- already targeted, so the target is set aside first (in the focus) and
-- put back afterwards.
--
-- First, though, the friend you're pointing at: under the mouse, or (with a
-- controller) the game's soft target, when they're alive. Then the macro
-- stops there and your target is never touched.
local MACRO_LIMIT = 255
function ns.NearestBody(entry)
    local cast = BestKnown(entry)
    local nearest = ("/focus\n/cleartarget\n/targetfriendplayer\n/cast [help,nodead] %s\n/target focus\n/clearfocus"):format(cast)
    local first = "[@mouseover,help,nodead][@softfriend,help,nodead]"
    local body = ("#showtooltip %s\n/cast %s %s\n/stopmacro %s\n%s"):format(cast, first, cast, first, nearest)
    if #body > MACRO_LIMIT then
        -- A long spell name: the mouseover alone, to stay within the game's limit.
        first = "[@mouseover,help,nodead]"
        body = ("#showtooltip %s\n/cast %s %s\n/stopmacro %s\n%s"):format(cast, first, cast, first, nearest)
    end
    if #body > MACRO_LIMIT then
        -- Longer still (a long name in another language): a plain
        -- #showtooltip, which shows the spell the macro casts anyway.
        body = ("#showtooltip\n/cast %s %s\n/stopmacro %s\n%s"):format(first, cast, first, nearest)
    end
    return body
end

-- Rez Nearest: a dead friend under the mouse, else the one you have
-- targeted, else the nearest friendly player if they're dead.
function ns.RezBody(entry)
    local cast = BestKnown(entry)
    local first = "[@mouseover,help,dead][help,dead]"
    local text = "#showtooltip %s\n/cast %s %s\n/stopmacro %s\n/focus\n/cleartarget\n/targetfriendplayer\n/cast [help,dead] %s\n/target focus\n/clearfocus"
    local body = text:format(cast, first, cast, first, cast)
    if #body > MACRO_LIMIT then
        -- A long spell name (another language): the targeted friend alone
        -- first, to stay within the game's limit.
        first = "[help,dead]"
        body = text:format(cast, first, cast, first, cast)
    end
    if #body > MACRO_LIMIT then
        -- Longer still: a plain #showtooltip.
        body = ("#showtooltip\n/cast %s %s\n/stopmacro %s\n/focus\n/cleartarget\n/targetfriendplayer\n/cast [help,dead] %s\n/target focus\n/clearfocus")
            :format(first, cast, first, cast)
    end
    return body
end

-- Heal Me's text: the best heal this character knows, by name (a priest's
-- Heal once learned, else Lesser Heal). Casting by name casts the highest
-- rank learned (checked in Forever's combat log 2026-11-22).
function ns.HealBody(heal)
    local cast = CastName(heal.spell)
    for _, spell in ipairs(heal.casts) do
        if ns.Knows(spell) then
            cast = CastName(spell)
            break
        end
    end
    -- A living friend targeted: them. Otherwise (nothing, an enemy, or a
    -- dead friend targeted): yourself.
    return "#showtooltip\n/cast [help,nodead][@player] " .. cast
end

local function NoGearSets()
    if not (C_EquipmentSet and C_EquipmentSet.CreateEquipmentSet and C_EquipmentSet.SaveEquipmentSet
            and C_EquipmentSet.GetEquipmentSetID) then
        return "gear sets in this game"
    end
end

local function NoLeaveParty()
    if not (C_PartyInfo and C_PartyInfo.LeaveParty) then return "a way to leave from a macro" end
end

-- The quest item to use: one that starts a quest, else a quest item with a
-- use. Returns its item ID, or nil.
function ns.QuestItemID()
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo
            and C_Container.GetContainerItemQuestInfo) then
        return nil
    end
    local usable
    for bag = 0, 4 do
        local okSlots, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okSlots and type(slots) == "number") and slots or 0 do
            local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            local okQuest, quest = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
            if okInfo and type(info) == "table" and info.itemID and okQuest and type(quest) == "table" then
                if quest.questID and not quest.isActive then
                    return info.itemID                       -- starts a quest: the best choice
                end
                if not usable and quest.isQuestItem and C_Item and C_Item.GetItemSpell then
                    local okSpell, spell = pcall(C_Item.GetItemSpell, info.itemID)
                    if okSpell and spell then usable = info.itemID end
                end
            end
        end
    end
    return usable
end

-- Whether the item is in the game's Food & Drink category (consumable
-- class 0, subclass 5). Read without the item's details being loaded.
local function IsFoodOrDrink(id)
    if not (C_Item and C_Item.GetItemInfoInstant) then return false end
    local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, id)
    return ok and classID == 0 and subclassID == 5
end

-- Whether the item is in the game's Bandage category (consumable class 0,
-- subclass 7), whatever the client calls First Aid.
local function IsBandage(id)
    if not (C_Item and C_Item.GetItemInfoInstant) then return false end
    local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, id)
    return ok and classID == 0 and subclassID == 7
end

-- What is in the bags that has a use: { { id =, spell =, level =, min = } },
-- one entry per kind of item. Read once and kept until the bags change or an
-- item's details arrive, so the macros (which each look for their best item)
-- do not each walk every bag slot. Before 0.3.8 every bag change walked them
-- about ten times over and asked the game to load every item without a use
-- (most items), each arrival starting it all again: heavy lag on the first
-- bag opening after logging in (reported on CurseForge, 2026-11-18).
local snapshot
local requested = {}

-- What kind of thing an item is, from its class, read without its details
-- being loaded: "pole" (a fishing pole: weapon class 2, subclass 20),
-- "mount" (miscellaneous class 15, subclass 5), or nil.
local function ItemKind(id)
    if not (id and C_Item and C_Item.GetItemInfoInstant) then return nil end
    local ok, _, _, _, _, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, id)
    if not ok then return nil end
    if classID == 2 and subclassID == 20 then return "pole" end
    if classID == 15 and subclassID == 5 then return "mount" end
end
ns.ItemKind = ItemKind   -- item IDs whose details this addon asked the game for

-- Which kinds of item are in the bags (not how many): sorted item IDs.
-- Cheap next to a full read, which also asks each item for its use.
local function BagKinds()
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then return "" end
    local ids, seen = {}, {}
    for bag = 0, 4 do
        local okSlots, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okSlots and type(slots) == "number") and slots or 0 do
            local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            local id = okInfo and type(info) == "table" and info.itemID
            if id and not seen[id] then seen[id] = true; ids[#ids + 1] = id end
        end
    end
    table.sort(ids)
    return table.concat(ids, ",")
end

-- Forget the bags as read, if they hold different kinds of item now (an
-- arrow fired or a drink taken changes only a count, so the read is kept:
-- for a hunter that's every shot). `force` (an item's details arrived)
-- always forgets. Returns whether anything changed.
function ns.BagsChanged(force)
    if force or not snapshot then
        snapshot = nil
        return true
    end
    local kinds = BagKinds()
    if kinds == snapshot.kinds then return false end
    snapshot = nil
    return true
end

-- Whether this addon asked the game for this item's details.
function ns.ItemRequested(id)
    return id ~= nil and requested[id] == true
end

local function Snapshot()
    if snapshot then return snapshot end
    snapshot = { kinds = BagKinds() }
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo
            and C_Item and C_Item.GetItemSpell) then
        return snapshot
    end
    local seen = {}
    for bag = 0, 4 do
        local okSlots, slots = pcall(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okSlots and type(slots) == "number") and slots or 0 do
            local okInfo, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
            local id = okInfo and type(info) == "table" and info.itemID
            if id and not seen[id] then
                seen[id] = true
                local okSpell, spell = pcall(C_Item.GetItemSpell, id)
                if okSpell and type(spell) == "string" then
                    local itemLevel, minLevel, itemName = 0, 0, nil
                    if C_Item.GetItemInfo then
                        local okItem, name, _, _, level, min = pcall(C_Item.GetItemInfo, id)
                        if okItem then
                            itemLevel, minLevel = tonumber(level) or 0, tonumber(min) or 0
                            if type(name) == "string" then itemName = name end
                        end
                    end
                    snapshot[#snapshot + 1] = { id = id, spell = spell, level = itemLevel, min = minLevel, name = itemName }
                elseif ItemKind(id) == "pole" then
                    snapshot.poles = snapshot.poles or {}
                    snapshot.poles[#snapshot.poles + 1] = id
                elseif not requested[id] and C_Item.RequestLoadItemDataByID then
                    -- No use known: either it has none, or the game has not
                    -- loaded the item yet. Ask once, and only if not loaded.
                    local cached = false
                    if C_Item.IsItemDataCachedByID then
                        local okCached, isCached = pcall(C_Item.IsItemDataCachedByID, id)
                        cached = okCached and isCached == true
                    end
                    if not cached then
                        requested[id] = true
                        pcall(C_Item.RequestLoadItemDataByID, id)
                    end
                end
            end
        end
    end
    return snapshot
end

-- The best item in the bags that matches: either a set of spell names
-- (an item's use is a spell: bandages cast "First Aid", water "Drink",
-- healing potions "Healing Potion") or a function(itemID, spellName).
-- Best: the highest item level the character is high enough to use.
-- Returns its item ID, or nil.
--
-- Until the game has loaded an item's details it reports no spell for it.
-- Such an item is asked for, and the macros are brought up to date again
-- when it arrives (GET_ITEM_INFO_RECEIVED). Eat & Drink once missed the
-- food this way and used only the water (found 2026-11-17).
function ns.BestBagItem(spells)
    local okLevel, myLevel = pcall(UnitLevel, "player")
    myLevel = (okLevel and type(myLevel) == "number") and myLevel or 100
    local best, bestLevel
    for _, item in ipairs(Snapshot()) do
        local matches
        if type(spells) == "function" then
            matches = spells(item.id, item.spell, item.name)
        else
            matches = spells[item.spell]
        end
        if matches and item.min <= myLevel and (not bestLevel or item.level > bestLevel) then
            best, bestLevel = item.id, item.level
        end
    end
    return best
end

-- Bandages: what casts "First Aid", or anything in the Bandage category.
local function BANDAGE(id, spell)
    return spell == "First Aid" or IsBandage(id)
end
local DRINK_SPELLS = { ["Drink"] = true, ["Refreshment"] = true }
-- A spell name that is the client's own name for this spell ID.
local function IsSpellByID(spell, id)
    return type(spell) == "string" and spell == SpellNameByID(id)
end
local function IsDrinkSpell(spell)
    return DRINK_SPELLS[spell] or IsSpellByID(spell, DRINK_SPELL)
end

-- Buff food and drink (the ones that make you "Well Fed") are kept for when
-- you want the buff: Eat & Drink skips anything whose tooltip mentions it.
-- An item whose tooltip has not loaded yet is not judged (nor remembered).
local givesBuff = {}
local function GivesBuff(id)
    if givesBuff[id] ~= nil then return givesBuff[id] end
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return false end
    local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
    if not (ok and type(data) == "table" and type(data.lines) == "table" and #data.lines > 0) then return false end
    local buff = false
    -- "well fed", and the client's own name for the buff (another language).
    local wellFed = SpellNameByID(WELL_FED_SPELL)
    wellFed = wellFed and wellFed:lower()
    for _, line in ipairs(data.lines) do
        local text = line.leftText
        if type(text) == "string" and not (issecretvalue and issecretvalue(text)) then
            local lower = text:lower()
            if lower:find("well fed", 1, true) or (wellFed and lower:find(wellFed, 1, true)) then
                buff = true
            end
        end
    end
    givesBuff[id] = buff
    return buff
end

-- Plain food: what casts "Food" (or "Refreshment", food and drink at once),
-- or anything else in the Food & Drink category that is not a drink, since
-- Forever calls eating "Nutritious Food"; never buff food.
local function FOOD(id, spell)
    if GivesBuff(id) then return false end
    if spell == "Food" or spell == "Refreshment" or IsSpellByID(spell, FOOD_SPELL) then return true end
    return not IsDrinkSpell(spell) and IsFoodOrDrink(id)
end
-- Plain drink: what casts "Drink" (or "Refreshment"); never a buff drink.
local function DRINK(id, spell)
    return IsDrinkSpell(spell) and not GivesBuff(id)
end
-- Healing potions: what casts "Healing Potion", or the client's own name
-- for it.
local function POTION(id, spell)
    return spell == "Healing Potion" or IsSpellByID(spell, POTION_SPELL)
end
local HEARTHSTONE = 6948

-- A body that uses one item, or says in chat that there is none.
local function UseItem(id, missing)
    if id then return ("#showtooltip item:%d\n/use item:%d"):format(id, id) end
    return "/run print(\"GamepadMacros: no " .. missing .. " in your bags.\")"
end

function ns.BandageBody() return UseItem(ns.BestBagItem(BANDAGE), "bandage") end
-- Eat & Drink takes two steps, and the button shows the step it is on:
--   first:  what you need most (see ns.EatFirst): for a self-healer the
--           drink; for other casters the lower bar. A character with no
--           mana (warrior, rogue) only eats.
--   second: the other one, from the moment the first one's short cast
--           finishes and you sit down, unless that bar is already full
-- and goes back to the first step when you use the second, move, stand up
-- (the eating buff goes), go into or out of combat, or, if the eating buff
-- was never seen, after SIT_SECONDS. Between sittings the first step
-- follows your health and mana (out of combat: the game allows no macro
-- change in a fight). Both in one press does not work in Forever: the drink
-- cancels the food's short cast (found 2026-11-17). The macro is rewritten
-- for each step, and has the question-mark icon, so the button shows the
-- item. (A /castsequence's icon did not follow its steps.)
local SIT_SECONDS = 30
ns.eatStep = "food"
local eatSpell, eatName, eatAura   -- the first item's spell, and its buff once seen
local eatToken = 0                 -- tells a stale timer from the current sitting

local function Usable(value)
    return value ~= nil and not (issecretvalue and issecretvalue(value))
end

function ns.FoodAndDrink()
    return ns.BestBagItem(FOOD), ns.BestBagItem(DRINK)
end

-- How full a bar is, 0 to 1: "health" or "mana". Nil when the game can't
-- say, or the character has no mana at all.
local function Share(kind)
    local now, most
    if kind == "health" then
        if not (UnitHealth and UnitHealthMax) then return nil end
        local okNow, a = pcall(UnitHealth, "player")
        local okMost, b = pcall(UnitHealthMax, "player")
        now, most = okNow and a, okMost and b
    else
        if not (UnitPower and UnitPowerMax) then return nil end
        local okNow, a = pcall(UnitPower, "player", 0)
        local okMost, b = pcall(UnitPowerMax, "player", 0)
        now, most = okNow and a, okMost and b
    end
    if type(now) ~= "number" or type(most) ~= "number" or not Usable(now) or not Usable(most) or most <= 0 then return nil end
    return now / most
end
ns.Share = Share

-- Whether the character has mana (a druid in bear form still does). True
-- when the game can't say.
-- The game may hide mana from addons (in a fight, and possibly at other
-- times in Forever): then the class says. 0.12.0 took "can't tell" as "no
-- mana", and a paladin's Eat & Drink lost its drink (seen 8 Dec 2026).
local NO_MANA = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true }
local function ManaByClass()
    local ok, _, class = pcall(UnitClass, "player")
    if not ok or type(class) ~= "string" then return true end
    return not NO_MANA[class]
end
function ns.UsesMana()
    if not (UnitPower and UnitPowerMax) then return true end
    if Share("mana") ~= nil then return true end
    -- A max of 0 that can be read: certainly no mana.
    local ok, most = pcall(UnitPowerMax, "player", 0)
    if ok and type(most) == "number" and Usable(most) and most <= 0 then return false end
    return ManaByClass()
end

-- Whether the character can heal itself (a paladin, priest, shaman or
-- druid who knows its class heal): mana is what it sits down for.
function ns.HealsSelf()
    local _, class = UnitClass("player")
    local heal = HEALS[class]
    if not heal then return false end
    for _, name in ipairs(heal.casts) do
        if ns.Knows(name) then return true end
    end
    return false
end

-- Which to use first: "drink" or "food".
--   can heal itself: the drink, unless mana is already full (a heal
--     brings health back for mana, so mana is what matters)
--   other casters (mage, warlock, hunter): whichever bar is lower
--   no mana (warrior, rogue): the food
-- keep: the step shown now, kept while health and mana are within 5% of
-- each other (no flip-flopping as both refill). Even with nothing to go
-- on, a character whose own bar is mana drinks first.
function ns.EatFirst(keep)
    local health, mana = Share("health"), Share("mana")
    -- A client with no health or mana to read at all: food first, as before 0.12.0.
    if not (UnitPower and UnitPowerMax) then return "food" end
    if not ns.UsesMana() then return "food" end
    if ns.HealsSelf() then return (mana and mana >= 0.99) and "food" or "drink" end
    if not mana then return keep or "drink" end
    if health then
        if mana < health - 0.05 then return "drink" end
        if health < mana - 0.05 then return "food" end
    end
    if keep then return keep end
    local ok, powerType = pcall(UnitPowerType, "player")
    return (ok and powerType == 0) and "drink" or "food"
end

function ns.SetEatStep(step)
    if ns.eatStep == step then return end
    ns.eatStep = step
    ns.UpdateItemMacros()
end

-- Back to the first step, for the next sitting.
function ns.ResetEat()
    eatSpell, eatName, eatAura = nil, nil, nil
    ns.SetEatStep(ns.EatFirst())
end

-- Health or mana changed: out of a fight and not sitting, the first step
-- follows whichever you need more.
function ns.OnBarsChanged()
    if eatSpell or (InCombatLockdown and InCombatLockdown()) then return end
    ns.SetEatStep(ns.EatFirst(ns.eatStep))
end

-- Whether a spell the player just cast is the one this item casts.
local function CastsItem(spellID, itemID)
    if not itemID then return false end
    local ok, name, id = pcall(C_Item.GetItemSpell, itemID)
    if not ok then return false end
    if Usable(id) and id == spellID then return true end
    if type(name) == "string" and C_Spell and C_Spell.GetSpellName then
        local okName, cast = pcall(C_Spell.GetSpellName, spellID)
        if okName and cast == name then return true end
    end
    return false
end

-- UNIT_SPELLCAST_SUCCEEDED for the player.
function ns.OnPlayerCast(spellID)
    if not Usable(spellID) then return end
    local food, drink = ns.FoodAndDrink()
    local items = { food = food, drink = drink }
    local shown = ns.eatStep
    local other = shown == "food" and "drink" or "food"
    if eatSpell then
        -- Sitting: using the second one ends the sitting.
        if CastsItem(spellID, items[shown]) or CastsItem(spellID, items[other]) then ns.ResetEat() end
        return
    end
    if not CastsItem(spellID, items[shown]) then
        if CastsItem(spellID, items[other]) then ns.ResetEat() end
        return
    end
    -- The first one's cast finished. The second only if there is one,
    -- the character has mana to drink for, and that bar isn't full.
    local otherBar = Share(other == "drink" and "mana" or "health")
    if items[other] and ns.UsesMana() and not (otherBar and otherBar >= 0.99) then
        ns.SetEatStep(other)
        eatSpell, eatAura = spellID, nil
        local okName, name = pcall(C_Spell.GetSpellName, spellID)
        eatName = okName and name or nil
        eatToken = eatToken + 1
        local token = eatToken
        if C_Timer and C_Timer.After then
            C_Timer.After(SIT_SECONDS, function()
                -- Only if this sitting's eating buff was never seen; when it
                -- was, its going is what sends the button back.
                if token == eatToken and eatSpell and not eatAura then
                    ns.ResetEat()
                end
            end)
        end
    end
end

-- UNIT_AURA for the player: notices the eating buff arriving, and going
-- (standing up, or the food is finished).
function ns.OnPlayerAura(info)
    if not eatSpell or type(info) ~= "table" then return end
    if type(info.addedAuras) == "table" then
        for _, aura in ipairs(info.addedAuras) do
            if Usable(aura.spellId) and (aura.spellId == eatSpell or (eatName and aura.name == eatName)) then
                eatAura = aura.auraInstanceID
            end
        end
    end
    if eatAura and type(info.removedAuraInstanceIDs) == "table" then
        for _, id in ipairs(info.removedAuraInstanceIDs) do
            if id == eatAura then
                ns.ResetEat()
                return
            end
        end
    end
end

function ns.EatDrinkBody()
    local food, drink = ns.FoodAndDrink()
    -- No mana: a drink does nothing for you.
    if not ns.UsesMana() then return UseItem(food, "food") end
    if food and drink then
        if ns.eatStep == "drink" then return UseItem(drink, "drink") end
        return UseItem(food, "food")
    end
    return UseItem(food or drink, "food or drink")
end

-- Mana potions and Healthstones: by the spell they cast, else by name.
local function MANA(_, spell, name)
    return spell == "Restore Mana" or (type(name) == "string" and name:find("Mana Potion", 1, true) ~= nil)
end
local function HEALTHSTONE(_, spell, name)
    return spell == "Healthstone" or (type(name) == "string" and name:find("Healthstone", 1, true) ~= nil)
end
function ns.ManaBody() return UseItem(ns.BestBagItem(MANA), "mana potion") end
-- A healing potion first (it's for emergencies); a character with mana
-- and no healing potion left gets the mana potion instead.
function ns.PotionBody()
    local heal = ns.BestBagItem(POTION)
    if not heal and ns.UsesMana() then
        local mana = ns.BestBagItem(MANA)
        if mana then return UseItem(mana, "potion") end
    end
    return UseItem(heal, "healing potion")
end
function ns.HealthstoneBody() return UseItem(ns.BestBagItem(HEALTHSTONE), "Healthstone") end

-- Recover (0.29.0): Potion in a fight, Eat & Drink out of one, on one
-- button. It follows Eat & Drink's step, since both are rewritten together.
function ns.RecoverBody()
    local potion = ns.PotionBody():match("^#showtooltip item:%d+\n/use item:(%d+)$")
    local eat = ns.EatDrinkBody():match("^#showtooltip item:%d+\n/use item:(%d+)$")
    if potion and eat then
        return ("#showtooltip [combat] item:%s; item:%s\n/use [combat] item:%s; item:%s"):format(potion, eat, potion, eat)
    elseif potion then
        return ("#showtooltip item:%s\n/use [combat] item:%s\n/run if not UnitAffectingCombat(\"player\") then print(\"GamepadMacros: no food or drink in your bags.\") end"):format(potion, potion)
    elseif eat then
        return ("#showtooltip item:%s\n/use [nocombat] item:%s\n/run if UnitAffectingCombat(\"player\") then print(\"GamepadMacros: no healing potion in your bags.\") end"):format(eat, eat)
    end
    return "/run print(\"GamepadMacros: no healing potion, food or drink in your bags.\")"
end

-- The mount to call: one learned in the game's mount collection, a
-- favourite first, else a mount item in the bags. Returns a spell name or
-- an item ID (and which it is), or nil. Mounts come at level 40 in Forever.
function ns.FindMount()
    local journal = C_MountJournal
    if journal and journal.GetMountIDs and journal.GetMountInfoByID then
        local okIDs, ids = pcall(journal.GetMountIDs)
        local best
        for _, mountID in ipairs(okIDs and type(ids) == "table" and ids or {}) do
            local ok, name, _, _, _, usable, _, favourite, _, _, hidden, collected = pcall(journal.GetMountInfoByID, mountID)
            if ok and collected == true and not hidden and type(name) == "string" and name ~= "" then
                if favourite and usable ~= false then return name, "spell" end
                if not best or (usable ~= false and best.usable == false) then best = { name = name, usable = usable } end
            end
        end
        if best then return best.name, "spell" end
    end
    local item = ns.BestBagItem(function(id) return ItemKind(id) == "mount" end)
    if item then return item, "item" end
end

-- Mount: on a mount, gets off; else calls the mount (and, for a druid or
-- shaman, drops a travel form first).
function ns.MountBody()
    local mount, kind = ns.FindMount()
    if not mount then
        return "/dismount [mounted]\n/run if not IsMounted() then print(\"GamepadMacros: no mount yet (they come at level 40).\") end"
    end
    local _, class = UnitClass("player")
    local form = (class == "DRUID" or class == "SHAMAN") and "/cancelform [form]\n" or ""
    if kind == "item" then
        return ("#showtooltip item:%d\n/dismount [mounted]\n/stopmacro [mounted]\n%s/use item:%d"):format(mount, form, mount)
    end
    return ("#showtooltip %s\n/dismount [mounted]\n/stopmacro [mounted]\n%s/cast %s"):format(mount, form, mount)
end

-- Fishing: puts on the fishing pole from the bags first, if one is there
-- and none is worn, then casts.
function ns.PoleInBags()
    if not snapshot then Snapshot() end
    return snapshot.poles and snapshot.poles[1] or nil
end
-- 0.29.0: with the pole on, Fish also does Done Fishing's job when it's
-- time to fight (in a fight, or with a living enemy targeted), so one
-- button does both. Conditions only: in Forever a line that fails uses up
-- the press, so a macro can't fall through from one spell to the next.
local FIGHT = "[combat][harm,nodead]"
function ns.FishBody()
    local cast = CastName("Fishing")
    local pole = ns.PoleInBags()
    local okWorn, worn = pcall(GetInventoryItemID, "player", 16)
    if pole and not (okWorn and ItemKind(worn) == "pole") then
        return ("#showtooltip %s\n/equip item:%d\n/cast %s"):format(cast, pole, cast)
    end
    local back = ns.WeaponsBack and ns.WeaponsBack()
    if back then
        local lines = { ("#showtooltip %s item:%d; %s"):format(FIGHT, back[1].item, cast), "/stopcasting " .. FIGHT }
        for _, swap in ipairs(back) do
            lines[#lines + 1] = ("/equipslot %s %d item:%d"):format(FIGHT, swap.slot, swap.item)
        end
        lines[#lines + 1] = "/cast [nocombat,noharm][nocombat,dead] " .. cast
        return table.concat(lines, "\n")
    end
    return ("#showtooltip %s\n/cast %s"):format(cast, cast)
end

-- Done Fishing (0.15.0): puts back what you held before the pole went on.
-- Your weapons are noted whenever you are not holding a pole (kept per
-- character, so a relog with the pole in hand is fine), and left alone from
-- the moment it goes on. The hat, gloves and boots too: the other places
-- fishing gear is worn. Weapons first: they can be changed in a fight.
local GEAR_SLOTS = { 16, 17, 1, 10, 8 }
local RESTORE_SECONDS = 30   -- how long after the pole comes off a second press can finish the job
local LOST_SECONDS = 2       -- an off hand gone this shortly before the pole shows was moved by the pole
local restoreUntil, lostOff, lostAt

local function Now() return type(GetTime) == "function" and GetTime() or 0 end

local function WornGear()
    local worn = {}
    for _, slot in ipairs(GEAR_SLOTS) do
        local ok, id = pcall(GetInventoryItemID, "player", slot)
        if ok and type(id) == "number" then worn[slot] = id end
    end
    return worn
end

-- The slots that do not hold what they did before fishing.
local function GearMissing(worn)
    local missing, gear = {}, ns.char and ns.char.gear or {}
    for _, slot in ipairs(GEAR_SLOTS) do
        if gear[slot] and worn[slot] ~= gear[slot] then missing[#missing + 1] = slot end
    end
    return missing
end

-- Called when gear or bags change, before the macros are brought up to date.
function ns.TrackGear()
    if not ns.char or InCombatLockdown() then return end
    local char, worn = ns.char, WornGear()
    if ItemKind(worn[16]) == "pole" then
        if not char.fishing then
            char.fishing = true
            if char.gear and not char.gear[17] and lostOff and Now() - lostAt <= LOST_SECONDS then
                char.gear[17] = lostOff
            end
        end
        lostOff, restoreUntil = nil, nil
        return
    end
    if char.fishing then
        -- The pole is off. Until everything is back (or you put on something
        -- else yourself, or a while has passed) the macro can finish the job.
        local gear = char.gear or {}
        local own = (worn[16] and worn[16] ~= gear[16]) or (worn[17] and worn[17] ~= gear[17])
        if not own and #GearMissing(worn) > 0 then
            if not restoreUntil then
                restoreUntil = Now() + RESTORE_SECONDS
                if C_Timer and C_Timer.After and ns.BringUpToDate then
                    C_Timer.After(RESTORE_SECONDS + 1, function() ns.BringUpToDate() end)
                end
            end
            if Now() < restoreUntil then return end
        end
        char.fishing, restoreUntil = false, nil
    end
    if not worn[16] then return end   -- empty-handed: keep the last weapon known
    local before = char.gear
    if before and before[17] and not worn[17] and before[16] == worn[16] then
        lostOff, lostAt = before[17], Now()
    elseif worn[17] then
        lostOff = nil
    end
    char.gear = worn
end

-- What Done Fishing would put back, weapons first: { {slot, item}, ... },
-- or nil when there is nothing to put back.
function ns.WeaponsBack()
    if not (ns.char and ns.char.fishing and ns.char.gear) then return nil end
    local missing = GearMissing(WornGear())
    if #missing == 0 then return nil end
    local back = {}
    for _, slot in ipairs(missing) do back[#back + 1] = { slot = slot, item = ns.char.gear[slot] } end
    return back
end

-- 0.18.0: Fish puts the pole on before it casts, so when there is no water
-- where you're looking you'd be left standing with a pole. Then your weapons
-- go back on by themselves, never in a fight. Only the weapons: a fishing
-- hat or gloves you chose to wear stay on.
-- The game's own words for it, in its language; its English as a fallback.
local function NoWater(message)
    if type(message) ~= "string" or (issecretvalue and issecretvalue(message)) then return false end
    for _, name in ipairs({ "SPELL_FAILED_NOT_FISHABLE", "SPELL_FAILED_TOO_SHALLOW" }) do
        local words = _G[name]
        if type(words) == "string" and words ~= "" and message:find(words, 1, true) then return true end
    end
    local low = message:lower()
    return low:find("fishable", 1, true) ~= nil or low:find("too shallow", 1, true) ~= nil
end

local function Busy()
    for _, name in ipairs({ "UnitChannelInfo", "UnitCastingInfo" }) do
        local ok, cast = pcall(function() return _G[name] and _G[name]("player") end)
        if ok and cast ~= nil then return true end
    end
    return false
end

local function WeaponsMissing()
    local back = {}
    for _, swap in ipairs(ns.WeaponsBack() or {}) do
        if swap.slot == 16 or swap.slot == 17 then back[#back + 1] = swap end
    end
    return back
end

-- A few tries: the pole may still be on its way to your hands.
local missToken = 0
function ns.OnNoWater()
    if not (ns.char and ns.db and ns.db.missBack ~= false and ns.Exists("Fish") and C_Timer and C_Timer.After) then return end
    missToken = missToken + 1
    local token, tried = missToken, false
    local function Try(left)
        -- A newer miss, a fight, or a cast that did work: leave it be.
        if token ~= missToken or InCombatLockdown() or Busy() then return end
        ns.TrackGear()
        local back = WeaponsMissing()
        if #back == 0 then
            if tried then ns.Print("No water there: your weapons are back on. Fish again and the pole goes back on.") end
            if tried or left == 0 then return end
        else
            tried = true
            for _, swap in ipairs(back) do
                if C_Item and C_Item.EquipItemByName then pcall(C_Item.EquipItemByName, swap.item, swap.slot) end
            end
        end
        if left > 0 then C_Timer.After(0.5, function() Try(left - 1) end) end
    end
    C_Timer.After(0.4, function() Try(4) end)
end

-- What the game said when Fishing failed for another reason is kept (the
-- last one), so /gpm debug can show words this doesn't know.
do
    local lastError, errorAt, failedAt
    local function Note()
        if lastError and failedAt and math.abs(errorAt - failedAt) < 0.5 and ns.char then ns.char.fishError = lastError end
    end
    local watch = CreateFrame("Frame")
    pcall(watch.RegisterEvent, watch, "UI_ERROR_MESSAGE")
    pcall(watch.RegisterUnitEvent, watch, "UNIT_SPELLCAST_FAILED", "player")
    watch:SetScript("OnEvent", function(_, event, _, second, third)
        if event == "UI_ERROR_MESSAGE" then
            if NoWater(second) then ns.Try("OnNoWater", ns.OnNoWater) return end
            if type(second) == "string" and not (issecretvalue and issecretvalue(second)) then lastError, errorAt = second, Now(); Note() end
        elseif type(third) == "number" and not (issecretvalue and issecretvalue(third)) then
            local ok, name = pcall(function() return C_Spell.GetSpellName(third) end)
            if ok and name == CastName("Fishing") then failedAt = Now(); Note() end
        end
    end)
    ns.fishWatch = watch   -- for the tests
end

function ns.DoneFishingBody()
    if not (ns.char and ns.char.fishing) then
        return "/run print(\"GamepadMacros: no weapons to put back, you are not holding a fishing pole.\")"
    end
    if not ns.char.gear then
        return "/run print(\"GamepadMacros: no weapons noted yet. Put them on by hand this once.\")"
    end
    local missing = GearMissing(WornGear())
    if #missing == 0 then
        return "/run print(\"GamepadMacros: no weapons to put back, you are wearing them.\")"
    end
    local lines = { "#showtooltip item:" .. ns.char.gear[missing[1]], "/stopcasting" }
    for _, slot in ipairs(missing) do
        lines[#lines + 1] = ("/equipslot %d item:%d"):format(slot, ns.char.gear[slot])
    end
    return table.concat(lines, "\n")
end

local function NoMarkers()
    if type(SetRaidTarget) ~= "function" then return "raid markers in this game" end
end

function ns.QuestItemBody()
    local id = ns.QuestItemID()
    if id then
        return ("#showtooltip item:%d\n/use item:%d"):format(id, id)
    end
    return "/run print(\"GamepadMacros: no quest item to use in your bags.\")"
end

-- The macros for this character's class, in the order the window lists
-- them. Macros that use an item or spell show it with #showtooltip; the
-- others (emotes, gear, leaving) keep their own icon.
-- The window's headings, in order, for each macro's group.
ns.GROUPS = {
    { key = "help", title = "Healing and help" },
    { key = "bags", title = "From your bags" },
    { key = "travel", title = "Travel and fishing" },
    { key = "group", title = "Gear and group" },
    { key = "say", title = "Say and show" },
}

function ns.List()
    local _, class = UnitClass("player")
    local list = {}
    local heal = HEALS[class]
    if heal then
        list[#list + 1] = { name = "Heal Me", group = "help", desc = CastName(heal.spell) .. " on a friend you have targeted, else yourself",
            how = "With a friendly player targeted, heals them. Otherwise it heals you: with nothing targeted, with an enemy targeted (your target stays on the enemy), or with a dead friend targeted. No need to aim at your own frame.",
            spells = { heal.spell }, body = ns.HealBody(heal) }
        list[#list + 1] = { name = "Heal Nearest", group = "help", desc = CastName(heal.spell) .. " on the friend you point at, else the closest friendly player",
            how = "Heals the friendly player under your mouse (or, with a controller, your soft target) if there is one. Otherwise it heals the friendly player nearest to you, never yourself (Heal Me is for that); with nobody else near, nothing is cast. Your own target is put back straight afterwards, so you can keep fighting. It uses the game's focus to do that, so any focus you had set is cleared.",
            spells = { heal.spell }, body = ns.NearestBody(heal) }
    end
    local buff = BUFFS[class]
    if buff then
        list[#list + 1] = { name = "Buff Nearest", group = "help", desc = CastName(buff.spell) .. " on the closest friendly player",
            how = "Puts your best buff on the friendly player nearest to you, never yourself. With nobody else near, nothing is cast. Your own target is put back straight afterwards. It uses the game's focus to do that, so any focus you had set is cleared.",
            spells = { buff.spell }, body = ns.NearestBody(buff) }
    end
    local rez = REZ[class]
    if rez then
        list[#list + 1] = { name = "Rez Nearest", group = "help", desc = CastName(rez.spell) .. " on a dead friend",
            how = "Brings back a dead friendly player: the one under your mouse, else the one you have targeted, else the nearest friendly player if they're dead. Your own target is put back straight afterwards. It uses the game's focus to do that, so any focus you had set is cleared.",
            spells = { rez.spell }, body = ns.RezBody(rez) }
    end
    list[#list + 1] = { name = ns.QUEST_ITEM, group = "bags", general = true, icon = "INV_Misc_Note_06",
        desc = "Uses the quest item in your bags",
        how = "Uses the item in your bags that starts a quest, or else a quest item you can use. GamepadMacros keeps the macro pointing at the right item as your bags change (outside combat).",
        Body = ns.QuestItemBody, body = ns.QuestItemBody() }
    list[#list + 1] = { name = "Bandage", group = "bags", general = true, icon = "INV_Misc_Bandage_15",
        desc = "Uses your best bandage on yourself",
        how = "Uses the best bandage in your bags that you can use. GamepadMacros keeps the macro on your best one as your bags change (outside combat).",
        Body = ns.BandageBody, body = ns.BandageBody() }
    list[#list + 1] = { name = "Eat & Drink", group = "bags", general = true, icon = "INV_Misc_Food_15",
        desc = "Eats or drinks first, whichever you need more",
        how = "Press once to sit down with what you need most. A paladin, priest, shaman or druid drinks first (you can heal yourself, so mana is what you sit for), and eats first only with full mana. A mage, warlock or hunter starts with whichever bar is lower. As soon as you are sitting, the button turns into the other one: press again to use it as well. It turns back when you use it, move, stand up or go into combat, and between sittings it follows your health and mana (outside combat). A warrior or rogue, with no mana, only eats. Buff food and drink (Well Fed) are left for you to use yourself. With only one of them in your bags, it uses that.",
        Body = ns.EatDrinkBody, body = ns.EatDrinkBody() }
    list[#list + 1] = { name = "Potion", group = "bags", general = true, icon = "INV_Potion_51",
        desc = "Drinks your best healing potion",
        how = "Drinks the best healing potion in your bags that you can use, for an emergency in a fight. A character with mana and no healing potion left drinks a mana potion instead.",
        Body = ns.PotionBody, body = ns.PotionBody() }
    list[#list + 1] = { name = "Recover", group = "bags", general = true, icon = "INV_Potion_51",
        desc = "Potion in a fight, Eat & Drink out of one",
        how = "One button for getting your health back. In a fight it drinks your best healing potion (like Potion); out of a fight it eats or drinks (like Eat & Drink, two presses when you need both). Use it in place of those two to free a button.",
        Body = ns.RecoverBody, body = ns.RecoverBody() }
    if class ~= "WARRIOR" and class ~= "ROGUE" then
        list[#list + 1] = { name = "Mana Potion", group = "bags", general = true, icon = "INV_Potion_76",
            desc = "Drinks your best mana potion",
            how = "Drinks the best mana potion in your bags that you can use. GamepadMacros keeps the macro on your best one as your bags change (outside combat).",
            Body = ns.ManaBody, body = ns.ManaBody() }
    end
    list[#list + 1] = { name = "Healthstone", group = "bags", general = true, icon = "INV_Stone_04",
        desc = "Uses the Healthstone in your bags",
        how = "Uses the best Healthstone in your bags, whichever kind a warlock made you, so you never have to find it again. A spare emergency heal beside Potion: it has its own cooldown.",
        Body = ns.HealthstoneBody, body = ns.HealthstoneBody() }
    list[#list + 1] = { name = "Mount", group = "travel", general = true, icon = "Ability_Mount_RidingHorse",
        desc = "Gets on your mount, or off it",
        how = "Calls your mount (a favorite first, else the one you have), and gets you off it on the next press. A druid or shaman leaves travel form first. Mounts come at level 40 in Forever; until then it says so. GamepadMacros keeps it on your mount as you get new ones (outside combat).",
        Body = ns.MountBody, body = ns.MountBody() }
    list[#list + 1] = { name = "Hearth", group = "travel", general = true, icon = "INV_Misc_Rune_01",
        desc = "Uses your Hearthstone",
        how = "Uses your Hearthstone to go back to your inn, with no bag to open.",
        body = ("#showtooltip item:%d\n/use item:%d"):format(HEARTHSTONE, HEARTHSTONE) }
    list[#list + 1] = { name = "Fish", group = "travel", general = true, icon = "Trade_Fishing",
        desc = "Puts on your fishing pole if needed, then fishes",
        how = "Casts Fishing. If your fishing pole is in your bags and you are not holding one, it puts it on first. When the bobber splashes, press interact ({X} on a controller) to reel in. No water there? Your weapons go back on by themselves. Time to fight? In a fight, or with an enemy targeted, the same button puts your weapons back, so you don't need Done Fishing on a bar.",
        spells = { "Fishing" }, Body = ns.FishBody, body = ns.FishBody() }
    list[#list + 1] = { name = "Done Fishing", group = "travel", general = true, icon = "INV_Sword_04",
        desc = "Puts your weapons back on after fishing",
        how = "Takes the fishing pole off and puts back what you held before it: your weapon, and your shield or off hand. A hat, gloves or boots you changed while fishing go back too. Nothing to save first: GamepadMacros notes your weapons before the pole goes on. If a fish pulls you into a fight, it still puts your weapons back (the game does not allow the rest in a fight). If something is left over, press it again.",
        spells = { "Fishing" }, Body = ns.DoneFishingBody, body = ns.DoneFishingBody() }
    list[#list + 1] = { name = "Save Gear", group = "group", general = true, icon = "INV_Chest_Chain",
        desc = "Saves what you are wearing as a gear set",
        how = "Saves everything you are wearing as the gear set \"" .. GEAR_SET .. "\", replacing what was saved before. Wear Gear puts it back on.",
        needs = NoGearSets,
        body = "/run local s=C_EquipmentSet local i=s.GetEquipmentSetID(\"" .. GEAR_SET .. "\") "
            .. "if i then s.SaveEquipmentSet(i) else s.CreateEquipmentSet(\"" .. GEAR_SET .. "\") end "
            .. "print(\"GamepadMacros: gear saved.\")" }
    list[#list + 1] = { name = "Wear Gear", group = "group", general = true, icon = "INV_Shoulder_02",
        desc = "Puts your saved gear set back on",
        how = "Equips the gear set Save Gear saved, every piece at once. Not in combat: the game does not allow it.",
        needs = NoGearSets, body = "/equipset " .. GEAR_SET }
    list[#list + 1] = { name = "Mark Target", group = "group", general = true, icon = "Ability_Hunter_SniperShot",
        desc = "Puts a skull over your target, or takes it off",
        how = "Marks your target with the skull, the sign for \"kill this first\" in a group. Press again to take it off.",
        needs = NoMarkers,
        body = "/run local u=\"target\" if GetRaidTargetIndex(u)==8 then SetRaidTarget(u,0) else SetRaidTarget(u,8) end" }
    list[#list + 1] = { name = "Ready Check", group = "group", general = true, icon = "INV_Misc_PocketWatch_01",
        desc = "Asks your group if everyone is ready",
        how = "Starts a ready check (/readycheck) for your party or raid. You need to lead the group or be an assistant.",
        body = "/readycheck" }
    list[#list + 1] = { name = "Leave Group", group = "group", general = true, icon = "Ability_Rogue_Sprint",
        desc = "Leaves your party or raid", how = "Leaves the party or raid you are in, with no menu to find.",
        needs = NoLeaveParty, body = "/run C_PartyInfo.LeaveParty()" }
    list[#list + 1] = { name = "Hello", group = "say", general = true, icon = "INV_Misc_Toy_10",
        desc = "Waves at your target", how = "Waves (the /wave emote), at your target if you have one.", body = "/wave" }
    list[#list + 1] = { name = "Thanks", group = "say", general = true, icon = "INV_Misc_Gift_01",
        desc = "Thanks your target", how = "Thanks your target (the /thank emote), for a buff or a hand in a fight.", body = "/thank" }
    list[#list + 1] = { name = "Follow Me", group = "say", general = true, icon = "Ability_Tracking",
        desc = "Asks others to follow you", how = "Waves others on to follow you (the /followme emote).", body = "/followme" }
    list[#list + 1] = { name = "Need Help", group = "say", general = true, icon = "Spell_Holy_SealOfProtection",
        desc = "Calls for help", how = "Calls out for help (the /helpme emote).", body = "/helpme" }
    list[#list + 1] = { name = "Screenshot", group = "say", general = true, icon = "INV_Misc_Spyglass_03",
        desc = "Takes a screenshot",
        how = "Takes a screenshot of the game, the same as the Print Screen key, for when there's no keyboard. The game says \"Screen captured\" in chat and saves it in its Screenshots folder.",
        body = "/run Screenshot()" }
    return list
end
