local addonName, ns = ...

-- Greys out an action button while the macro on it has nothing to do (0.13.0).
-- When there is nothing to use, this addon writes a stand-in macro text
-- that only prints a line (Eat & Drink, Potion or Quest Item with none in
-- your bags).
-- A button holding such a macro is shown grey and faded until the macro
-- has something to cast again. Only the icon is changed (allowed in a
-- fight); the button still works and still says why when pressed.
-- In Forever a macro button's action id is not the macro's index, so the
-- macro is found by the button's text (its name).

local IDLE = '^/run print%("GamepadMacros: no '   -- this addon's stand-in texts
local ALPHA = 0.45
local BARS = {
    "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton",
    "MultiBarRightButton", "MultiBarLeftButton",
    "MultiBar5Button", "MultiBar6Button", "MultiBar7Button",
}

local buttons, seen, dimmed = {}, {}, {}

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

-- Whether the action in a slot is one of this addon's macros with nothing to do.
function ns.IdleSlot(slot)
    if not slot or not GetActionInfo then return false end
    local ok, kind = pcall(GetActionInfo, slot)
    if not ok or Plain(kind) ~= "macro" then return false end
    local okName, name = pcall(GetActionText, slot)
    name = okName and Plain(name)
    if type(name) ~= "string" or name == "" then return false end
    local okIndex, index = pcall(GetMacroIndexByName, name)
    if not okIndex or type(index) ~= "number" or index == 0 then return false end
    local okInfo, _, _, body = pcall(GetMacroInfo, index)
    body = okInfo and Plain(body)
    return type(body) == "string" and body:find(IDLE) ~= nil
end

local function Apply(entry)
    local idle = On() and ns.IdleSlot(SlotOf(entry.button))
    if idle then
        dimmed[entry.button] = true
        entry.icon:SetDesaturated(true)
        entry.icon:SetAlpha(ALPHA)
    elseif dimmed[entry.button] then
        dimmed[entry.button] = nil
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
                local ok, isButton = pcall(function()
                    return (frame:IsObjectType("CheckButton") or frame:IsObjectType("Button")) and SlotOf(frame) ~= nil
                end)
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
    for _, entry in ipairs(buttons) do pcall(Apply, entry) end
end
local function Soon()
    if pending then return end
    pending = true
    local function Run() pending = false; ns.RefreshDim() end
    if C_Timer then C_Timer.After(0.2, Run) else Run() end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        for _, name in ipairs({ "UPDATE_MACROS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED",
                "UPDATE_BONUS_ACTIONBAR", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }) do
            pcall(self.RegisterEvent, self, name)
        end
        pcall(Find)
        Soon()
        -- The controller layout makes its buttons a little later.
        if C_Timer then C_Timer.After(3, function() pcall(Find); ns.RefreshDim() end) end
        return
    end
    if event == "PLAYER_ENTERING_WORLD" then pcall(Find) end
    Soon()
end)

function ns.DimCommand()
    if not ns.db then return end
    ns.db.dimIdle = not On()
    ns.RefreshDim()
    ns.Print(On() and "Buttons whose macro has nothing to use (no food, potion or quest item) are greyed out."
        or "Buttons whose macro has nothing to use are no longer greyed out.")
end
