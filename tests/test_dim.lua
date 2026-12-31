-- 0.13.0: a button holding a GamepadMacros macro with nothing to use (its
-- stand-in /run print text) is greyed out, and back when there is something.
local ns = LoadAddon(ADDON_DIR, "GamepadMacros")
local function check(cond, what) if not cond then error("CHECK FAILED: " .. what, 2) end; io.write("pass  ", what, "\n") end
MACROS[1] = { name = "Potion", body = '/run print("GamepadMacros: no potion in your bags.")' }
MACROS[2] = { name = "Eat & Drink", body = "#showtooltip\n/use item:159" }
MACROS[3] = { name = "Mine", body = '/run print("MacroKit: no buffs missing")' }
ACTIONS[1] = { kind = "macro", id = 7, text = "Potion" }
ACTIONS[2] = { kind = "macro", id = 8, text = "Eat & Drink" }
ACTIONS[3] = { kind = "macro", id = 9, text = "Mine" }
for i = 1, 3 do
    local b = CreateFrame("CheckButton", "ActionButton" .. i)
    b.action = i
    b.icon = CreateFrame("Frame"):CreateTexture()
end
Fire("ADDON_LOADED", "GamepadMacros")
Fire("PLAYER_LOGIN")
RunAfters()
check(ActionButton1.icon.__desaturated == true, "Potion with none in the bags is grayed out")
check(not ActionButton2.icon.__desaturated, "Eat & Drink with food is left alone")
check(not ActionButton3.icon.__desaturated, "another addon's macro is left to that addon")
MACROS[1].body = "#showtooltip\n/use item:118"
Fire("UPDATE_MACROS"); RunAfters()
check(ActionButton1.icon.__desaturated == false, "it lights up again once there is a potion")
SlashCmdList.GAMEPADMACROS("dim")
check(ns.db.dimIdle == false, "/gpm dim turns it off")
SlashCmdList.GAMEPADMACROS("dim")
check(ns.db.dimIdle == true, "and on again")
MACROS[1].body = '/run print("GamepadMacros: no potion in your bags.")'
Fire("UPDATE_MACROS"); RunAfters()

-- 0.14.0: the idle macro names are read once per UPDATE_MACROS, so a
-- body change the game hasn't announced yet is not seen until it is.
MACROS[1].body = "#showtooltip\n/use item:118"
ns.RefreshDim()
check(ActionButton1.icon.__desaturated == true, "button refreshes use the names read at the last UPDATE_MACROS")
Fire("UPDATE_MACROS"); RunAfters()
check(ActionButton1.icon.__desaturated == false, "and UPDATE_MACROS reads them again")
MACROS[1].body = '/run print("GamepadMacros: no potion in your bags.")'
Fire("UPDATE_MACROS"); RunAfters()
check(ActionButton1.icon.__desaturated == true, "grayed again")

-- Both addons loaded: a button the other addon greyed is left grey.
BizzalDimOwners[ActionButton2] = "MacroKit"
ActionButton2.icon.__desaturated = true
Fire("ACTIONBAR_SLOT_CHANGED"); RunAfters()
check(ActionButton2.icon.__desaturated == true, "a button MacroKit grayed is left for MacroKit to light up")
check(BizzalDimOwners[ActionButton1] == "GamepadMacros", "a button this addon grayed is marked as its own")
SlashCmdList.GAMEPADMACROS("dim")
check(ActionButton1.icon.__desaturated == false and BizzalDimOwners[ActionButton1] == nil, "turning it off lights up its own button")
check(ActionButton2.icon.__desaturated == true, "but not MacroKit's")
SlashCmdList.GAMEPADMACROS("dim")
BizzalDimOwners[ActionButton2] = nil
ActionButton2.icon.__desaturated = nil

-- Buttons are looked for at login, the first loading screen and when the
-- controller turns on or off; not on every loading screen.
local scans = 0
EnumerateFrames = function(current)
    local list = Frames()
    if current == nil then scans = scans + 1; return list[1] end
    for i, f in ipairs(list) do if f == current then return list[i + 1] end end
