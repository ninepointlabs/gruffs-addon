# Gruff's Addon

The do-everything **Warrior** companion for **World of Warcraft: Forever**. Spec-aware for **Arms**, **Fury**, and **Protection**, with dual spec profiles (A/B) and the standard Nine Point Labs consumables bar tailored for Warriors.

- WoW Forever only (`WOW_PROJECT_ID 18`), Interface `16001`. No Ace3; Blizzard API only. MIT.
- Author: **Nine Point Labs**

## Features

- **Warrior Bar** (movable, compact, draggable strip):
  - **Smart Shout** (secure `/cast`): Battle Shout; hold modifier (Shift default) for Demoralizing Shout.
  - **Smart Strike / Dance** (secure `/cast`): spec-aware stance-dance helper (`Overpower`/Battle Stance for Arms, `Whirlwind`/Berserker for Fury, `Revenge`/Defensive for Protection) with modifier for Execute.
  - **Smart Interrupt / Defensive** (secure `/cast`): Pummel in Berserker Stance, Shield Bash otherwise; modifier for Shield Block (or Taunt for Protection).
  - **Stance & Rage Hint**: live stance label, current rage, and Tactical Mastery warning when rage exceeds 25.
  - **Shout & Buff Hint**: Battle Shout / Commanding Shout active or missing status.
  - **Stoneform Hint (Dwarves only)**: lights up on readable Poison, Disease, or Bleed debuffs.
- **Movable Rage Bar, Procs & Swing Timer HUD**:
  - Live `0–100` Rage bar with ability cost ticks (`Shout/Rend/Demo`, `OP/Exec/HS`, `WW/Slam`, `MS/BT`).
  - Reactive alerts (`OVERPOWER!`, `REVENGE!`, `EXECUTE!`, `VICTORY RUSH!`) via `C_Spell.IsSpellUsable` and readable target HP%.
  - Main-hand / Off-hand swing cadence bar driven by `UnitAttackSpeed`.
  - Spec-aware live next-step suggestion.
- **Standard Consumables Bar (Warrior edition)**:
  - `Food`, `Buff Food` (XP% first while leveling, then Strength/AP/Crit/Agility/Stamina at 60), `Healing Potion`, **`Rage Potion`** (Rage / Great Rage / Mighty Rage), `Healthstone`, `Bandage`, `Elixir / Flask`, and **`Sharpening Stone / Weightstone`** (left-click main hand slot 16, right-click off hand slot 17; auto-matches sharp vs blunt weapons).
  - Secure `/use <bag> <slot>` buttons: one press = one use.
- **Main Window (`/gruff` or `/warrior`)**:
  - **Home**, **Rotation & Macros** (Arms/Fury/Protection × Solo/Dungeon/Raid/PvP + stance-dance macros + cooldowns), **Gear** (stat priorities & weapon stone guide), **Leveling** (key milestones 10–60), **Reminders**, **Options**.

## What it can't do (and why)

WoW Forever applies Blizzard's newer addon restrictions: **no combat log for addons**, and some combat values (health, casts, auras, cooldowns) may be **secret values**. When a value is hidden, Gruff's Addon displays `hidden` instead of guessing. All casting/item buttons are Blizzard secure buttons: one press = one action.

## Install

### With OmaForge (Linux)

Search for "gruff" in OmaForge, or:

```sh
omaforge install -c forever github:ninepointlabs/gruffs-addon
omaforge update -c forever          # later versions
```

## Development

```sh
lua5.1 tests/run.lua       # run headless test suite
tools/install-dev.sh       # install to WoW Forever AddOns folder
```

## License

MIT © Nine Point Labs.
