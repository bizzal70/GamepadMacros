local addonName, ns = ...

-- "Set button": choose a macro, press the button you want it on, and it is
-- there. For the controller layout of Forever's action bars.
--
-- That layout has four bars of eight buttons: the D-pad and the four round
-- buttons, alone, with the left trigger held, with the right, or with both.
-- Alone, the round buttons are the game's own (use, jump and so on), so
-- nothing can go there.
--
-- While the page is open its catcher gets each press before anything else
-- does, so nothing is cast. Alone, A takes the first free button and B, let
-- through, cancels. Everything about the game's bars is only read;
-- the macro is put there with PlaceAction, as dragging does.

local S = {}
ns.SetButton = S

-- In the order the game numbers a bar's buttons.
local PLACES = { "PADDLEFT", "PADDUP", "PADDRIGHT", "PADDDOWN", "PAD3", "PAD4", "PAD2", "PAD1" }
local FACE = { PAD1 = "A", PAD2 = "B", PAD3 = "X", PAD4 = "Y" }
local WAYS = { PADDLEFT = "D-pad left", PADDUP = "D-pad up", PADDRIGHT = "D-pad right", PADDDOWN = "D-pad down" }
local BARS = { "topBar", "leftBar", "rightBar", "bottomBar" }
local HOLD = { topBar = {}, leftBar = { "LT" }, rightBar = { "RT" }, bottomBar = { "LT", "RT" } }
local TRIGGER = { LT = "PADLTRIGGER", RT = "PADRTRIGGER" }

local function PageUnit()
    local bar = GamepadMainActionBarFrame
    local unit = bar and bar.PageUnit
    return unit and type(unit.actionBars) == "table" and unit or nil
end

function S.Ready()
    return ns.PadHints.PadUI() and PageUnit() ~= nil and true or false
end

-- The place (1 to 8) a controller button has on a bar. The game lets the
-- buttons be swapped, so it is asked first.
local function PlaceOf(key)
    for place = 1, 8 do
        local ok, set = pcall(function() return GetBindingKey and GetBindingKey("GAMEPADACTIONBUTTON" .. place) end)
        if ok and set == key then return place end
    end
    for place, usual in ipairs(PLACES) do if usual == key then return place end end
end

local function KeyOf(place)
    local ok, set = pcall(function() return GetBindingKey and GetBindingKey("GAMEPADACTIONBUTTON" .. place) end)
    return ok and type(set) == "string" and (FACE[set] or WAYS[set]) and set or PLACES[place]
end

