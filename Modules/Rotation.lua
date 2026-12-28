-- Spec-aware Warrior priority lists (Arms / Fury / Protection) and live next-step.
local _, ns = ...

local Rot = {}
ns.Rotation = Rot

Rot.CONTEXTS = { "solo", "dungeon", "raid", "pvp" }

Rot.LISTS = {
    Arms = {
        solo = {
            "Keep Battle Shout active.",
            "Open with Charge (Battle Stance).",
            "Execute when target <= 20% HP.",
            "Overpower whenever target dodges (Battle Stance).",
            "Mortal Strike on cooldown.",
            "Sweeping Strikes + Cleave / Whirlwind on 2+ targets.",
            "Rend early on long fights; Hamstring to kite if needed.",
            "Heroic Strike to dump excess rage (>60).",
        },
        dungeon = {
            "Battle Shout on the group.",
            "Sweeping Strikes -> Whirlwind on 2+ targets.",
            "Mortal Strike on cooldown.",
            "Overpower procs in Battle Stance (watch Tactical Mastery rage).",
            "Execute <= 20% HP.",
            "Cleave / Heroic Strike to dump excess rage without pulling aggro.",
        },
        raid = {
            "Keep Battle Shout up on your party.",
            "Execute phase (<= 20% HP): dump rage into Execute.",
            "Mortal Strike on cooldown.",
            "Overpower when dodged (if rage won't be wasted dancing).",
            "Whirlwind in Berserker Stance on cooldown.",
            "Slam / Heroic Strike to weave around slow 2H swings.",
        },
        pvp = {
            "Keep Hamstring on melee/kite targets.",
            "Mortal Strike for healing reduction + burst.",
            "Overpower dodges (unblockable/undodgeable/unparryable).",
            "Pummel / Shield Bash casters; Berserker Rage vs Fear.",
            "Execute <= 20% HP; Intimidating Shout to peel.",
        },
    },
    Fury = {
        solo = {
            "Keep Battle Shout active.",
            "Open with Charge, then swap to Berserker Stance.",
            "Execute <= 20% HP.",
            "Bloodthirst on cooldown.",
            "Whirlwind on cooldown (especially 2+ mobs).",
            "Overpower only if low rage and dodged.",
            "Heroic Strike / Cleave to dump excess rage (>50).",
        },
        dungeon = {
            "Battle Shout on party.",
            "Bloodthirst -> Whirlwind on cooldown.",
            "Cleave on 2+ targets while watching threat.",
            "Execute <= 20% HP.",
            "Heroic Strike queue with high rage.",
        },
        raid = {
            "Keep Battle Shout up.",
            "Death Wish + Recklessness + Mighty Rage Potion during burn window.",
            "Bloodthirst on cooldown (never delay).",
            "Whirlwind on cooldown.",
            "Execute phase (<= 20% HP): spam Execute.",
            "Queue Heroic Strike on excess rage (cancel before OH misses if min-maxing).",
        },
        pvp = {
            "Hamstring to stick to target.",
            "Bloodthirst + Whirlwind burst; Death Wish when ready.",
            "Intercept stun to close gap; Berserker Rage vs Fear.",
            "Execute <= 20% HP; Pummel casts.",
        },
    },
    Protection = {
        solo = {
            "Battle Shout active.",
            "Charge -> Defensive Stance (or pull with ranged).",
            "Revenge whenever lit (highest threat-per-rage).",
            "Shield Block on cooldown vs melee hits.",
            "Sunder Armor / Shield Slam to finish quickly.",
            "Execute <= 20% HP.",
        },
        dungeon = {
            "Pull with Charge / ranged into Defensive Stance.",
            "Battle Shout + Demoralizing Shout for AoE snap threat.",
            "Revenge on cooldown whenever reactive.",
            "Shield Block + Sunder Armor / Shield Slam on kill target.",
            "Taunt / Mocking Blow if a mob peels to a healer.",
            "Challenging Shout + Shield Wall for emergency AoE recovery.",
        },
        raid = {
            "Keep Battle Shout + Demoralizing Shout + Thunder Clap up.",
            "Shield Block against crushing blows / fast boss swings.",
            "Shield Slam / Revenge on cooldown for threat.",
            "Maintain 5 stacks of Sunder Armor.",
            "Call out Last Stand / Shield Wall to healers before big spikes.",
        },
        pvp = {
            "Defensive Stance with shield when taking heavy focus.",
            "Disarm melee DPS; Shield Bash casters.",
            "Concussion Blow / Intercept stun for peel.",
            "Keep Hamstring and Battle Shout up.",
        },
    },
}

function Rot.Steps(spec, context)
    spec = (ns.Specs and ns.Specs[spec]) and spec or "Arms"
    context = context or "solo"
    local bySpec = Rot.LISTS[spec] or Rot.LISTS.Arms
    return bySpec[context] or bySpec.solo
end

-- Simple live next-step advisor driven by procs, shout status and rage.
function Rot.NextStep()
    local spec = ns.DB and ns.DB.ActiveSpec() or "Arms"
    local shouts = ns.Warrior.ShoutStatus()
    if shouts.any == false then
        return { text = "Cast Battle Shout", color = { 1.0, 0.76, 0.30 } }
    end
    local procs = ns.Warrior.Procs()
    if #procs > 0 then
        return { text = procs[1].label, color = procs[1].color }
    end
    local rage = ns.Auras.Rage()
    if rage ~= nil then
        if spec == "Protection" and rage >= 15 then
            return { text = "Sunder Armor / Shield Slam", color = { 0.51, 0.65, 0.82 } }
        elseif spec == "Fury" and rage >= 30 then
            return { text = "Bloodthirst / Whirlwind", color = { 0.84, 0.33, 0.28 } }
        elseif rage >= 30 then
            return { text = "Mortal Strike / dump rage", color = { 0.86, 0.56, 0.35 } }
        elseif rage < 10 then
            return { text = "Build rage (auto-attack / Bloodrage)", color = { 0.65, 0.65, 0.72 } }
        end
    end
    return { text = "Follow " .. spec .. " priority", color = ns.SpecAccent(spec) }
end
