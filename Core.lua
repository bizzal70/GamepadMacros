local addonName, ns = ...

-- Adds the gamepad macros (Pack.lua) to the macro lists when asked: from
-- the window, or /gpm add. Never by itself. A macro is only ever added
-- under a name not already in use, so macros you made are never touched.

local ICON = 134400      -- the question mark: with #showtooltip, the macro shows what it uses

local accountDefaults = {
    minimapButton = true,
    -- Lower right on the rim (radians, 0 = east), clear of the author's
    -- other addons' buttons.
    minimapAngle = -1.2,
    generalMade = {},    -- name -> true for each account-wide macro this addon added
    iconSet = {},        -- name -> "dynamic" (question mark) or "fixed" (its own icon, nothing in the bags); true = dynamic
    written = {},        -- name -> the text this addon last gave each account-wide macro
    windowPoint = nil,   -- where the window was last dragged to
    welcomed = false,    -- the one-time welcome line has been shown
}
local charDefaults = {
    made = {},           -- name -> true for each character macro this addon added (Heal Me)
    written = {},        -- name -> the text this addon last gave each character macro
    gear = nil,          -- slot -> item ID worn when last not fishing (Done Fishing)
    fishing = false,     -- a fishing pole is on, or just came off
}

function ns.Print(msg)
    print("|cffd9a066GamepadMacros|r: " .. tostring(msg))
end

-- Whether this character knows a spell, by name. If the client cannot say,
-- the answer is yes, so nothing is held back for good.
function ns.KnowsByName(name)
    if not (C_Spell and C_Spell.GetSpellInfo) then return true end
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    if not ok then return true end
    if type(info) ~= "table" or not info.spellID then return false end
    if type(IsPlayerSpell) == "function" then
        local ok2, known = pcall(IsPlayerSpell, info.spellID)
        if ok2 and known ~= nil then return known and true or false end
    end
    return true
end

