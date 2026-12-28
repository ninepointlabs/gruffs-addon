-- Minimal strict WoW Forever API mock for headless Lua 5.1 tests.
local M = {}

M.state = {
    now = 100,
    level = 40,
    race = "Dwarf",
    inCombat = false,
    stance = 1,
    rage = 35,
    maxRage = 100,
    targetExists = true,
    targetHp = 15,
    targetMaxHp = 100,
    auras = {},
    usable = {},
    known = { ["Defensive Stance"] = true, ["Berserker Stance"] = true },
    weaponEnchants = { mhHas = false, mhLeft = 0, ohHas = false, ohLeft = 0 },
    mhSpeed = 3.4,
    ohSpeed = 0,
    secretValues = {},
    bags = {},
    equipped = {},
    tooltips = {},
    itemInfo = {},
    itemInstant = {},
    activeSpecGroup = 1,
    numSpecGroups = 2,
    prints = {},
    overrides = {},
}

local function makeWidget(kind, name, parent)
    local w = {
        _kind = kind, _name = name, _parent = parent,
        _shown = true, _attrs = {}, _scripts = {}, _children = {},
        _point = { "CENTER", nil, "CENTER", 0, 0 },
        _text = "", _checked = false, _value = 0,
    }
    local mt = {
        __index = function(self, k)
            local methods = {
                GetName = function() return self._name end,
                SetSize = function(s, x, y) s._w, s._h = x, y end,
                SetWidth = function(s, x) s._w = x end,
                SetHeight = function(s, y) s._h = y end,
                GetWidth = function(s) return s._w or 100 end,
                GetHeight = function(s) return s._h or 100 end,
                SetPoint = function(s, p, rel, rp, x, y) s._point = { p, rp or p, x or 0, y or 0 } end,
                GetPoint = function(s) return s._point[1], UIParent, s._point[2], s._point[3], s._point[4] end,
                ClearAllPoints = function() end,
                SetAllPoints = function() end,
                SetClampedToScreen = function() end,
                SetMovable = function() end,
                EnableMouse = function() end,
                RegisterForDrag = function() end,
                RegisterForClicks = function() end,
                SetFrameStrata = function() end,
                SetFrameLevel = function() end,
                SetScale = function(s, v) s._scale = v end,
                SetBackdrop = function() end,
                SetBackdropColor = function() end,
                SetBackdropBorderColor = function() end,
                SetColorTexture = function() end,
                SetTexture = function(s, t) s._texture = t end,
                SetTexCoord = function() end,
                SetDesaturated = function(s, v) s._desat = v end,
                SetHighlightTexture = function() end,
                SetStatusBarTexture = function() end,
                SetStatusBarColor = function() end,
                SetMinMaxValues = function(s, a, b) s._min, s._max = a, b end,
                SetValue = function(s, v) s._value = v end,
                GetValue = function(s) return s._value end,
                SetCooldown = function() end,
                SetFont = function() end,
                SetTextColor = function(s, r, g, b) s._color = { r, g, b } end,
                SetJustifyH = function() end,
                SetWordWrap = function() end,
                SetText = function(s, t) s._text = t end,
                GetText = function(s) return s._text end,
                SetChecked = function(s, v) s._checked = v end,
                GetChecked = function(s) return s._checked end,
                SetAttribute = function(s, key, val) s._attrs[key] = val end,
                GetAttribute = function(s, key) return s._attrs[key] end,
                SetScript = function(s, ev, fn) s._scripts[ev] = fn end,
                HookScript = function(s, ev, fn)
                    local prev = s._scripts[ev]
                    s._scripts[ev] = function(...) if prev then prev(...) end fn(...) end
                end,
                RegisterEvent = function() end,
                StartMoving = function() end,
                StopMovingOrSizing = function() end,
                Show = function(s) s._shown = true end,
                Hide = function(s) s._shown = false end,
                SetShown = function(s, v) s._shown = v and true or false end,
                IsShown = function(s) return s._shown end,
                SetParent = function(s, p) s._parent = p end,
                SetScrollChild = function(s, c) s._child = c end,
                SetVerticalScroll = function(s, v) s._scroll = v end,
                GetCenter = function() return 500, 500 end,
                GetEffectiveScale = function() return 1 end,
                CreateTexture = function(s) return makeWidget("Texture", nil, s) end,
                CreateFontString = function(s) return makeWidget("FontString", nil, s) end,
            }
            return methods[k]
        end,
    }
    setmetatable(w, mt)
    if parent and parent._children then table.insert(parent._children, w) end
    return w
end

