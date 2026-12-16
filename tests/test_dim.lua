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
check(ActionButton1.icon.__desaturated == true, "Potion with none in the bags is greyed out")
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
check(ActionButton1.icon.__desaturated == true, "greyed again")

-- Both addons loaded: a button the other addon greyed is left grey.
BizzalDimOwners[ActionButton2] = "MacroKit"
ActionButton2.icon.__desaturated = true
Fire("ACTIONBAR_SLOT_CHANGED"); RunAfters()
check(ActionButton2.icon.__desaturated == true, "a button MacroKit greyed is left for MacroKit to light up")
check(BizzalDimOwners[ActionButton1] == "GamepadMacros", "a button this addon greyed is marked as its own")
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
check(scans >= 2 and pad.icon.__desaturated == true, "turning the controller on finds its buttons and greys an idle one")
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
