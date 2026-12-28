-- Headless Lua 5.1 test suite for Gruff's Addon.
local realPrint = print
local mock = dofile("tests/wow_mock.lua")
mock.Install()

local passed, failed = 0, 0
local function assertEq(actual, expected, msg)
    if actual ~= expected then
        failed = failed + 1
        realPrint(("FAIL: %s (expected=%s, actual=%s)"):format(msg, tostring(expected), tostring(actual)))
    else
        passed = passed + 1
    end
end
local function assertTrue(v, msg)
    if not v then
        failed = failed + 1
        realPrint("FAIL: " .. msg)
    else
        passed = passed + 1
    end
end

-- Load addon files in exact .toc order
local ns = {}
local files = {
    "Core/Init.lua",
    "Core/Spec.lua",
    "Core/DB.lua",
    "Core/DualSpec.lua",
    "Modules/Auras.lua",
    "Modules/Warrior.lua",
    "Modules/Consumables.lua",
    "Modules/Rotation.lua",
    "Modules/Reminders.lua",
    "UI/Widgets.lua",
    "UI/WarriorBar.lua",
    "UI/ConsumablesBar.lua",
    "UI/Hud.lua",
    "UI/Minimap.lua",
    "UI/Main.lua",
    "Core/Boot.lua",
}
for _, f in ipairs(files) do
    local chunk, err = loadfile(f)
    if not chunk then error("Syntax error in " .. f .. ": " .. tostring(err)) end
    chunk("GruffsAddon", ns)
end

-- 1. Init & Forever guard
assertEq(ns.TITLE, "Gruff's Addon", "title")
assertEq(ns.disabled, false, "enabled on Forever project 18")

-- 2. DB & DualSpec
ns.DB.Init({}, {})
assertEq(ns.DB.ActiveId(), "A", "default profile A")
assertTrue(ns.DB.SetSpec("Arms"), "set Arms")
assertEq(ns.DB.ActiveSpec(), "Arms", "active spec Arms")
assertTrue(ns.DB.SwitchProfile("B"), "switch to B")
assertTrue(ns.DB.SetSpec("Protection"), "set Protection on B")
assertEq(ns.DB.ActiveSpec(), "Protection", "active spec Protection")
assertTrue(ns.DualSpec.OnTalentGroupChanged(1), "auto switch to group 1 (A)")
assertEq(ns.DB.ActiveSpec(), "Arms", "back to Arms")

-- 3. Warrior mechanics
mock.state.stance = 1
mock.state.rage = 45
local st = ns.Warrior.StanceInfo()
assertEq(st.name, "Battle Stance", "stance name")
assertEq(ns.Warrior.DanceWarning(45, 25), true, "dance warning > 25 rage")
assertEq(ns.Warrior.DanceWarning(20, 25), false, "no dance warning <= 25 rage")

assertEq(ns.Warrior.ShoutMacro(), "/cast Battle Shout", "shout macro")
assertEq(ns.Warrior.ShoutButtonState(false, 15, 10), "ready", "shout ready when missing and rage >= 10")
assertEq(ns.Warrior.ShoutButtonState(false, 5, 10), "lowrage", "shout lowrage when missing and rage < 10")
assertEq(ns.Warrior.ShoutButtonState(true, 50, 10), "active", "shout active when buffed")
assertEq(ns.Warrior.ShoutButtonState(nil, 50, 10), "hidden", "shout hidden when secret")
assertEq(ns.Warrior.StrikeMacro("Arms", "shift"), "/cast [mod:shift] Execute; [stance:1] Overpower; Battle Stance", "arms strike macro")
assertEq(ns.Warrior.StrikeMacro("Fury", "ctrl"), "/cast [mod:ctrl] Execute; [stance:3] Whirlwind; Berserker Stance", "fury strike macro")
assertEq(ns.Warrior.StrikeMacro("Protection", "alt"), "/cast [mod:alt] Execute; [stance:2] Revenge; Defensive Stance", "prot strike macro")
assertEq(ns.Warrior.InterruptMacro("Protection", "shift"), "/cast [mod:shift] Taunt; [stance:3] Pummel; Shield Bash", "prot interrupt macro")

