-- Dual spec: talent group 1 <-> profile A, group 2 <-> profile B.
local _, ns = ...

local DualSpec = {}
ns.DualSpec = DualSpec

DualSpec.GROUP_TO_PROFILE = { [1] = "A", [2] = "B" }

local function activeGroup()
    if C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup then
        local ok, g = pcall(C_SpecializationInfo.GetActiveSpecGroup)
        if ok and type(g) == "number" and not ns.Auras.IsSecret(g) then return g end
    end
    return nil
end
DualSpec.ActiveGroup = activeGroup

function DualSpec.IsAvailable()
    return C_SpecializationInfo ~= nil and C_SpecializationInfo.GetActiveSpecGroup ~= nil
end

function DualSpec.HasDualSpec()
    if not GetNumSpecGroups then return false end
    local ok, n = pcall(GetNumSpecGroups)
    return ok and type(n) == "number" and n > 1
end

function DualSpec.OnTalentGroupChanged(groupIndex)
    if not ns.DB.char.autoSwitch then return false end
    local id = DualSpec.GROUP_TO_PROFILE[groupIndex]
    if not id then return false end
    return ns.DB.SwitchProfile(id)
end

function DualSpec.Sync()
    local g = activeGroup()
    if g then return DualSpec.OnTalentGroupChanged(g) end
    return false
end

function DualSpec.Register(frame)
    if not DualSpec.IsAvailable() then return end
    pcall(frame.RegisterEvent, frame, "ACTIVE_TALENT_GROUP_CHANGED")
    ns.On("WOW_ACTIVE_TALENT_GROUP_CHANGED", function(curr)
        local g = (type(curr) == "number" and not ns.Auras.IsSecret(curr)) and curr or activeGroup()
        if g and DualSpec.OnTalentGroupChanged(g) then
            local spec = ns.DB.ActiveSpec()
            ns.Print(("Talent spec %d active: switched to profile %s (%s)."):format(g, ns.DB.ActiveId(), spec or "no spec picked yet"))
        end
    end)
    DualSpec.Sync()
end
