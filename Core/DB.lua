-- SavedVariables and dual-spec-ready profile model for Gruff's Addon.
--
-- GruffsAddonDB      (account)        minimap, global toggles
-- GruffsAddonCharDB  (per character)  two spec profiles A/B + active pointer,
--                                     Warrior bar, HUD, consumables bar, reminders
local _, ns = ...

local DB = {}
ns.DB = DB

DB.SCHEMA = 1
DB.PROFILE_IDS = { "A", "B" }

local function deepDefaults(target, defaults)
    for k, v in pairs(defaults) do
        if type(v) == "table" then
            if type(target[k]) ~= "table" then target[k] = {} end
            deepDefaults(target[k], v)
        elseif target[k] == nil then
            target[k] = v
        end
    end
    return target
end
DB.deepDefaults = deepDefaults

function DB.NewProfile()
    return {
        spec = nil,               -- "Arms" | "Fury" | "Protection"; nil until picked
        rotationContext = "solo", -- "solo" | "dungeon" | "raid"
        pvp = false,
    }
end

DB.accountDefaults = {
    schema = DB.SCHEMA,
    minimap = { angle = 215, hide = false },
    debug = false,
}

DB.charDefaults = {
    schema = DB.SCHEMA,
    active = "A",
    profiles = {},
    autoSwitch = true,
    reminders = {
        enabled = true,
        shout = true,
        stone = true,
        potions = true,
        bandages = true,
        classQuests = true,
    },
    hud = {
        enabled = true,
        locked = false,
        showInCombatOnly = false,
        showProcs = true,
        showNextStep = true,
        scale = 1,
        point = nil,
    },
    -- Warrior bar: secure buttons (unbound by default) + plain hint cells.
    shout = { enabled = true, key = nil, mod = "shift" },     -- Battle Shout; mod for Commanding/Demo Shout
    strike = { enabled = true, key = nil, mod = "shift" },    -- Stance-dance Overpower / Execute / Revenge
    interrupt = { enabled = true, key = nil, mod = "shift" }, -- Pummel / Shield Bash; mod for Shield Block / Taunt
    stanceHint = { enabled = true },
    shoutHint = { enabled = true },
    stoneformHint = { enabled = true },                       -- Dwarves only
    warriorBar = { point = nil, locked = false },
    -- Consumables bar (standard Nine Point Labs pattern, Warrior edition).
    consumables = {
        enabled = true, locked = true, vertical = false, collapsed = false, scale = 1, point = nil,
        keepEmpty = false, smallFirst = true,
        show = {
            food = true,
            buffFood = true,
            health = true,
            rage = true,
            healthstone = true,
            bandage = true,
            elixir = true,
            stone = true,
        },
    },
    window = { tab = "home" },
    lastLevel = nil,
}

function DB.Init(account, char)
    account = deepDefaults(account or {}, DB.accountDefaults)
    char = deepDefaults(char or {}, DB.charDefaults)
    for _, id in ipairs(DB.PROFILE_IDS) do
        char.profiles[id] = deepDefaults(char.profiles[id] or {}, DB.NewProfile())
    end
    if not char.profiles[char.active] then char.active = "A" end
    DB.global, DB.char = account, char
    ns.db = { global = account, char = char }
    return account, char
end

function DB.Profile(id)
    return DB.char.profiles[id or DB.char.active]
end

function DB.ActiveId()
    return DB.char.active
end

function DB.ActiveSpec()
    local p = DB.Profile()
    return p and p.spec
end

function DB.HasChosenSpec()
    return DB.ActiveSpec() ~= nil
end

function DB.SetSpec(spec, id)
    if not ns.Specs[spec] then return false end
    local p = DB.Profile(id)
    if not p then return false end
    p.spec = spec
    if (id or DB.char.active) == DB.char.active then
        ns.Fire("SPEC_CHANGED", spec)
    end
    return true
end

function DB.SwitchProfile(id)
    if not DB.char.profiles[id] or DB.char.active == id then return false end
    DB.char.active = id
    ns.Fire("SPEC_CHANGED", DB.ActiveSpec())
    return true
end