-- Procs
mock.state.usable["Overpower"] = true
mock.state.targetHp = 18
mock.state.targetMaxHp = 100
local procs = ns.Warrior.Procs()
assertTrue(#procs >= 2, "Overpower and Execute procs detected")
assertEq(procs[1].key, "overpower", "Overpower first")

-- Secret value safety
mock.state.secretValues[99] = true
mock.state.rage = 99
local r = ns.Auras.Rage()
assertEq(r, nil, "secret rage returns nil")
mock.state.rage = 45

-- 4. Consumables classification
assertEq(ns.Consumables.Classify({ id = 6948, name = "Hearthstone" }), nil, "skip Hearthstone")
assertEq(ns.Consumables.Classify({ id = 13442, name = "Mighty Rage Potion" }), "rage", "known Mighty Rage Potion")
assertEq(ns.Consumables.Classify({ id = 13446, name = "Major Healing Potion" }), "health", "known Major Healing Potion")
assertEq(ns.Consumables.Classify({ id = 12404, name = "Dense Sharpening Stone" }), "stone", "known Dense Sharpening Stone")
assertEq(ns.Consumables.Classify({ id = 12643, name = "Dense Weightstone" }), "stone", "known Dense Weightstone")
assertEq(ns.Consumables.Classify({ id = 99991, name = "Forever Rage Draught", classID = 0, lines = { "Forever Rage Draught", "Use: Increases Rage by 30 to 50." } }), "rage", "tooltip rage potion")
assertEq(ns.Consumables.Classify({ id = 99992, name = "Spiced Beef", classID = 0, lines = { "Spiced Beef", "Well Fed", "Use: Restores 800 health over 24 sec." } }), "buffFood", "tooltip buff food")
assertEq(ns.Consumables.Classify({ id = 99993, name = "Raw Bear Meat", classID = 0, lines = { "Raw Bear Meat" } }), nil, "skip raw meat")

-- Well Fed parsing & ranking
local eff = ns.Consumables.ParseWellFed({ "Well Fed: +12 Strength and +12 Stamina. Grants 5% more experience." })
assertEq(eff.stats.Strength, 12, "parsed Strength")
assertEq(eff.stats.Stamina, 12, "parsed Stamina")
assertEq(eff.xp, 5, "parsed XP%")

-- Stone matching (sharp sword vs blunt mace)
local stones = {
    { bag = 0, slot = 1, itemID = 12404, stone = { kind = "sharp", tier = 5 }, minLevel = 35 },
    { bag = 0, slot = 2, itemID = 12643, stone = { kind = "blunt", tier = 5 }, minLevel = 35 },
}
local bestSharp = ns.Consumables.BestWeaponStone(stones, { subclass = 7 }, 40) -- sword
local bestBlunt = ns.Consumables.BestWeaponStone(stones, { subclass = 4 }, 40) -- mace
assertEq(bestSharp and bestSharp.itemID, 12404, "sword gets sharpening stone")
assertEq(bestBlunt and bestBlunt.itemID, 12643, "mace gets weightstone")

-- ConsumablesBar actions
local stoneAct = ns.ConsumablesBar.Actions("stone", { mh = bestSharp, oh = bestBlunt, entry = bestSharp })
assertEq(stoneAct.macrotext1, "/use 0 1\n/use 16", "MH stone macro")
assertEq(stoneAct.macrotext2, "/use 0 2\n/use 17", "OH stone macro")

-- 5. Keybind Super/Meta refusal
assertEq(ns.WarriorBar.SetKey("shout", "SUPER-F"), false, "refuse SUPER key")
assertEq(ns.WarriorBar.SetKey("shout", "LMETA-1"), false, "refuse LMETA key")
assertEq(ns.WarriorBar.SetKey("shout", "F"), true, "allow normal key")

-- 6. Rotation & Reminders
assertTrue(#ns.Rotation.Steps("Arms", "solo") >= 5, "Arms solo rotation steps")
assertTrue(#ns.Rotation.Steps("Protection", "dungeon") >= 5, "Prot dungeon rotation steps")
mock.state.auras["player:Battle Shout"] = false
local rems = ns.Reminders.Check()
assertTrue(#rems >= 1, "reminders detect missing Battle Shout")

-- 7. Full bag scan + ConsumablesBar Refresh + WarriorBar Refresh + Hud Refresh
mock.state.bags[0] = {
    { itemID = 13442, hyperlink = "item:13442", stackCount = 5 },
    { itemID = 12404, hyperlink = "item:12404", stackCount = 10 },
}
mock.state.itemInfo["item:13442"] = { name = "Mighty Rage Potion", minLevel = 40, itemLevel = 46 }
mock.state.itemInfo["item:12404"] = { name = "Dense Sharpening Stone", minLevel = 35, itemLevel = 55 }
mock.state.equipped[16] = "item:sword"
mock.state.itemInstant["item:sword"] = { id = 1, classID = 2, subclass = 7 }

ns.Consumables.Scan()
assertEq(ns.Consumables.Count("rage"), 5, "bag scan rage count")
assertEq(ns.Consumables.Count("stone"), 10, "bag scan stone count")
assertTrue(ns.WarriorBar.Refresh(), "WarriorBar refresh succeeds")
assertTrue(ns.ConsumablesBar.Refresh() ~= nil, "ConsumablesBar refresh returns visible list")
ns.Hud.Refresh()
ns.Hud.OnUpdate(0.1)
ns.UI.Open("home")
ns.UI.Open("rotation")
ns.UI.Open("gear")
ns.UI.Open("leveling")
ns.UI.Open("reminders")
ns.UI.Open("options")
assertTrue(ns.WarriorBar.Frame() ~= nil, "WarriorBar built")
assertTrue(UISpecialFrames[1] == "GruffsAddonWindow", "window registered in UISpecialFrames for ESC close")

-- Empty consumables bar hides completely instead of showing lonely "-" stub
mock.state.bags[0] = {}
ns.Consumables.Scan()
local emptyList = ns.ConsumablesBar.Refresh()
assertEq(#emptyList, 0, "empty consumables list")
assertEq(ns.ConsumablesBar.Frame():IsShown(), false, "empty consumables bar hidden")

realPrint(("Tests: %d passed, %d failed"):format(passed, failed))
if failed > 0 then os.exit(1) end