-- Whether this character knows a spell given by its English name: by that
-- name, or (on a client in another language) by the spell's ID, or by the
-- name the client gives that ID (ns.SpellID / ns.LocalSpellName in
-- Pack.lua). The English answer comes first, so an English client is
-- answered exactly as before.
-- Whether the game is in English: there, a spell is known by its English
-- name or not at all, exactly as before spell IDs were added (an ID that
-- turns out to be another spell on Forever can't offer a wrong macro).
local function EnglishClient()
    if type(GetLocale) ~= "function" then return false end
    local ok, locale = pcall(GetLocale)
    return ok and type(locale) == "string" and locale:sub(1, 2) == "en"
end
ns.EnglishClient = EnglishClient

function ns.Knows(name)
    if ns.KnowsByName(name) then return true end
    if EnglishClient() then return false end
    local id = ns.SpellID and ns.SpellID(name)
    if not id then return false end
    if type(IsPlayerSpell) == "function" then
        local ok, known = pcall(IsPlayerSpell, id)
        if ok and known == true then return true end
    end
    local localName = ns.LocalSpellName and ns.LocalSpellName(name)
    return localName ~= nil and ns.KnowsByName(localName) == true
end

function ns.Exists(name)
    local ok, index = pcall(GetMacroIndexByName, name)
    return ok and type(index) == "number" and index > 0
end

-- Free macro slots: account-wide General ones, or the character's own.
local function FreeSlots(general)
    local max = general and (MAX_ACCOUNT_MACROS or 120) or (MAX_CHARACTER_MACROS or 18)
    local ok, account, perCharacter = pcall(GetNumMacros)
    local used = general and account or perCharacter
    if not ok or type(used) ~= "number" then return max end
    return max - used
end

-- Where a macro stands: "have" (in the macro lists), "needs" (a spell or a
-- game feature is missing; also returns what) or "ready" (can be added).
function ns.Status(macro)
    if ns.Exists(macro.name) then return "have" end
    for _, spell in ipairs(macro.spells or {}) do
        if not ns.Knows(spell) then return "needs", (ns.LocalSpellName and ns.LocalSpellName(spell)) or spell end
    end
    local missing = macro.needs and macro.needs()
    if missing then return "needs", missing end
    return "ready"
end

-- Adds one macro. With quiet, says nothing when it works. Returns whether
-- it was added.
function ns.AddOne(macro, quiet)
    if InCombatLockdown() then
        ns.Print("Macros cannot be added in combat.")
        return false
    end
    if ns.Status(macro) ~= "ready" then return false end
    if FreeSlots(macro.general) <= 0 then
        local hint = ""
        local okLoaded, macroKit = pcall(function() return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("MacroKit") end)
        if not macro.general and okLoaded and macroKit then
            hint = " Remove MacroKit macros you don't use (/macrokit) to make room."
        end
        ns.Print("Your " .. (macro.general and "General" or "character") .. " macros are full, so " .. macro.name .. " was not added." .. hint)
        return false
    end
    local body = macro.Body and macro.Body() or macro.body
    -- A macro that follows the bags gets the question mark, so its button
    -- shows the item it uses now (a fixed icon hides #showtooltip's).
    local icon = macro.Body and ns.IconFor(macro, body) or macro.icon or ICON
    local ok, index = pcall(CreateMacro, macro.name, icon, body, not macro.general)
    if not (ok and index) and macro.icon then
        -- An icon this client does not know: the question mark instead.
        ok, index = pcall(CreateMacro, macro.name, ICON, body, not macro.general)
    end
    if ok and index then
        if macro.general then ns.db.generalMade[macro.name] = true else ns.char.made[macro.name] = true end
        if macro.Body then ns.db.iconSet[macro.name] = (ok and icon ~= ICON) and "fixed" or "dynamic" end
        ns.Written(macro)[macro.name] = body
        if not quiet then ns.Print("Added " .. macro.name .. ". Click To bar in the window to put it on your action bar, or drag it there.") end
        ns.RefreshWindow()
        return true
    end
    ns.Print("The game would not create " .. macro.name .. ".")
    return false
end

-- Adds every macro this character can use that is missing.
function ns.AddAll()
    if InCombatLockdown() then
        ns.Print("Macros cannot be added in combat.")
        return
    end
    local added, waiting = {}, {}
    for _, macro in ipairs(ns.List()) do
        local status, missing = ns.Status(macro)
        if status == "ready" then
            if ns.AddOne(macro, true) then added[#added + 1] = macro.name end
        elseif status == "needs" then
            waiting[#waiting + 1] = macro.name .. " (" .. missing .. ")"
        end
    end
    if #added > 0 then
        ns.Print("Added: " .. table.concat(added, ", ") .. ". Put them on your gamepad's bars with To bar in the window, or drag them.")
    else
        ns.Print("You already have every gamepad macro this character can use.")
    end
    if #waiting > 0 then
        ns.Print("Not added: " .. table.concat(waiting, ", ") .. ".")
    end
    ns.RefreshWindow()
end

-- Macros an older version added that are no longer part of the pack, with
-- the text it wrote: removed at login if they're still just as it left them
-- (one you changed is yours to keep).
local RETIRED = {
    ["Screenshot in 3s"] = "/run C_Timer.After(3, Screenshot)",
}
function ns.RemoveRetired()
    if InCombatLockdown and InCombatLockdown() then return {} end
    local removed = {}
    for name, body in pairs(RETIRED) do
        if ns.db.generalMade[name] then
            local index = GetMacroIndexByName(name)
            if index and index > 0 then
                local _, _, current = GetMacroInfo(index)
                if type(current) == "string" and current:match("^%s*(.-)%s*$") == body and pcall(DeleteMacro, index) then
                    removed[#removed + 1] = name
                end
            end
            ns.db.generalMade[name] = nil
            if type(ns.db.written) == "table" then ns.db.written[name] = nil end
        end
    end
    if #removed > 0 then
        table.sort(removed)
        ns.Print("Removed " .. table.concat(removed, ", ") .. ": no longer part of GamepadMacros.")
    end
    return removed
end

-- Deletes the macros this addon added. Any you made yourself stay.
function ns.Remove()
    if InCombatLockdown() then
        ns.Print("Macros cannot be removed in combat.")
        return
    end
    local removed = {}
    for _, made in ipairs({ ns.char.made, ns.db.generalMade }) do
        for name in pairs(made) do
            if ns.Exists(name) and pcall(DeleteMacro, GetMacroIndexByName(name)) then
                removed[#removed + 1] = name
            end
            made[name] = nil
        end
    end
    table.sort(removed)
    ns.RefreshWindow()
    if #removed > 0 then
        ns.Print("Removed: " .. table.concat(removed, ", ") .. ".")
    else
        ns.Print("There were no GamepadMacros macros to remove.")
    end
end

-- Deletes one macro this addon added (from the window). Returns whether it went.
function ns.RemoveOne(name)
    if InCombatLockdown() then
        ns.Print("Macros cannot be removed in combat.")
        return false
    end
    if not ns.Made(name) then return false end
    local gone = ns.Exists(name) and pcall(DeleteMacro, GetMacroIndexByName(name))
    ns.char.made[name], ns.db.generalMade[name] = nil, nil
    if gone then ns.Print("Removed " .. name .. ".") end
    ns.RefreshWindow()
    return gone and true or false
end

-- Whether this addon made the macro of this name.
function ns.Made(name)
    return (ns.char and ns.char.made[name]) or (ns.db and ns.db.generalMade[name]) or false
end

-- Whether a macro's text has exactly the shape this addon writes for the
-- macros that use something from the bags. Used to recognise our own macro
-- when the record that we made it has been lost: saved settings are only
-- written when the game closes normally, so after a crash the macro exists
-- but the record does not, and it was never kept up to date again (Eat &
-- Drink stuck on water only, found 2026-11-17).
--
-- Only the shapes nobody writes by hand are taken back by themselves (sure
-- = true). A plain "use this item" macro could be the player's own Potion
-- or Bandage, so for those the window asks first (Keep updated).
local OUR_SHAPES = {
    { "^#showtooltip item:%d+\n/use item:%d+$" },
    { "^#showtooltip item:%d+\n/use item:%d+\n/use item:%d+$" },
    { "^#showtooltip\n/castsequence reset=%d+ item:%d+, item:%d+$", sure = true },
    { '^/run print%("GamepadMacros: no [^"]*"%)$', sure = true },
}
-- The game can hand back a macro's text with a line break (or a carriage
-- return) after it that was never typed; it is ignored when comparing.
local function Trim(text)
    return (text:gsub("\r", ""):gsub("%s+$", ""))
end
ns.Trim = Trim

-- With sure, only the shapes that are certainly this addon's.
function ns.LooksMade(body, sure)
    if type(body) ~= "string" then return false end
    body = Trim(body)
    for _, shape in ipairs(OUR_SHAPES) do
        if (shape.sure or not sure) and body:find(shape[1]) then return true end
    end
    return false
end

-- A macro in the list under one of this addon's bag macros' names, in its
-- shape, that it has no record of making: the window offers to take it back.
function ns.CanAdopt(macro)
    if not macro.Body or ns.Made(macro.name) then return false end
    local okIndex, index = pcall(GetMacroIndexByName, macro.name)
    if not okIndex or type(index) ~= "number" or index == 0 then return false end
    local okInfo, _, _, current = pcall(GetMacroInfo, index)
    return okInfo and ns.LooksMade(current) or false
end

-- Takes such a macro back, so it follows the bags again.
function ns.Adopt(name)
    if InCombatLockdown() then
        ns.Print("Macros cannot be changed in combat.")
        return
    end
    ns.db.generalMade[name] = true
    ns.UpdateItemMacros()
    ns.Print(name .. " will follow your bags again.")
    ns.RefreshWindow()
end

-- Keeps the macros that use something from the bags (Quest Item, Bandage,
-- Eat & Drink, Potion) on the right item, whenever the bags change. Only
-- touches a macro this addon made (or one in exactly its shape), and never
-- in combat (the game does not allow it).
-- list: ns.List() if already made (it reads the bags and mounts, so once
-- per update is enough).
-- The icon a bag macro wants: the question mark, so the button shows the
-- item it uses, or its own fixed icon while there is nothing to use (the
-- question mark would just stay a question mark).
function ns.IconFor(macro, body)
    if macro.icon and type(body) == "string" and not body:find("^#showtooltip") then return macro.icon end
    return ICON
end

function ns.UpdateItemMacros(list)
    if InCombatLockdown() or not ns.db then return end
    for _, macro in ipairs(list or ns.List()) do
        if macro.Body then
            local ok, index = pcall(GetMacroIndexByName, macro.name)
            if ok and type(index) == "number" and index > 0 then
                local okInfo, _, _, current = pcall(GetMacroInfo, index)
                if not ns.db.generalMade[macro.name] and okInfo and ns.LooksMade(current, true) then
                    ns.db.generalMade[macro.name] = true
                end
                if ns.db.generalMade[macro.name] then
                    local body = macro.body or macro.Body()
                    -- Macros made before 0.2.6 have a fixed icon (Eat & Drink kept
                    -- showing a turkey whatever it used): switch to the question
                    -- mark once, so the button shows the item.
                    local want = ns.IconFor(macro, body)
                    local kind = want == ICON and "dynamic" or "fixed"
                    local had = ns.db.iconSet[macro.name]
                    if had == true then had = "dynamic" end
                    local icon = had ~= kind and want or nil
                    if icon or not (okInfo and type(current) == "string" and Trim(current) == body) then
                        local okEdit, problem = pcall(EditMacro, index, nil, icon, body)
                        if okEdit and icon then ns.db.iconSet[macro.name] = kind end
                        ns.lastEdit = ns.lastEdit or {}
                        ns.lastEdit[macro.name] = okEdit and "edited" or ("refused: " .. tostring(problem))
                    end
                end
            end
        end
    end
end

-- Where the text this addon last gave a macro is kept: account-wide for
-- General macros, per character for character macros.
function ns.Written(macro)
    return macro.general and ns.db.written or ns.char.written
end

-- Brings the macros that do not follow the bags (Heal Me, Leave Group, the
-- emotes, the gear sets) up to date with this version of GamepadMacros, so
-- a change in a later version reaches macros added before it. Checked when
-- you log in. A macro is only rewritten while it still has exactly the text
-- this addon last gave it: if you have edited it, it is yours and left
-- alone. (Macros added before 0.3.1 have no record yet; one that already
-- matches is recorded now.) Returns the names updated.
function ns.UpdateFixedMacros(list)
    if InCombatLockdown() or not ns.db or not ns.char then return nil end
    local updated = {}
    for _, macro in ipairs(list or ns.List()) do
        local made = macro.general and ns.db.generalMade[macro.name] or (not macro.general and ns.char.made[macro.name])
        if not macro.Body and made then
            local okIndex, index = pcall(GetMacroIndexByName, macro.name)
            if okIndex and type(index) == "number" and index > 0 then
                local okInfo, _, _, current = pcall(GetMacroInfo, index)
                if okInfo and type(current) == "string" then
                    current = Trim(current)
                    local written = ns.Written(macro)
                    if current == macro.body then
                        written[macro.name] = macro.body
                    elseif written[macro.name] and current == Trim(written[macro.name]) then
                        if pcall(EditMacro, index, nil, nil, macro.body) then
                            written[macro.name] = macro.body
                            updated[#updated + 1] = macro.name
                        end
                    end
                end
            end
        end
    end
    return updated
end

-- At login: every macro this addon made, brought up to date, saying so
-- when one of the fixed ones changed. In combat it waits until afterwards.
function ns.UpdateAllMacros()
    if InCombatLockdown() then
        ns.updatePending = true
        return
    end
    ns.updatePending = nil
    local list = ns.List()
    ns.UpdateItemMacros(list)
    local updated = ns.UpdateFixedMacros(list)
    if updated and #updated > 0 then
        ns.Print(("Brought %d of your macros up to date: %s."):format(#updated, table.concat(updated, ", ")))
    end
end

-- MacroKit 0.6.0 to 0.6.2 carried these macros. Ones it added are taken
-- over, so this addon keeps the quest item up to date and can remove them.
local function AdoptFromMacroKit()
    local old = MacroKitDB and MacroKitDB.generalMade
    if type(old) ~= "table" then return end
    for _, macro in ipairs(ns.List()) do
        if old[macro.name] then
            ns.db.generalMade[macro.name] = true
            old[macro.name] = nil
        end
    end
end

SLASH_GAMEPADMACROS1 = "/gamepadmacros"
SLASH_GAMEPADMACROS2 = "/gpm"
SlashCmdList.GAMEPADMACROS = function(msg)
    local command = (msg or ""):lower():match("^%s*(%S*)")
    if command == "" or command == "window" then
        ns.ToggleWindow()
    elseif command == "how" or command == "howto" then
        ns.ShowHowTo(ns.WindowShown() and GamepadMacrosWindow or nil)
    elseif command == "add" then
        ns.AddAll()
    elseif command == "remove" then
        ns.Remove()
    elseif command == "dim" then
        if ns.DimCommand then ns.DimCommand() end
    elseif command == "eat" then
        -- What Eat & Drink sees, for a bug report.
        local function Pct(kind)
            local value = ns.Share and ns.Share(kind)
            return value and ("%d%%"):format(value * 100) or "hidden from addons"
        end
        local food, drink = ns.FoodAndDrink()
        ns.Print(("Eat & Drink: health %s, mana %s; has mana %s; heals itself %s; first %s; showing %s; food %s, drink %s.")
            :format(Pct("health"), Pct("mana"), tostring(ns.UsesMana()), tostring(ns.HealsSelf()), ns.EatFirst(),
                tostring(ns.eatStep), tostring(food), tostring(drink)))
    elseif command == "debug" then
        local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version") or "?"
        local okCount, account, perCharacter = pcall(GetNumMacros)
        ns.Print(("version %s; macros used: %s General, %s character; controller used this session: %s.")
            :format(tostring(version), okCount and tostring(account) or "?", okCount and tostring(perCharacter) or "?",
                tostring(ns.controllerUsed or false)))
        if ns.char and ns.char.fishError then ns.Print("Last time Fishing failed, the game said: " .. ns.char.fishError) end
        -- What the game reports for each macro that follows the bags.
        ns.UpdateItemMacros()
        local food, drink = ns.FoodAndDrink()
        ns.Print(("Eat & Drink is on the %s step. Plain food %s, plain drink %s."):format(ns.eatStep, tostring(food), tostring(drink)))
        for _, id in ipairs({ food, drink }) do
            local ok, name, spellID = pcall(C_Item.GetItemSpell, id)
            if ok then ns.Print(("  item %d uses spell %s %s"):format(id, tostring(name), tostring(spellID))) end
        end
        for _, macro in ipairs(ns.List()) do
            if macro.Body then
                local okIndex, index = pcall(GetMacroIndexByName, macro.name)
                local current
                if okIndex and type(index) == "number" and index > 0 then
                    current = select(3, GetMacroInfo(index))
                end
                ns.Print(("%s: index %s, made %s, our shape %s, last edit %s"):format(macro.name, tostring(index),
                    tostring(ns.db.generalMade[macro.name] or false), tostring(ns.LooksMade(current)),
                    tostring(ns.lastEdit and ns.lastEdit[macro.name] or "none")))
                ns.Print("  now: " .. (current and ("%q"):format(current) or "none"))
                ns.Print("  wanted: " .. ("%q"):format(macro.Body()))
            end
        end
    elseif command == "button" then
        ns.db.minimapButton = not ns.db.minimapButton
        ns.UpdateMinimapButton()
        ns.Print("Minimap button " .. (ns.db.minimapButton and "on (it shows once you use a controller)." or "off. Type /gpm button to bring it back."))
    else
        ns.Print("/gpm - open the GamepadMacros window")
        ns.Print("/gpm add - add every gamepad macro you are missing")
        ns.Print("/gpm remove - delete the macros GamepadMacros added")
        ns.Print("/gpm dim - gray out bag macros with nothing to use in your bags (food, potions, bandage, healthstone, quest item), on or off (also in Options)")
        ns.Print("/gpm button - minimap button on or off")
        ns.Print("/gpm debug - version and what the bag macros use, for a bug report (github.com/bizzal70/GamepadMacros/issues)")
    end
end

-- Key bindings (Bindings.xml), under Options > Keybindings > AddOns.
BINDING_HEADER_GAMEPADMACROS = "GamepadMacros"
BINDING_NAME_GAMEPADMACROS_WINDOW = "Open the GamepadMacros window"
function GamepadMacros_ToggleWindow() ns.ToggleWindow() end

-- Entry in the minimap's addon list.
function GamepadMacros_OnAddonCompartmentClick()
    ns.ToggleWindow()
end

-- Eat & Drink's steps follow what you do: finishing a cast, buffs coming and
-- going, moving, and going into combat.
local eater = CreateFrame("Frame")
eater:SetScript("OnEvent", function(_, event, a, b, c)
    if not ns.db then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        ns.Try("OnPlayerCast", ns.OnPlayerCast, c)
    elseif event == "UNIT_AURA" then
        ns.Try("OnPlayerAura", ns.OnPlayerAura, b)
    elseif event == "UNIT_HEALTH" or event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXHEALTH" or event == "UNIT_MAXPOWER" then
        ns.Try("OnBarsChanged", ns.OnBarsChanged)
    else
        -- PLAYER_STARTED_MOVING, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED
        ns.Try("ResetEat", ns.ResetEat)
    end
end)

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")

-- After bags, quests or items change: the macros that follow the bags.
local function BringUpToDate()
    ns.Try("TrackGear", ns.TrackGear)
    if ns.updatePending then ns.UpdateAllMacros() else ns.UpdateItemMacros() end
    ns.RefreshWindow()
end

ns.BringUpToDate = BringUpToDate

-- Bags, gear, quests and spells change in bursts (a loot, a gear swap, a
-- form change): the macros are brought up to date once, a moment later.
-- all: the fixed macros too (a spell learned).
local updateQueued = false
local function QueueUpdate(all)
    if all then ns.updatePending = true end
    if not (C_Timer and C_Timer.After) then BringUpToDate() return end
    if updateQueued then return end
    updateQueued = true
    C_Timer.After(0.3, function()
        updateQueued = false
        BringUpToDate()
    end)
end

frame:SetScript("OnEvent", function(self, event, arg)
    if event == "ADDON_LOADED" then
        if arg ~= addonName then return end
        if GamepadMacrosDB == nil then GamepadMacrosDB = { howToDue = true } end    -- "How to use", once (HowTo.lua)
        for key, value in pairs(accountDefaults) do
            if GamepadMacrosDB[key] == nil then GamepadMacrosDB[key] = type(value) == "table" and {} or value end
        end
        ns.db = GamepadMacrosDB
        -- The input last used on this computer: a handheld keeps its
        -- minimap button after a /reload (the game doesn't say at login).
        if ns.db.lastPad then ns.controllerUsed = true end
        GamepadMacrosCharDB = GamepadMacrosCharDB or {}
        for key, value in pairs(charDefaults) do
            if GamepadMacrosCharDB[key] == nil then GamepadMacrosCharDB[key] = type(value) == "table" and {} or value end
        end
        ns.char = GamepadMacrosCharDB
        self:UnregisterEvent("ADDON_LOADED")
        -- Registering an event this client does not have throws, hence pcall.
        for _, name in ipairs({ "PLAYER_LOGIN", "GAME_PAD_ACTIVE_CHANGED", "BAG_UPDATE_DELAYED", "QUEST_ACCEPTED",
                "QUEST_REMOVED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "UPDATE_MACROS", "SPELLS_CHANGED",
                "GET_ITEM_INFO_RECEIVED", "NEW_MOUNT_ADDED", "COMPANION_LEARNED", "PLAYER_EQUIPMENT_CHANGED" }) do
            pcall(self.RegisterEvent, self, name)
        end
        pcall(eater.RegisterUnitEvent, eater, "UNIT_SPELLCAST_SUCCEEDED", "player")
        pcall(eater.RegisterUnitEvent, eater, "UNIT_AURA", "player")
        pcall(eater.RegisterEvent, eater, "PLAYER_STARTED_MOVING")
        pcall(eater.RegisterEvent, eater, "PLAYER_REGEN_DISABLED")
        pcall(eater.RegisterEvent, eater, "PLAYER_REGEN_ENABLED")
        for _, name in ipairs({ "UNIT_HEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXHEALTH", "UNIT_MAXPOWER" }) do
            pcall(eater.RegisterUnitEvent, eater, name, "player")
        end
        ns.UpdateMinimapButton()
    elseif event == "PLAYER_LOGIN" then
        AdoptFromMacroKit()
        ns.Try("RemoveRetired", ns.RemoveRetired)
        ns.Try("TrackGear", ns.TrackGear)
        ns.UpdateAllMacros()
        if not ns.db.welcomed then
            ns.db.welcomed = true
            ns.Print("Ready-made macros for playing with a controller: heal, potion, food, quest item and more. "
                .. "/gpm opens the window; the minimap button shows once you use a controller.")
        end
    elseif event == "GAME_PAD_ACTIVE_CHANGED" then
        -- The first controller button or stick: the minimap button shows
        -- for the rest of the session.
        if ns.db then ns.db.lastPad = arg and true or false end
        if arg and not ns.controllerUsed then
            ns.controllerUsed = true
            ns.UpdateMinimapButton()
        end
    elseif event == "SPELLS_CHANGED" then
        -- A new rank or a better spell learned: Heal Me, Heal Nearest and
        -- Buff Nearest move up to it.
        if ns.db and ns.char and not InCombatLockdown() then QueueUpdate(true) else ns.RefreshWindow() end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "UPDATE_MACROS" then
        ns.RefreshWindow()
    else
        -- Bags, quests, combat over, or an item's details arriving: the
        -- items the macros use may have changed.
        if event == "GET_ITEM_INFO_RECEIVED" then
            -- Only items this addon asked for; many arrive together (first
            -- login, first bag opening), so one update for the lot.
            if not ns.ItemRequested(arg) then return end
            ns.BagsChanged(true)
        elseif event == "BAG_UPDATE_DELAYED" then
            -- The bags are only read again if they hold different kinds
            -- of item (not on every arrow or drink).
            ns.BagsChanged()
        end
        QueueUpdate()
    end
end)
