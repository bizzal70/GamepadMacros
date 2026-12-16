local addonName, ns = ...

-- Greys out an action button while the macro on it has nothing to do (0.13.0).
-- When there is nothing to use, this addon writes a stand-in macro text
-- that only prints a line (a bag macro with nothing for it in your bags:
-- Eat & Drink, Potion, Mana Potion, Bandage, Healthstone, Quest Item).
-- A button holding such a macro is shown grey and faded until the macro
-- has something to cast again. Only the icon is changed (allowed in a
-- fight); the button still works and still says why when pressed.
-- In Forever a macro button's action id is not the macro's index, so the
-- macro is found by the button's text (its name).
--
-- 0.14.0, for a handheld's frame rate: the names of this addon's macros that
-- have nothing to do are read once per macro change (UPDATE_MACROS), so a
-- button redraw is one table lookup, and none at all while no macro is idle.
-- Buttons are looked for at login, 3 seconds later, the first loading
-- screen and when the controller turns on or off (its round buttons), not
-- on every loading screen.
-- MacroKit has the same file: each addon marks the buttons it greyed
-- (BizzalDimOwners[button] = its name) and only lights up its own, so one addon
-- never undoes the other's grey.

local IDLE = '^/run print%("GamepadMacros: no '   -- this addon's stand-in texts
local ALPHA = 0.45
-- Kept beside the buttons, not on them: writing to the game's own button
-- tables from an addon is how taint starts. Shared by both addons, weak so
-- a gone button is forgotten.
local OWNERS = type(BizzalDimOwners) == "table" and BizzalDimOwners or setmetatable({}, { __mode = "k" })
BizzalDimOwners = OWNERS
local BARS = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton",
    "MultiBar5Button", "MultiBar6Button", "MultiBar7Button",
}

local buttons, seen = {}, {}
local idleNames, anyIdle = {}, false   -- this addon's macros with nothing to do, by name
local macrosChanged = true             -- read the macros again before the next refresh

local function Plain(value)
    if value == nil or (issecretvalue and issecretvalue(value)) then return nil end
    return value
end

local function On() return not (ns.db and ns.db.dimIdle == false) end

local function SlotOf(button)
    local slot = rawget(button, "action")
    if slot == nil and button.GetAttribute then
        local ok, value = pcall(button.GetAttribute, button, "action")
        if ok then slot = value end
    end
    slot = Plain(slot)
    return type(slot) == "number" and slot ~= 0 and slot or nil
end

-- Reads every macro once: which of this addon's have only a stand-in text.
local function ReadMacros()
    macrosChanged = false
    local names, any = {}, false
    if type(GetMacroInfo) == "function" then
        local last = (MAX_ACCOUNT_MACROS or 120) + (MAX_CHARACTER_MACROS or 18)
        for index = 1, last do
            local ok, name, _, body = pcall(GetMacroInfo, index)
            name, body = ok and Plain(name), ok and Plain(body)
            if type(name) == "string" and type(body) == "string" and body:find(IDLE) then
                names[name] = true
                any = true
            end
        end
    end
    idleNames, anyIdle = names, any
end

-- Whether the action in a slot is one of this addon's macros with nothing to do.
function ns.IdleSlot(slot)
    if macrosChanged then ReadMacros() end
    if not anyIdle or not slot or not GetActionInfo then return false end
    local ok, kind = pcall(GetActionInfo, slot)
    if not ok or Plain(kind) ~= "macro" then return false end
    local okName, name = pcall(GetActionText, slot)
    name = okName and Plain(name)
    return type(name) == "string" and idleNames[name] == true
end

