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