function M.Install()
    _G.WOW_PROJECT_CAMELOT = 18
    _G.WOW_PROJECT_ID = 18
    _G.NUM_BAG_SLOTS = 4
    _G.UIParent = makeWidget("Frame", "UIParent", nil)
    _G.Minimap = makeWidget("Frame", "Minimap", UIParent)
    _G.GameTooltip = makeWidget("GameTooltip", "GameTooltip", UIParent)
    _G.GameTooltip.SetOwner = function() end
    _G.GameTooltip.SetText = function() end
    _G.GameTooltip.AddLine = function() end
    _G.GameTooltip.AddDoubleLine = function() end
    _G.GameTooltip.SetHyperlink = function() end
    _G.SlashCmdList = {}
    _G.UISpecialFrames = {}

    _G.print = function(msg) table.insert(M.state.prints, tostring(msg)) end
    _G.CreateFrame = function(kind, name, parent) return makeWidget(kind, name, parent) end
    _G.GetTime = function() return M.state.now end
    _G.UnitLevel = function() return M.state.level end
    _G.UnitRace = function() return M.state.race, M.state.race end
    _G.UnitExists = function(u) return u == "player" or (u == "target" and M.state.targetExists) end
    _G.UnitPower = function(_, pt) return pt == 1 and M.state.rage or 0 end
    _G.UnitPowerMax = function(_, pt) return pt == 1 and M.state.maxRage or 100 end
    _G.UnitHealth = function(u) return u == "target" and M.state.targetHp or 100 end
    _G.UnitHealthMax = function(u) return u == "target" and M.state.targetMaxHp or 100 end
    _G.UnitAttackSpeed = function() return M.state.mhSpeed, M.state.ohSpeed end
    _G.GetShapeshiftForm = function() return M.state.stance end
    _G.InCombatLockdown = function() return M.state.inCombat end
    _G.IsSpellKnown = function(name) return M.state.known[name] and true or false end
    _G.GetWeaponEnchantInfo = function()
        local w = M.state.weaponEnchants
        return w.mhHas, (w.mhLeft or 0) * 1000, 0, 0, w.ohHas, (w.ohLeft or 0) * 1000
    end
    _G.GetInventoryItemLink = function(_, slot) return M.state.equipped[slot] end
    _G.GetCursorPosition = function() return 0, 0 end
    _G.ClearOverrideBindings = function() M.state.overrides = {} end
    _G.SetOverrideBindingClick = function(_, _, key, name) M.state.overrides[key] = name end
    _G.issecretvalue = function(v) return M.state.secretValues[v] == true end

    _G.C_AddOns = { GetAddOnMetadata = function() return "0.1.0" end }
    _G.C_SpecializationInfo = { GetActiveSpecGroup = function() return M.state.activeSpecGroup end }
    _G.GetNumSpecGroups = function() return M.state.numSpecGroups end
    _G.C_Spell = {
        IsSpellUsable = function(name)
            local u = M.state.usable[name]
            if u == nil then return false, false end
            return u, false
        end,
        GetSpellCooldown = function() return { startTime = 0, duration = 0 } end,
        GetSpellName = function(id) return tostring(id) end,
    }
    _G.C_UnitAuras = {
        GetAuraDataBySpellName = function(unit, name, filter)
            local key = unit .. ":" .. name
            return M.state.auras[key]
        end,
        GetAuraDataByIndex = function() return nil end,
    }
    _G.C_Item = {
        GetItemInfo = function(link)
            local info = M.state.itemInfo[link]
            if info then return info.name, link, 1, info.itemLevel or 1, info.minLevel or 1 end
            return nil
        end,
        GetItemInfoInstant = function(link)
            local info = M.state.itemInstant[link]
            if info then return info.id, "", "", "", "", info.classID, info.subclass end
            return nil
        end,
        GetItemIconByID = function(id) return "icon_" .. tostring(id) end,
    }
    _G.C_TooltipInfo = {
        GetHyperlink = function(link)
            local lines = M.state.tooltips[link]
            if not lines then return nil end
            local out = { lines = {} }
            for _, t in ipairs(lines) do table.insert(out.lines, { leftText = t }) end
            return out
        end,
    }
    _G.C_Container = {
        GetContainerNumSlots = function(bag) return M.state.bags[bag] and #M.state.bags[bag] or 0 end,
        GetContainerItemInfo = function(bag, slot) return M.state.bags[bag] and M.state.bags[bag][slot] or nil end,
        GetContainerItemCooldown = function() return 0, 0, 1 end,
    }
    _G.C_Timer = { After = function(_, fn) fn() end }
end

return M