local function Apply(entry)
    if macrosChanged then ReadMacros() end
    local button = entry.button
    local mine = OWNERS[button] == addonName
    -- Nothing idle and nothing of ours to light up: no work at all.
    if not anyIdle and not mine then return end
    if On() and ns.IdleSlot(SlotOf(button)) then
        OWNERS[button] = addonName
        entry.icon:SetDesaturated(true)
        entry.icon:SetAlpha(ALPHA)
    elseif mine then
        -- Only a button this addon greyed, and still holds: another addon's
        -- grey on it is that addon's to undo.
        OWNERS[button] = nil
        entry.icon:SetDesaturated(false)
        entry.icon:SetAlpha(1)
    end
end

local function Add(button, icon)
    if seen[button] or not (icon and icon.SetDesaturated) then return end
    seen[button] = true
    local entry = { button = button, icon = icon }
    buttons[#buttons + 1] = entry
    -- The game redraws a button's icon when its action changes: dim it again.
    for _, method in ipairs({ "Update", "UpdateUsable" }) do
        if type(button[method]) == "function" then
            pcall(hooksecurefunc, button, method, function() pcall(Apply, entry) end)
        end
    end
end

-- Any frame that is a button with an action slot (made once, not per frame).
local function IsActionButton(frame)
    return (frame:IsObjectType("CheckButton") or frame:IsObjectType("Button")) and SlotOf(frame) ~= nil
end

local function Find()
    for _, bar in ipairs(BARS) do
        for index = 1, 12 do
            local button = _G[bar .. index]
            if button then Add(button, button.icon or _G[bar .. index .. "Icon"]) end
        end
    end
    -- Other action buttons too: the controller layout's round buttons and
    -- other bar addons'.
    if EnumerateFrames then
        local frame = EnumerateFrames()
        while frame do
            if not seen[frame] then
                local ok, isButton = pcall(IsActionButton, frame)
                if ok and isButton then
                    local name = frame.GetName and frame:GetName()
                    Add(frame, frame.icon or frame.Icon or (name and _G[name .. "Icon"]) or nil)
                end
            end
            frame = EnumerateFrames(frame)
        end
    end
end

local pending = false
function ns.RefreshDim()
    if macrosChanged then ReadMacros() end
    for _, entry in ipairs(buttons) do pcall(Apply, entry) end
end
local function Soon()
    if pending then return end
    pending = true
    local function Run() pending = false; ns.RefreshDim() end
    if C_Timer then C_Timer.After(0.2, Run) else Run() end
end
local function FindAndRefresh() pcall(Find); ns.RefreshDim() end

local firstWorld = true
-- Controller on and controller off are each looked through once a
-- session: the round buttons are made once and kept. Looking through every
-- frame on each switch (trackpad or screen to sticks and back on a
-- handheld) stalled the game about 50 ms a time, twice (LagCheck, Legion
-- Go, 2026-12-14).
local padLooked = {}
local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event, arg)
    if event == "PLAYER_LOGIN" then
        for _, name in ipairs({ "UPDATE_MACROS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
                "UPDATE_BONUS_ACTIONBAR", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
                "GAME_PAD_ACTIVE_CHANGED" }) do
            pcall(self.RegisterEvent, self, name)
        end
        pcall(Find)
        Soon()
        -- The controller layout makes its buttons a little later.
        if C_Timer then C_Timer.After(3, FindAndRefresh) end
        return
    end
    if event == "UPDATE_MACROS" then
        macrosChanged = true
    elseif event == "GAME_PAD_ACTIVE_CHANGED" then
        -- The controller layout's round buttons come and go with the controller.
        local state = arg and true or false
        if not padLooked[state] then
            padLooked[state] = true
            pcall(Find)
            if C_Timer then C_Timer.After(1, FindAndRefresh) end
        end
    elseif event == "PLAYER_ENTERING_WORLD" and firstWorld then
        firstWorld = false
        pcall(Find)
    end
    Soon()
end)

function ns.DimCommand()
    if not ns.db then return end
    ns.db.dimIdle = not On()
    ns.RefreshDim()
    ns.Print(On() and "Bag macros with nothing to use in your bags (food, potions, bandage, healthstone, quest item) are greyed out."
        or "Bag macros with nothing to use are no longer greyed out.")
end
