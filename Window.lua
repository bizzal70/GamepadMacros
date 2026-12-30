local addonName, ns = ...

-- A button on the game's Settings page that closes the Settings window and
-- then does `after`. It presses the Settings window's own Close button as a
-- secure click, so the close is the player's own, as if they had pressed it.
-- Closing it from addon code (HideUIPanel) can leave the controller stuck.
local function CloseSettingsThen(button, after)
    button:RegisterForClicks("AnyUp", "AnyDown")
    local function Arm()
        if InCombatLockdown and InCombatLockdown() then return end
        local close = SettingsPanel and SettingsPanel.CloseButton
        button:SetAttribute("type", close and "click" or nil)
        button:SetAttribute("clickbutton", close)
    end
    Arm()
    button:HookScript("OnShow", Arm)
    local last = -1
    button:SetScript("PostClick", function(...)
        local now = GetTime and GetTime() or 0
        if now - last < 0.3 then return end
        last = now
        after(...)
    end)
end

-- The Gamepad macros window (built from Look.lua, shared with MacroKit).
--
--   Title bar   what the pack is for, and Options.
--   Counts      ready to add, in your macros, on your bars, waiting, and how
--               full the account's General macro slots are.
--   List        the macros under their headings (Healing and help, From your
--               bags, Travel and fishing, Gear and group, Say and show),
--               each with its own Add or To bar button.
--   Details     the chosen macro (or the one under the mouse or the
--               controller's cursor): what it does, its text as it is now,
--               and its buttons.
--   Bottom      Add all (the controller's Y), Remove GamepadMacros' macros.

local L = ns.Look
local ACCENT = { 0.45, 0.74, 1.00 }

local window, list, details, options, optionsButton
local addAllButton, removeButton
local ticks = {}
local chosen, hovered
local removeArmed, removeOneArmed = false, nil
local shownMacros = {}
local onPad = {}   -- macro name -> its controller button, "LT + A" (SetButton.lua)

local function Icon(macro)
    if macro.icon then return "Interface\\Icons\\" .. macro.icon end
    local spell = macro.spells and macro.spells[1]
    if spell and C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, spell)
        if ok and icon then return icon end
        -- A client in another language doesn't know the English name: by ID.
        local id = ns.SpellID and ns.SpellID(spell)
        if id then
            local okID, iconByID = pcall(C_Spell.GetSpellTexture, id)
            if okID and iconByID then return iconByID end
        end
    end
    return L.QUESTION_MARK
end

local function PickUp(macro)
    if not macro or not ns.Exists(macro.name) then return end
    pcall(PickupMacro, macro.name)
end

-- The macro as it really is in the macro list; what it would be if not added yet.
local function BodyOf(macro)
    local body = macro.Body and macro.Body() or macro.body
    local okIndex, index = pcall(GetMacroIndexByName, macro.name)
    if okIndex and type(index) == "number" and index > 0 then
        local okInfo, _, _, current = pcall(GetMacroInfo, index)
        if okInfo and type(current) == "string" then body = current:gsub("%s+$", "") end
    end
    return body
end

-- "ready", "adopt", "bars", "have" or "needs" (with what it waits on).
local function Where(macro, onBars)
    local status, missing = ns.Status(macro)
    if status == "have" then
        if ns.CanAdopt(macro) then return "adopt" end
        return onBars[macro.name] and "bars" or "have"
    end
    return status, missing
end

---------------------------------------------------------------------------
-- Details
---------------------------------------------------------------------------

local function ShowDetails(macro)
    if not details then return end
    if not macro then
        L.ShowDetails(details, { name = "Nothing to show", how = "" })
        return
    end
    local inCombat = InCombatLockdown()
    local onBars = ns.MacrosOnBars and ns.MacrosOnBars() or {}
    local where, missing = Where(macro, onBars)
    local info = { icon = Icon(macro), name = macro.name, how = ns.PadHints.Fill(macro.how or macro.desc or "", 18), body = BodyOf(macro) }
    local scope = macro.general and "Shared by all your characters (a General macro)." or "This character's own macro."
    if where == "ready" then
        info.status = L.Paint(L.GOLD, "Ready to add")
        info.first = { text = "Add", active = not inCombat, onClick = function() ns.AddOne(macro) end }
        info.note = scope
    elseif where == "adopt" then
        info.status = L.Paint(L.GOLD, "In your macros, not kept up to date")
        info.first = { text = "Keep updated", active = not inCombat, onClick = function() ns.Adopt(macro.name) end }
        info.note = "This looks like GamepadMacros' own, but it has no record of making it. Keep updated has it follow your bags again; leave it if you wrote it yourself."
    elseif where == "have" or where == "bars" then
        info.status = where == "bars" and L.Paint(L.BLUE, onPad[macro.name] and ("On " .. onPad[macro.name]) or "In your macros, on your bars") or L.Paint(L.GREEN, "In your macros")
        if ns.SetButton.Ready() then
            info.first = { text = "Set button", active = not inCombat, onClick = function() ns.SetButton.Open(macro.name) end }
            info.note = scope .. " Set button: press the button you want it on."
        elseif where == "bars" then
            info.first = { text = "Pick up", active = not inCombat, onClick = function() PickUp(macro) end }
            info.note = scope .. " Pick up puts it on your cursor, to move it to another button."
        else
            info.first = { text = "To bar", active = not inCombat, onClick = function() ns.ToBar(macro.name) end }
            info.note = scope .. " To bar puts it on the first empty button of your action bars."
        end
        if ns.Made(macro.name) then
            local armed = removeOneArmed == macro.name
            info.second = { text = armed and "Press again" or "Remove", active = not inCombat, onClick = function()
                if removeOneArmed == macro.name then
                    removeOneArmed = nil
                    ns.RemoveOne(macro.name)
                    return
                end
                removeOneArmed = macro.name
                ShowDetails(macro)
                if C_Timer and C_Timer.After then
                    C_Timer.After(4, function()
                        if removeOneArmed == macro.name then removeOneArmed = nil; ns.RefreshWindow() end
                    end)
                end
            end }
        end
    else
        info.status = L.Paint(L.GREY, "Needs " .. tostring(missing))
        info.grey = true
        info.note = "Shows up as ready once you have " .. tostring(missing) .. "."
    end
    L.ShowDetails(details, info)
end

local function Choose(name)
    chosen = name
    removeOneArmed = nil
    list:Mark(shownMacros[name])
    ShowDetails(shownMacros[name])
end

---------------------------------------------------------------------------
-- Drawing
---------------------------------------------------------------------------

local function RowHeight()
    return math.max(44, math.floor(L.FontSize("GameFontHighlight") * 3 + 8))
end

local function Fill(row, macro, onBars, inCombat)
    local where, missing = Where(macro, onBars)
    row.macro = macro
    row.icon:SetTexture(Icon(macro))
    row.icon:SetDesaturated(where == "needs")
    row.name:SetText(macro.name)
    local grey = where == "needs" and 0.65 or 1
    row.name:SetTextColor(grey, grey, grey)
    row.desc:SetText(macro.desc or "")
    row.tag:SetText("")
    row.mode = nil
    if where == "ready" then
        row.status:SetText("")
        row.add:SetLabel("Add")
        row.add:Show()
        row.add:SetActive(not inCombat)
    elseif where == "adopt" then
        row.status:SetText("")
        row.mode = "adopt"
        row.add:SetLabel("Keep updated")
        row.add:Show()
        row.add:SetActive(not inCombat)
    elseif where == "have" then
        row.status:SetText(L.Paint(L.GREEN, "In your macros"))
        row.mode = ns.SetButton.Ready() and "set" or "bar"
        row.add:SetLabel(row.mode == "set" and "Set button" or "To bar")
        row.add:Show()
        row.add:SetActive(not inCombat)
    elseif where == "bars" then
        row.status:SetText(L.Paint(L.BLUE, onPad[macro.name] and ("On " .. onPad[macro.name]) or "On your bars"))
        row.add:Hide()
    else
        row.status:SetText(L.Paint(L.GREY, "Needs " .. tostring(missing)))
        row.add:Hide()
    end
end

local function Refresh()
    if not window then return end
    local inCombat = InCombatLockdown()
    local macros = ns.List()
    local onBars = ns.MacrosOnBars and ns.MacrosOnBars() or {}
    local _, class = UnitClass("player")
    local className = UnitClass("player")
    onPad = ns.SetButton.Map(18)
    window.subtitle:SetText("One button each, for playing with a controller" .. (className and ("  |cff999999-|r  " .. className) or ""))

    -- Under their headings, in the pack's order.
    local byGroup, counts = {}, { ready = 0, have = 0, bars = 0, needs = 0 }
    local addable, made = 0, false
    for _, macro in ipairs(macros) do
        local key = macro.group or "say"
        byGroup[key] = byGroup[key] or {}
        table.insert(byGroup[key], macro)
        local where = Where(macro, onBars)
        if where == "ready" then counts.ready = counts.ready + 1; addable = addable + 1
        elseif where == "needs" then counts.needs = counts.needs + 1
        else
            counts.have = counts.have + 1
            if where == "bars" then counts.bars = counts.bars + 1 end
        end
        if ns.Made(macro.name) then made = true end
    end
    local entries = {}
    shownMacros = {}
    for _, group in ipairs(ns.GROUPS) do
        local members = byGroup[group.key]
        if members then
            entries[#entries + 1] = { head = group.title }
            for _, macro in ipairs(members) do
                entries[#entries + 1] = { item = macro }
                shownMacros[macro.name] = macro
            end
        end
    end
    local rows = list:Set(entries, function(row, macro) Fill(row, macro, onBars, inCombat) end)
    ns.rows = rows
    list.empty:SetShown(false)

    local okCount, used = pcall(GetNumMacros)
    L.SetStats(window, {
        { "ready to add", counts.ready, L.GOLD },
        { "in your macros", counts.have, L.GREEN },
        { "on your bars", counts.bars, L.BLUE },
        { "waiting", counts.needs, L.GREY },
    }, "General macros", okCount and tonumber(used) or 0, MAX_ACCOUNT_MACROS or 120)

    if inCombat then
        L.SetNotice(window, "In a fight: macros can't be added or changed until it's over.")
    else
        L.SetNotice(window, nil)
    end
    local width, height, scale = L.Layout(window, 420)
    list.frame:ClearAllPoints()
    list.frame:SetPoint("TOPLEFT", window.body, "TOPLEFT")
    list.frame:SetPoint("BOTTOMRIGHT", window.body, "BOTTOMRIGHT", -(L.DETAIL + L.GAP), 0)
    details:ClearAllPoints()
    details:SetPoint("TOPRIGHT", window.body, "TOPRIGHT")
    details:SetPoint("BOTTOMRIGHT", window.body, "BOTTOMRIGHT")
    details:SetWidth(L.DETAIL)
    ns.lastLayout = { width, height, scale }

    if not (chosen and shownMacros[chosen]) then
        chosen = rows[1] and rows[1].macro and rows[1].macro.name or nil
    end
    list:Mark(shownMacros[chosen])
    ShowDetails(hovered and shownMacros[hovered.name] and hovered or shownMacros[chosen])

    addAllButton:SetLabel(addable > 0 and ("Add all (" .. addable .. ")") or "Add all")
    addAllButton:SetActive(addable > 0 and not inCombat)
    removeButton:SetLabel(removeArmed and "Press again to remove them" or "Remove GamepadMacros' macros")
    removeButton:SetActive(made and not inCombat)
    removeButton:ClearAllPoints()
    removeButton:SetPoint("LEFT", addAllButton, "RIGHT", L.GAP, 0)

    if options and options:IsShown() then
        ticks.button:SetTicked(ns.db.minimapButton and true or false)
        ticks.dim:SetTicked(ns.db.dimIdle ~= false)
        ticks.miss:SetTicked(ns.db.missBack ~= false)
    end
end

local function CreateWindow()
    window = L.Window({ name = addonName .. "Window", title = "Gamepad macros", icon = "Interface\\Icons\\INV_Misc_Note_06",
        accent = ACCENT, db = ns.db })
    window:SetScript("OnHide", function()
        hovered = nil
        if options then options:Hide() end
        ns.SetButton.Close()
    end)
    -- B on the Set button page goes back to the list.
    window.padBack = function()
        if not ns.SetButton.Shown() then return false end
        ns.SetButton.Close()
        return true
    end
    window.padHints = function()
        return ns.SetButton.Shown() and { front = "{LT} {RT} + a button", a = "First free button", go = false, close = "Cancel" } or {}
    end
    ns.CloseWithPadB(window, addonName .. "Window")

    optionsButton = L.Button(window.head, "Options", function()
        if options:IsShown() then options:Hide() else options:Show() end
    end, nil, 84, 30)
    optionsButton:SetPoint("RIGHT", window.close, "LEFT", -8, 0)
    local how = L.Button(window.head, "How to use", function() ns.ShowHowTo(window) end, nil, 104, 30)
    how:SetPoint("RIGHT", optionsButton, "LEFT", -8, 0)
    window.how = how

    list = L.List(window.body, {
        rowHeight = RowHeight,
        onSelect = function(row) Choose(row.macro.name) end,
        onHover = function(row)
            hovered = row and row.macro or nil
            ShowDetails(hovered or shownMacros[chosen])
        end,
        onDrag = function(row) PickUp(row.macro) end,
        onAction = function(row)
            Choose(row.macro.name)
            if row.mode == "bar" then ns.ToBar(row.macro.name)
            elseif row.mode == "set" then ns.SetButton.Open(row.macro.name)
            elseif row.mode == "adopt" then ns.Adopt(row.macro.name)
            else ns.AddOne(row.macro) end
        end,
    })
    details = L.Details(window.body)
    details.window = window   -- for its Read all page

    -- The controller's cursor starts on the chosen macro, else the first.
    window.padFirst = function()
        for _, row in ipairs(ns.rows or {}) do
            if row:IsShown() and row.macro and row.macro.name == chosen then return row end
        end
        local first = ns.rows and ns.rows[1]
        return first and first:IsShown() and first or addAllButton
    end

    -- The controller's cursor arriving on a row (or its button) chooses it.
    local follow = window.SmartNavigationOnSelect
    window.SmartNavigationOnSelect = function(self, button)
        if follow then follow(self, button) end
        local row = button and button.lookRow
        if row and row.macro then ns.Try("pad choose", Choose, row.macro.name) end
    end

    addAllButton = L.Button(window.foot, "Add all", function() ns.AddAll() end, "go", 130, 34)
    addAllButton:SetPoint("LEFT", L.PAD, 0)
    if ns.DPad then ns.DPad.Go(addAllButton) end
    removeButton = L.Button(window.foot, "Remove GamepadMacros' macros", function()
        if removeArmed then
            removeArmed = false
            ns.Remove()
            return
        end
        removeArmed = true
        Refresh()
        if C_Timer and C_Timer.After then
            C_Timer.After(4, function()
                if removeArmed then removeArmed = false; ns.RefreshWindow() end
            end)
        end
    end, nil, 150, 34)
    window.foot.hint:SetText((ns.SetButton.Ready() and "Set button: press the one you want."
        or "Drag a row to your bars, or press To bar.") .. "\nBag macros keep up with your bags.")
    window.foot.hint:SetPoint("LEFT", removeButton, "RIGHT", L.GAP, 0)

    ns.SetButton.Build(window)
    options = L.Cover(window, "Options")
    ticks.button = L.Tick(options, "Show the minimap button", "It shows once you use a controller, and opens this window.",
        function()
            ns.db.minimapButton = not ns.db.minimapButton
            ns.UpdateMinimapButton()
            if ns.settingsMinimapTick then ns.settingsMinimapTick:SetChecked(ns.db.minimapButton) end
            ns.RefreshWindow()
        end)
    ticks.button:SetPoint("TOPLEFT", 18, -50)
    ticks.button:SetPoint("RIGHT", options, "RIGHT", -18, 0)
    -- Was only /gpm dim before 0.14.0. Applies at once: DimCommand
    -- greys or lights up the buttons straight away.
    ticks.dim = L.Tick(options, "Gray out bag macros with nothing to use",
        "Eat & Drink, Potion, Bandage, Healthstone or Quest Item goes gray while your bags have nothing for it.",
        function()
            if ns.DimCommand then ns.DimCommand() end
            ns.RefreshWindow()
        end)
    ticks.dim:SetPoint("TOPLEFT", 18, -96)
    ticks.dim:SetPoint("RIGHT", options, "RIGHT", -18, 0)
    ticks.miss = L.Tick(options, "Weapons back when Fish finds no water",
        "Fish puts your pole on first. If the cast misses the water, your weapons go back on by themselves.",
        function()
            ns.db.missBack = ns.db.missBack == false
            ns.RefreshWindow()
        end)
    ticks.miss:SetPoint("TOPLEFT", 18, -142)
    ticks.miss:SetPoint("RIGHT", options, "RIGHT", -18, 0)
    local shift = L.Text(options, "GameFontHighlightSmall", "LEFT", true)
    shift:SetPoint("TOPLEFT", 20, -202)
    shift:SetPoint("RIGHT", options, "RIGHT", -18, 0)
    shift:SetText("Putting a macro on the controller: choose it, then Set button, and press the button you want. "
        .. "Macros with a Shift choice (from MacroKit) need a controller Shift button: "
        .. "MacroKit's Options can set one.")
    options:SetScript("OnShow", function() ns.RefreshWindow() end)

    -- The screen or the game's interface scale changing: lay out again.
    window:SetScript("OnEvent", function(self) if self:IsShown() then Refresh() end end)
    for _, event in ipairs({ "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "ACTIONBAR_SLOT_CHANGED" }) do
        pcall(window.RegisterEvent, window, event)
    end
end

function ns.ToggleWindow()
    if not ns.db then return end
    if not window then CreateWindow() end
    if window:IsShown() then
        window:Hide()
    elseif not ns.HowToFirst(window) then
        Refresh()
        window:Show()
        if C_Timer and C_Timer.After then
            C_Timer.After(0, function() if window:IsShown() then Refresh() end end)
        end
    end
end

-- The steps "How to use" shows (HowTo.lua).
ns.HOWTO = {
    title = "How to use GamepadMacros",
    back = "To see this again: How to use, at the top of GamepadMacros' window.",
    toggle = "ToggleWindow",
    shown = function() return ns.WindowShown() end,
    steps = function()
        local steps = {}
        local function Step(icon, head, text)
            steps[#steps + 1] = { icon = "Interface\\Icons\\" .. icon, head = head, text = text }
        end
        Step("INV_Misc_Note_06", "Add the macros you want", "Press Add next to one, or "
            .. (ns.PadHints.PadUI() and ns.PadHints.Fill("{Y} Add all", 18) or "Add all") .. " for all of them. Your own macros are never changed.")
        if ns.SetButton.Ready() then
            Step("INV_Misc_Gear_01", "Put one on a button", "Press Set button next to it, then press the button you want it on.")
        else
            Step("INV_Misc_Gear_01", "Put one on your bars", "Press To bar next to it. It goes on your first empty button.")
        end
        Step("Spell_Holy_Heal", "A good first one: Recover",
            "In a fight it drinks a potion. Out of one, you eat and drink.")
        Step("INV_Misc_Bag_08", "They keep up with your bags",
            "Potion, Bandage, Quest Item and the like always use the best you have. You never set them again.")
        Step("Trade_Fishing", "Going fishing?",
            "Fish puts on your pole and casts. Done Fishing puts your weapons back.")
        return steps
    end,
}

function ns.WindowShown()
    return window ~= nil and window:IsShown()
end

-- Listed in the game's own Options > AddOns, with a button that opens the
-- window: that's where many players look first.
local function RegisterSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local panel = CreateFrame("Frame")
    local heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -16)
    heading:SetText("GamepadMacros")
    local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -8)
    text:SetWidth(520)
    text:SetJustifyH("LEFT")
    text:SetText("Ready-made macros for playing with a controller: heal yourself or the nearest player, potions, food and drink, mount, quest item, hearth and more. Add them in GamepadMacros' window.")
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate,SecureActionButtonTemplate")
    open:SetSize(220, 26)
    -- A secure button can't be anchored to a line of text (the game refuses
    -- and the page is never listed): to the page, just below the text.
    open:SetPoint("TOPLEFT", text:GetParent(), "TOPLEFT", 16, -58 - math.max(15, text.GetStringHeight and tonumber((text:GetStringHeight())) or 30))
    open:SetText("Open GamepadMacros")
    CloseSettingsThen(open, function()
        if not ns.WindowShown() then ns.ToggleWindow() end
    end)
    -- The minimap button, without typing /gpm button.
    local tick = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    tick:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -12)
    local tickLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    tickLabel:SetPoint("LEFT", tick, "RIGHT", 4, 0)
    tickLabel:SetText("Show the minimap button (once a controller is used)")
    tick:SetScript("OnClick", function(self)
        ns.db.minimapButton = self:GetChecked() and true or false
        ns.UpdateMinimapButton()
    end)
    panel:SetScript("OnShow", function() if ns.db then tick:SetChecked(ns.db.minimapButton and true or false) end end)
    ns.settingsMinimapTick = tick
    local category = Settings.RegisterCanvasLayoutCategory(panel, "GamepadMacros")
    Settings.RegisterAddOnCategory(category)
end
ns.Try("RegisterSettings", RegisterSettings)

function ns.RefreshWindow()
    if window and window:IsShown() then Refresh() end
end

-- For the tests: lays out the window as it is now; and its parts.
function ns.LayoutWindow()
    if window then
        Refresh()
        return unpack(ns.lastLayout)
    end
end
function ns.WindowParts()
    return { window = window, list = list, details = details, options = options, ticks = ticks,
        addAll = addAllButton, remove = removeButton }
end
