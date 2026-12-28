-- Consumables: bag scanner behind Gruff's standard consumables bar.
-- Warrior edition:
--   food · buffFood · health · rage · healthstone · bandage · elixir · stone
--
-- Known classic-era item IDs are matched first; anything else is read from its
-- tooltip ("Use: Restores ... health over", "Well Fed", "Rage", "Sharpening
-- Stone", "Weightstone"). Raw meat, crafting materials and Hearthstone never
-- get a kind.
--
-- Off means off: when disabled in Settings, nothing scans.
local _, ns = ...

local Cons = {}
ns.Consumables = Cons

Cons.KINDS = { "food", "buffFood", "health", "rage", "healthstone", "bandage", "elixir", "stone" }
Cons.LABELS = {
    food = "Food",
    buffFood = "Buff Food",
    health = "Healing Potion",
    rage = "Rage Potion",
    healthstone = "Healthstone",
    bandage = "Bandage",
    elixir = "Elixir / Flask",
    stone = "Sharpening / Weightstone",
}
Cons.ICONS = {
    food = "Interface\\Icons\\INV_Misc_Food_15",
    buffFood = "Interface\\Icons\\INV_Misc_Food_65",
    health = "Interface\\Icons\\INV_Potion_51",
    rage = "Interface\\Icons\\INV_Potion_41",
    healthstone = "Interface\\Icons\\INV_Stone_04",
    bandage = "Interface\\Icons\\INV_Misc_Bandage_15",
    elixir = "Interface\\Icons\\INV_Potion_45",
    stone = "Interface\\Icons\\INV_Stone_SharpeningStone_05",
}

Cons.HEARTHSTONE = 6948

-- Known items: id -> tier (higher = stronger) per kind.
Cons.KNOWN = {
    health = {
        [118] = 1, [858] = 2, [4596] = 2, [929] = 3, [1710] = 4, [3928] = 5, [18839] = 5, [13446] = 6,
    },
    rage = {
        [5631] = 1, -- Rage Potion
        [5633] = 2, -- Great Rage Potion
        [13442] = 3, -- Mighty Rage Potion
    },
    healthstone = {
        [5512] = 1, [19004] = 1, [19005] = 1,
        [5511] = 2, [19006] = 2, [19007] = 2,
        [5509] = 3, [19008] = 3, [19009] = 3,
        [5510] = 4, [19010] = 4, [19011] = 4,
        [9421] = 5, [19012] = 5, [19013] = 5,
    },
    bandage = {
        [1251] = 1, [2581] = 2, [3530] = 3, [3531] = 4, [6450] = 5,
        [6451] = 6, [8544] = 7, [8545] = 8, [14529] = 9, [14530] = 10,
    },
}

-- Weapon stones: sharp (swords/axes/daggers/polearms/fists) vs blunt (maces/staves).
Cons.WEAPON_STONES = {
    [2862] = { kind = "sharp", tier = 1 }, -- Rough Sharpening Stone
    [2863] = { kind = "sharp", tier = 2 }, -- Coarse Sharpening Stone
    [2871] = { kind = "sharp", tier = 3 }, -- Heavy Sharpening Stone
    [7964] = { kind = "sharp", tier = 4 }, -- Solid Sharpening Stone
    [12404] = { kind = "sharp", tier = 5 }, -- Dense Sharpening Stone
    [18262] = { kind = "sharp", tier = 6 }, -- Elemental Sharpening Stone
    [3239] = { kind = "blunt", tier = 1 }, -- Rough Weightstone
    [3240] = { kind = "blunt", tier = 2 }, -- Coarse Weightstone
    [3241] = { kind = "blunt", tier = 3 }, -- Heavy Weightstone
    [7965] = { kind = "blunt", tier = 4 }, -- Solid Weightstone
    [12643] = { kind = "blunt", tier = 5 }, -- Dense Weightstone
}

-- Weapon subclasses (item class 2).
Cons.SHARP = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [13] = true, [15] = true }
Cons.BLUNT = { [4] = true, [5] = true, [10] = true }