-- "LT + A", with the controller's pictures (size) or in words (no size).
function S.Words(barName, place, size)
    local H, parts = ns.PadHints, {}
    for _, hold in ipairs(HOLD[barName]) do
        parts[#parts + 1] = size and H.Fill("{" .. hold .. "}", size) or H.Name(hold)
    end
    local key = KeyOf(place)
    local atlas = size and H.Atlas(key)
    if atlas then
        -- The D-pad's four pictures look much the same when small: say which.
        parts[#parts + 1] = ("|A:%s:%d:%d:0:0|a"):format(atlas, size, size) .. (WAYS[key] and (" " .. WAYS[key]:match("%a+$")) or "")
    else
        parts[#parts + 1] = FACE[key] and H.Name(FACE[key]) or WAYS[key]
    end
    return table.concat(parts, " + ")
end

-- The action slot of a place on a bar as it is now (page, and a stance's own
-- bar in its place); nil where nothing can go.
local function SlotAt(barName, place)
    local unit = PageUnit()
    local bar = unit and unit.actionBars[barName]
    if not bar then return nil end
    local stance = unit.actionBars.stanceBar
    if stance then
        local ok, over = pcall(function() return stance:IsBarActivelyOverridingActionBar(bar) end)
        if ok and over then bar = stance end
    end
    local ok, slot = pcall(function() return bar.actionButtons[place]:GetID() end)
    if not ok or type(slot) ~= "number" or slot < 1 then return nil end
    if C_GamepadUI and C_GamepadUI.IsValidGamepadActionStorageSlotIndex then
        local okValid, valid = pcall(C_GamepadUI.IsValidGamepadActionStorageSlotIndex, slot)
        if okValid and not valid then return nil end
    end
    return slot
end
S.SlotAt = SlotAt

function S.Page()
    local unit = PageUnit()
    local ok, page = pcall(function() return unit:GetCurrentPage() end)
    return ok and type(page) == "number" and page or 1
end

-- What is in a slot: nil for nothing, else its name; and if it is a macro.
local function InSlot(slot)
    local ok, kind, id = pcall(GetActionInfo, slot)
    if not ok or not kind then return nil end
    if kind == "macro" then
        local okText, text = pcall(GetActionText, slot)
        if okText and type(text) == "string" and text ~= "" then return text, true end
        local okInfo, name = pcall(GetMacroInfo, id)
        return okInfo and type(name) == "string" and name or "a macro", true
    end
    local okName, name = pcall(function()
        if kind == "spell" then return C_Spell.GetSpellName(id) end
        if kind == "item" then return (C_Item.GetItemInfo(id)) end
    end)
    return okName and type(name) == "string" and name ~= "" and name or "something else", false
end

-- The buttons a macro is on now: a list of { bar, place, slot }.
function S.Where(name)
    local found = {}
    if not S.Ready() then return found end
    for _, barName in ipairs(BARS) do
        for place = 1, 8 do
            local slot = SlotAt(barName, place)
            if slot then
                local there, macro = InSlot(slot)
                if macro and there == name then found[#found + 1] = { barName, place, slot } end
            end
        end
    end
    return found
end

-- Every macro on the controller's bars -> its first button ("LT + A").
function S.Map(size)
    local map = {}
    if not S.Ready() then return map end
    for _, barName in ipairs(BARS) do
        for place = 1, 8 do
            local slot = SlotAt(barName, place)
            if slot then
                local there, macro = InSlot(slot)
                if macro and not map[there] then map[there] = S.Words(barName, place, size) end
            end
        end
    end
    return map
end

-- "LT + A" for the list and the details, nil when it's on none of them.
function S.On(name, size)
    local at = S.Where(name)[1]
    return at and S.Words(at[1], at[2], size) or nil
end

local function Holding(which)
    if not (C_GamePad and C_GamePad.GetDeviceMappedState) then return false end
    local ok, held = pcall(function()
        local state = C_GamePad.GetDeviceMappedState()
        for i, down in ipairs(state and state.buttons or {}) do
            if down and C_GamePad.ButtonIndexToBinding(i - 1) == TRIGGER[which] then return true end
        end
        return false
    end)
    return ok and held or false
end

local function BarHeld()
    local left, right = Holding("LT"), Holding("RT")
    return left and right and "bottomBar" or left and "leftBar" or right and "rightBar" or "topBar"
end

---------------------------------------------------------------------------
-- The page
---------------------------------------------------------------------------

local page, macroName, asked, closing

local function Say(words, r, g, b)
    page.answer:SetText(words)
    page.answer:SetTextColor(r or 1, g or 0.92, b or 0.78)
end

local function Shut() if page then page:Hide() end end
S.Close = Shut

local function Finish(words)
    ns.Print(words)
    ns.RefreshWindow()
end

-- Puts the macro in a slot. Returns whether it is there afterwards.
local function Put(slot)
    pcall(ClearCursor)
    pcall(PickupMacro, macroName)
    pcall(PlaceAction, slot)
    pcall(ClearCursor)
    local there, macro = InSlot(slot)
    return macro and there == macroName
end

-- Takes the macro off where it was, so it has one button. On the usual bars
-- that is all three pages; a stance's own bar is a set of its own, so a
-- macro there and one on the usual bars leave each other alone.
-- Returns the names of the buttons cleared.
local function ClearOld(new)
    local first, last
    local ok, start = pcall(function() return C_GamepadUI.GetFirstGamepadActionStorageSlotIndex() end)
    if ok and type(start) == "number" and new >= start and new < start + 84 then
        first, last = start, start + 83   -- three pages of 28
    else
        local okStance, stance = pcall(function() return C_GamepadUI.GetFirstGamepadActionBarStorageSlotIndexForActiveStance() end)
        if okStance and type(stance) == "number" and new >= stance and new < stance + 8 then first, last = stance, stance + 7 end
    end
    if not first then return {} end
    local names, known = {}, {}
    for _, at in ipairs(S.Where(macroName)) do known[at[3]] = S.Words(at[1], at[2]) end
    for slot = first, last do
        local there, macro = InSlot(slot)
        if slot ~= new and macro and there == macroName then
            pcall(ClearCursor)
            pcall(PickupAction, slot)
            pcall(ClearCursor)
            if not InSlot(slot) then
                names[#names + 1] = known[slot] or ("page " .. (math.floor((slot - start) / 28) + 1))
            end
        end
    end
    return names
end

-- One press: a bar and a place on it.
function S.Press(barName, place)
    if closing or not (page and page:IsShown()) then return end
    local where = S.Words(barName, place, 22)
    local slot = SlotAt(barName, place)
    if not slot then
        asked = nil
        Say(where .. " is the game's own. Hold " .. ns.PadHints.Fill("{LT}, {RT}", 22) .. " or both with it.", 1, 0.6, 0.4)
        return
    end
    local there, macro = InSlot(slot)
    if macro and there == macroName then
        asked = nil
        Say(macroName .. " is already on " .. where .. ".")
        return
    end
    if there and asked ~= slot then
        asked = slot
        Say(where .. " has " .. there .. ". Press it again to put " .. macroName .. " there instead, or press another button.", 1, 0.82, 0.2)
        return
    end
    asked = nil
    if not Put(slot) then
        Say("The game didn't let it go on " .. where .. ". Try another button.", 1, 0.6, 0.4)
        return
    end
    local words = S.Words(barName, place)
    local old = ClearOld(slot)
    Say(macroName .. " is on " .. where .. ".", 0.45, 0.95, 0.5)
    Finish(macroName .. " is on " .. words .. " now" .. (there and (", in place of " .. there) or "") .. "."
        .. (#old > 0 and (" Cleared its old place: " .. table.concat(old, " and ") .. ".") or ""))
    -- Long enough to read, then back to the list. Presses meanwhile do nothing.
    closing = true
    local function Done() closing = nil; Shut() end
    if C_Timer and C_Timer.After then C_Timer.After(1.2, Done) else Done() end
end

-- The first empty button, without choosing.
local function FirstFree()
    if closing then return end
    for _, barName in ipairs(BARS) do
        for place = 1, 8 do
            local slot = SlotAt(barName, place)
            if slot and not InSlot(slot) then S.Press(barName, place) return end
        end
    end
    Say("Every button has something. Press the one to replace.", 1, 0.6, 0.4)
end

-- A press on the controller. Returns whether the game may have it too.
local function Caught(_, key)
    if InCombatLockdown() then return true end
    local place = PlaceOf(key)
    if not place then return true end
    local bar = BarHeld()
    -- Alone, A takes the first free button and B cancels.
    if bar == "topBar" and key == "PAD2" and not closing then return true end
    if bar == "topBar" and key == "PAD1" then ns.Try("first free button", FirstFree) return false end
    ns.Try("set button", S.Press, bar, place)
    return false
end
S.Caught = Caught

function S.Build(window)
    local L = ns.Look
    page = L.Cover(window, "")
    page.done:SetLabel("Cancel")
    page.free = L.Button(page, "First free button", FirstFree, "go", 150, 30)
    page.free:SetPoint("RIGHT", page.done, "LEFT", -10, 0)
    page.big = L.Text(page, "GameFontNormalLarge", "LEFT", true)
    page.big:SetPoint("TOPLEFT", 16, -52)
    page.big:SetPoint("RIGHT", -16, 0)
    page.how = L.Text(page, "GameFontHighlight", "LEFT", true)
    page.how:SetPoint("TOPLEFT", page.big, "BOTTOMLEFT", 0, -14)
    page.how:SetPoint("RIGHT", -16, 0)
    page.how:SetSpacing(4)
    page.answer = L.Text(page, "GameFontNormalLarge", "LEFT", true)
    page.answer:SetPoint("TOPLEFT", page.how, "BOTTOMLEFT", 0, -22)
    page.answer:SetPoint("RIGHT", -16, 0)

    -- Hidden with the page, so it can't hold a button it shouldn't.
    local catcher = CreateFrame("Frame", nil, page)
    catcher:SetAllPoints()
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:EnableMouse(false)
    catcher:SetScript("OnGamePadButtonDown", Caught)
    if catcher.EnableGamePadButton then catcher:EnableGamePadButton(true) end
    catcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    catcher:SetScript("OnEvent", Shut)
    page.catcher = catcher
    page:SetScript("OnHide", function() asked, closing = nil, nil end)
    S.page = page
end

function S.Shown() return page ~= nil and page:IsShown() and true or false end

function S.Open(name)
    if InCombatLockdown() then ns.Print("Action bars can't be changed in a fight.") return end
    if not (page and ns.Exists(name)) then return end
    if S.Page() > 3 then ns.Print("Not while the controller's bars are for something else. Try again after.") return end
    macroName, asked, closing = name, nil, nil
    local H = ns.PadHints
    local on = S.On(name, 22)
    page.title:SetText("Set button")
    page.big:SetText("Press the button you want for " .. name .. ".")
    page.how:SetText(H.Fill("Use a D-pad direction, or hold {LT}, {RT} or both and press any of the eight.", 22)
        .. "\n" .. (S.Page() > 1 and ("It goes on page " .. S.Page() .. " of your bars. ") or "")
        .. "Nothing is cast while this page is open.")
    Say(on and ("It's on " .. on .. " now. A new button clears that one.") or "")
    page:Show()
end