end
Fire("PLAYER_ENTERING_WORLD"); RunAfters()
check(scans == 1, "the first loading screen looks for buttons")
Fire("PLAYER_ENTERING_WORLD"); RunAfters()
check(scans == 1, "later loading screens don't look again")
-- The controller layout's round buttons appear with the controller.
local pad = CreateFrame("CheckButton", "PadActionButton1")
pad.action = 1
pad.icon = CreateFrame("Frame"):CreateTexture()
pad.IsObjectType = function(_, kind) return kind == "CheckButton" end
Fire("GAME_PAD_ACTIVE_CHANGED", true); RunAfters()
check(scans >= 2 and pad.icon.__desaturated == true, "turning the controller on finds its buttons and grays an idle one")
local scansBefore = scans
Fire("GAME_PAD_ACTIVE_CHANGED", false); RunAfters()
check(scans > scansBefore, "turning it off looks once too")
scansBefore = scans
for _ = 1, 5 do Fire("GAME_PAD_ACTIVE_CHANGED", true); RunAfters(); Fire("GAME_PAD_ACTIVE_CHANGED", false); RunAfters() end
check(scans == scansBefore, "switching back and forth again doesn't look through every frame again (no stall)")
-- Nothing idle: refreshing is no work, and nothing is greyed.
MACROS[1].body = "#showtooltip\n/use item:118"
Fire("UPDATE_MACROS"); RunAfters()
check(pad.icon.__desaturated == false and ActionButton1.icon.__desaturated == false, "with no idle macro every button is lit")

-- The list scrolled away from under the controller's cursor (seen 31 Dec
-- 2026: the yellow arrow below the window): the cursor comes along.
do
    ns.Look.accent = ns.Look.accent or { 1, 1, 1 }
    local list = ns.Look.List(CreateFrame("Frame"), {})
    list.scroll.GetHeight = function() return 400 end
    list.scroll.GetWidth = function() return 300 end
    local entries = { { head = "First" } }
    for i = 1, 30 do entries[#entries + 1] = { item = i } end
    list:Set(entries, function(row) row.add:Show() end)
    local root, cursor, moves = CreateFrame("Frame"), nil, 0
    root.SmartNavigationOnSelect = function() end
    for _, row in ipairs(list.rows) do
        row.GetParent = function() return root end
        -- (The fake game's frames answer to every name.)
        row.SmartNavigationOnSelect, row.add.SmartNavigationOnSelect = false, false
        row.add.GetParent = function() return row end
    end
    local savedNav, savedPad = SmartNavigation, ns.DPad.PadUI
    ns.DPad.PadUI = function() return true end
    SmartNavigation = { GetCurrentButton = function() return cursor end,
        SetTargetButtonForFrame = function(_, window, to) assert(window == root); cursor = to; moves = moves + 1; list:Reveal(to.lookRow or to) end }
    local function InSight()
        local row = cursor.lookRow or cursor
        return row.top >= list.at and row.top + row.height <= list.at + 400
    end
    local wheel = list.scroll.__scripts.OnMouseWheel
    cursor = list.rows[2]
    wheel(nil, -1)
    check(moves == 0 or InSight(), "keep: a little scroll leaves the cursor in sight")
    for _ = 1, 40 do wheel(nil, -1); local r = cursor.lookRow or cursor; local mid = r.top + r.height / 2; assert(mid >= list.at and mid <= list.at + 400, "lost going down at " .. list.at) end
    check(cursor ~= list.rows[2] and list.at > 0 and list.at == list.total - 400, "keep: scrolled to the end, the cursor came along")
    for _ = 1, 40 do wheel(nil, 1); local r = cursor.lookRow or cursor; local mid = r.top + r.height / 2; assert(mid >= list.at and mid <= list.at + 400, "lost going up at " .. list.at) end
    check(list.at == 0, "keep: and all the way back up")
    cursor = list.rows[2].add
    for _ = 1, 10 do wheel(nil, -1) end
    check(cursor.lookRow.top + 22 >= list.at and cursor.lookRow ~= nil and cursor == cursor.lookRow.add, "keep: from a row's own button to another row's own button")
    list:ScrollTo(0); cursor = list.rows[30]
    check(list:Keep() == true and InSight(), "keep: far below, as in the screenshot")
    moves, cursor = 0, CreateFrame("Button")
    wheel(nil, -1)
    check(moves == 0, "keep: a cursor somewhere else stays there")
    ns.DPad.PadUI = function() return false end
    cursor = list.rows[1]; list:ScrollTo(900); wheel(nil, -1)
    check(moves == 0, "keep: nothing with mouse and keyboard")
    SmartNavigation, ns.DPad.PadUI = savedNav, savedPad
end