local function clean(line)
    return tostring(line or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
end
local function num(s) return tonumber((tostring(s or ""):gsub(",", ""))) end

-- Classify one item: info = { id, name, lines, classID }. Returns kind or nil.
function Cons.Classify(info)
    local id, name = info.id, info.name or (info.lines and info.lines[1]) or ""
    if id == Cons.HEARTHSTONE or name:find("Hearthstone", 1, true) then return nil end
    for kind, list in pairs(Cons.KNOWN) do
        if id and list[id] then return kind end
    end
    if id and Cons.WEAPON_STONES[id] then return "stone" end
    if name:find("^Raw ") then return nil end
    if info.classID ~= nil and info.classID ~= 0 then return nil end

    local conjured, wellFed, food, heal, rage, bandage, applied = false, false, false, false, false, false, false
    for _, line in ipairs(info.lines or {}) do
        local t = clean(line)
        if t == "conjured item" then conjured = true end
        if t:find("well fed", 1, true) then wellFed = true end
        if t:find("^use: restores [%d%.,]+ health over") then food = true end
        if t:find("^use: restores [%d%.,]+ to [%d%.,]+ health") then heal = true end
        if t:find("^use: increases rage by") or t:find("rage potion", 1, true) then rage = true end
        if t:find("^use: heals [%d%.,]+ damage over") then bandage = true end
        if t:find("applied to a [%a%s]*weapon") or t:find("^use: when applied to") then applied = true end
    end
    if wellFed then return "buffFood" end
    if rage or name:find("Rage Potion", 1, true) then return "rage" end
    if food then return "food" end
    if heal then return (conjured or name:find("Healthstone", 1, true)) and "healthstone" or "health" end
    if bandage then return "bandage" end
    if name:find("Elixir", 1, true) or name:find("Flask", 1, true) then return "elixir" end
    if applied or name:find("Sharpening Stone", 1, true) or name:find("Weightstone", 1, true) then return "stone" end
    return nil
end

function Cons.Amount(lines)
    local best
    for _, line in ipairs(lines or {}) do
        local t = clean(line)
        if t:find("^use:") then
            for n in t:gmatch("([%d,]+)") do
                local v = num(n)
                if v and (not best or v > best) then best = v end
            end
        end
    end
    return best
end

Cons.STAT_WORDS = {
    { key = "ap", words = { "attack power" } },
    { key = "crit", words = { "critical strike" } },
    { key = "Stamina", words = { "stamina" } },
    { key = "Strength", words = { "strength" } },
    { key = "Agility", words = { "agility" } },
    { key = "Spirit", words = { "spirit" } },
}

function Cons.ParseWellFed(lines)
    local stats, xp = {}, nil
    for _, line in ipairs(lines or {}) do
        local t = clean(line)
        local x = t:match("(%d+)%%[^%d]-experience") or t:match("experience[^%d]-(%d+)%%")
        if x then xp = math.max(xp or 0, num(x)) end
        if t:find("well fed", 1, true) or t:find("^use:") then
            local n, a, b = t:match("(%d+) (%a+) and (%a+)")
            for _, sw in ipairs(Cons.STAT_WORDS) do
                for _, word in ipairs(sw.words) do
                    local v = t:match("(%d+) " .. word) or t:match(word .. "[%a%s]-by up to (%d+)") or t:match(word .. "[%a%s]-by (%d+)")
                    if not v and n and (a == word or b == word) then v = n end
                    if v then stats[sw.key] = math.max(stats[sw.key] or 0, num(v)) end
                end
            end
        end
    end
    return { stats = stats, xp = xp }
end

function Cons.StatOrder(spec)
    local s = ns.Specs and ns.Specs[spec]
    if s and s.consumableOrder then return s.consumableOrder end
    return { "Strength", "ap", "crit", "Agility", "Stamina", "Spirit" }
end

function Cons.FoodScore(effect, order)
    local score, n = 0, #order
    for i, key in ipairs(order) do
        local v = effect.stats[key]
        if v then score = score + v * (n - i + 1) ^ 2 end
    end
    return score
end

function Cons.Better(a, b, smallFirst)
    if a.tier and b.tier and a.tier ~= b.tier then return a.tier > b.tier end
    if (a.minLevel or 0) ~= (b.minLevel or 0) then return (a.minLevel or 0) > (b.minLevel or 0) end
    if (a.itemLevel or 0) ~= (b.itemLevel or 0) then return (a.itemLevel or 0) > (b.itemLevel or 0) end
    if (a.amount or 0) ~= (b.amount or 0) then return (a.amount or 0) > (b.amount or 0) end
    if (a.count or 0) ~= (b.count or 0) then
        if smallFirst then return (a.count or 0) < (b.count or 0) end
        return (a.count or 0) > (b.count or 0)
    end
    return (a.bag * 100 + a.slot) < (b.bag * 100 + b.slot)
end

function Cons.BestOf(list, level, smallFirst)
    local best
    for _, e in ipairs(list or {}) do
        if (not level or not e.minLevel or e.minLevel <= level) and (not best or Cons.Better(e, best, smallFirst)) then
            best = e
        end
    end
    return best
end

function Cons.BestFood(list, opts)
    opts = opts or {}
    local order = opts.order or Cons.StatOrder(opts.spec)
    local xpBest, statBest, sBest
    for _, e in ipairs(list or {}) do
        if not opts.level or not e.minLevel or e.minLevel <= opts.level then
            local eff = e.effect or { stats = {} }
            if opts.leveling and eff.xp and (not xpBest or eff.xp > xpBest.effect.xp) then xpBest = e end
            local s = Cons.FoodScore(eff, order)
            if s > 0 and (not statBest or s > sBest or (s == sBest and Cons.Better(e, statBest, opts.smallFirst))) then
                statBest, sBest = e, s
            end
        end
    end
    return xpBest or statBest or Cons.BestOf(list, opts.level, opts.smallFirst)
end

-- Best sharpening stone or weightstone for a given weapon slot.
function Cons.BestWeaponStone(items, weapon, level)
    if not weapon then return nil end
    local best
    for _, e in ipairs(items or {}) do
        local w = e.stone
        local fits = w and ((w.kind == "sharp" and Cons.SHARP[weapon.subclass]) or (w.kind == "blunt" and Cons.BLUNT[weapon.subclass]))
        if fits and (not level or not e.minLevel or e.minLevel <= level) then
            local rank = w.tier or 0
            if not best or rank > best.rank or (rank == best.rank and Cons.Better(e, best.entry, true)) then
                best = { entry = e, rank = rank }
            end
        end
    end
    return best and best.entry
end

function Cons.UseLine(e)
    return e and ("/use %d %d"):format(e.bag, e.slot) or nil
end

function Cons.StoneMacro(e, slot)
    if not e then return nil end
    return ("/use %d %d\n/use %d"):format(e.bag, e.slot, slot or 16)
end

-- ---------------------------------------------------------------------------
-- Client bag scan

local function safe(fn, ...)
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if ok then return a, b, c, d, e, f, g end
    return nil
end

local cache = {}
local scan = { items = {}, byKind = {}, at = 0 }
Cons.unsure = {}

function Cons.ClearCache() cache = {} end

function Cons.Enabled()
    return ns.db and ns.db.char.consumables and ns.db.char.consumables.enabled and true or false
end

local function itemInfo(itemID, link)
    local c = cache[itemID]
    if c then return c end
    local known = Cons.WEAPON_STONES[itemID] ~= nil
    if not known then
        for _, list in pairs(Cons.KNOWN) do if list[itemID] then known = true end end
    end
    local lines = ns.Auras and ns.Auras.TooltipLines(link) or nil
    if not lines or #lines < 1 then
        if not known then return nil end
        lines = {}
    end
    local getInfo = (C_Item and C_Item.GetItemInfo) or rawget(_G, "GetItemInfo")
    local name, itemLevel, minLevel
    if getInfo then
        local n, _, _, il, ml = safe(getInfo, link)
        name, itemLevel, minLevel = n, il, ml
    end
    local classID
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, cid = safe(C_Item.GetItemInfoInstant, link)
        classID = cid
    end
    if type(name) ~= "string" or name == "Item" then name = lines[1] end
    local kind = Cons.Classify({ id = itemID, name = name, lines = lines, classID = classID })
    c = {
        kind = kind or false,
        name = name,
        itemLevel = type(itemLevel) == "number" and itemLevel or nil,
        minLevel = type(minLevel) == "number" and minLevel or nil,
        amount = Cons.Amount(lines),
    }
    for _, list in pairs(Cons.KNOWN) do if list[itemID] then c.tier = list[itemID] end end
    if not kind and (classID == nil or classID == 0) then
        Cons.unsure[itemID] = { name = name, lines = lines, classID = classID }
        return c
    end
    Cons.unsure[itemID] = nil
    if kind == "buffFood" then c.effect = Cons.ParseWellFed(lines) end
    local ws = Cons.WEAPON_STONES[itemID]
    if ws then
        c.stone, c.tier = ws, ws.tier
    elseif kind == "stone" then
        local lname = tostring(name):lower()
        c.stone = { kind = lname:find("weightstone") and "blunt" or "sharp", tier = 0 }
    end
    cache[itemID] = c
    return c
end

local retries = 0
function Cons.Scan()
    if not Cons.Enabled() then return scan end
    local items, byKind = {}, {}
    for _, k in ipairs(Cons.KINDS) do byKind[k] = {} end
    Cons.unsure = {}
    if C_Container then
        for bag = 0, (NUM_BAG_SLOTS or 4) do
            local n = safe(C_Container.GetContainerNumSlots, bag) or 0
            for slot = 1, n do
                local info = safe(C_Container.GetContainerItemInfo, bag, slot)
                if info and info.hyperlink and info.itemID then
                    local c = itemInfo(info.itemID, info.hyperlink)
                    if c and c.kind then
                        local e = {
                            bag = bag, slot = slot, itemID = info.itemID, link = info.hyperlink,
                            count = info.stackCount or 1, kind = c.kind, name = c.name,
                            minLevel = c.minLevel, itemLevel = c.itemLevel, tier = c.tier,
                            amount = c.amount, effect = c.effect, stone = c.stone,
                        }
                        table.insert(items, e)
                        table.insert(byKind[e.kind], e)
                    end
                end
            end
        end
    end
    scan = { items = items, byKind = byKind, at = GetTime() }
    ns.Fire("CONSUMABLES_SCANNED")
    if next(Cons.unsure) and retries < 5 then
        retries = retries + 1
        if C_Timer and C_Timer.After then C_Timer.After(3, function() Cons.QueueScan() end) end
    elseif not next(Cons.unsure) then
        retries = 0
    end
    return scan
end

function Cons.Last() return scan end

function Cons.DebugLines()
    local out = {}
    if not Cons.Enabled() then return { "The consumables bar is off." } end
    Cons.Scan()
    for _, k in ipairs(Cons.KINDS) do
        local names = {}
        for _, e in ipairs(scan.byKind[k] or {}) do
            table.insert(names, tostring(e.name or e.itemID) .. " x" .. tostring(e.count or 1)
                .. (e.minLevel and e.minLevel > 1 and (" (level " .. e.minLevel .. ")") or ""))
        end
        table.insert(out, Cons.LABELS[k] .. ": " .. (#names > 0 and table.concat(names, ", ") or "none"))
    end
    for id, u in pairs(Cons.unsure) do
        local use = "no Use: line yet"
        for _, line in ipairs(u.lines or {}) do
            if clean(line):find("^use:") then use = line end
        end
        table.insert(out, "Not placed: " .. tostring(u.name or id) .. " (item " .. id .. "): " .. use)
    end
    return out
end

local pending
function Cons.QueueScan()
    if pending or not Cons.Enabled() then return end
    pending = true
    if C_Timer and C_Timer.After then
        C_Timer.After(0.4, function()
            pending = false
            pcall(Cons.Scan)
        end)
    else
        pending = false
        pcall(Cons.Scan)
    end
end

function Cons.Count(kind)
    local n = 0
    for _, e in ipairs(scan.byKind[kind] or {}) do n = n + (e.count or 0) end
    return n
end

function Cons.ItemCount(itemID)
    local n = 0
    for _, e in ipairs(scan.items or {}) do if e.itemID == itemID then n = n + (e.count or 0) end end
    return n
end

function Cons.WeaponSlot(slot)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
    if not link or not (C_Item and C_Item.GetItemInfoInstant) then return nil end
    local _, _, _, _, _, classID, subclass = safe(C_Item.GetItemInfoInstant, link)
    if classID ~= 2 then return nil end
    return { subclass = subclass }
end

local function cfg() return ns.db.char.consumables end

function Cons.BestFor(kind)
    local level = UnitLevel and UnitLevel("player") or nil
    local small = cfg().smallFirst
    if kind == "buffFood" then
        return Cons.BestFood(scan.byKind.buffFood, {
            level = level, smallFirst = small, order = Cons.StatOrder(ns.DB.ActiveSpec()),
            leveling = (level or 1) < 60,
        })
    end
    if kind == "stone" then
        local mh = Cons.BestWeaponStone(scan.byKind.stone, Cons.WeaponSlot(16), level)
        local oh = Cons.BestWeaponStone(scan.byKind.stone, Cons.WeaponSlot(17), level)
        if mh or oh then return { mh = mh, oh = oh, entry = mh or oh } end
        return nil
    end
    return Cons.BestOf(scan.byKind[kind], level, small)
end
