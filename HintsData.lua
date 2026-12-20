-- MindYourSpec: Default Solo & Group hints for all 9 classes / 27 specs in WoW: Forever.
-- Sources cross-checked against Icy Veins (primary) and Method.gg (WoW: Forever guides).

local ADDON_NAME, ns = ...

ns.ClassColors = {
    DRUID   = "FF7D0A",
    HUNTER  = "ABD473",
    MAGE    = "69CCF0",
    PALADIN = "F58CBA",
    PRIEST  = "FFFFFF",
    ROGUE   = "FFF569",
    SHAMAN  = "0070DE",
    WARLOCK = "9482C9",
    WARRIOR = "C79C6E",
}

-- Tab indices match the standard 3 talent trees for each class in WoW: Forever.
ns.SpecNames = {
    DRUID   = { [1] = "Balance",       [2] = "Feral",         [3] = "Restoration" },
    HUNTER  = { [1] = "Beast Mastery", [2] = "Marksmanship",  [3] = "Survival" },
    MAGE    = { [1] = "Arcane",        [2] = "Fire",          [3] = "Frost" },
    PALADIN = { [1] = "Holy",          [2] = "Protection",    [3] = "Retribution" },
    PRIEST  = { [1] = "Discipline",    [2] = "Holy",          [3] = "Shadow" },
    ROGUE   = { [1] = "Assassination", [2] = "Combat",        [3] = "Subtlety" },
    SHAMAN  = { [1] = "Elemental",     [2] = "Enhancement",   [3] = "Restoration" },
    WARLOCK = { [1] = "Affliction",    [2] = "Demonology",    [3] = "Destruction" },
    WARRIOR = { [1] = "Arms",          [2] = "Fury",          [3] = "Protection" },
}

-- Fallback when 0 talent points are spent yet (early leveling).
ns.DefaultHints = {
    DRUID = {
        solo  = "Keep Mark of the Wild & Thorns up. Moonfire -> Wrath (or Bear/Cat once unlocked) to minimize downtime.",
        group = "Buff Mark of the Wild. Watch your assigned role (tank/heal/DPS) and save Innervate/Rebirth for emergencies.",
    },
    HUNTER = {
        solo  = "Aspect of the Hawk (or Cheetah running). Hunter's Mark -> send pet -> Serpent Sting -> Arcane/Auto.",
        group = "Turn off pet Growl! Hunter's Mark pull target, manage traps for CC, and Feign Death if pulling threat.",
    },
    MAGE = {
        solo  = "Arcane Intellect + Frost/Ice Armor. Keep food/water conjured. Pull with Frostbolt/Fireball and kite.",
        group = "Buff Arcane Intellect & hand out water. Polymorph marked targets and keep Counterspell ready.",
    },
    PALADIN = {
        solo  = "Blessing of Might (or Wisdom if OOM) + Retribution Aura. Keep Seal active; Judgement won't break it. Use Holy Strike on CD.",
        group = "Blessings last 1 hr: Might (melee), Wisdom (casters), Salvation if threat is tight. Use Righteous Fury ONLY if tanking.",
    },
    PRIEST = {
        solo  = "PW: Fortitude + Inner Fire. PW: Shield -> Holy Fire/Smite -> Mind Blast -> SW: Pain -> wand to regen mana.",
        group = "Buff PW: Fortitude. Use Shackle Undead / Psychic Scream carefully, fade threat, and heal around the 5-second rule.",
    },
    ROGUE = {
        solo  = "Keep poisons on weapons. Open from Stealth (Garrote/Cheap Shot), maintain Slice and Dice, finish with Eviscerate.",
        group = "Poisons on! Keep Slice and Dice up, interrupt casts with Kick, and use Feint/Vanish before ripping threat.",
    },
    SHAMAN = {
        solo  = "Lightning Shield + weapon imbue (Rockbiter/Windfury). Flame Shock -> swings/bolts; use Healing Wave between pulls.",
        group = "Drop the right totems for your group (Strength/Windfury/Mana Spring). Purge buffs and interrupt casts with Earth Shock.",
    },
    WARLOCK = {
        solo  = "Demon Armor + Soulstone/Healthstone. Send Voidwalker -> Corruption + Curse of Agony -> Shadow Bolt/wand.",
        group = "Hand out Healthstones & Soulstone healer. Assign the right Curse, banish/fear safely, and watch threat.",
    },
    WARRIOR = {
        solo  = "Keep Battle Shout up. Battle Stance: Charge -> Rend -> Heroic Strike / Overpower. Bandage/eat between pulls.",
        group = "Keep Battle Shout up. Let the tank establish threat (or build Sunder Armor if tanking) and interrupt with Pummel/Shield Bash.",
    },
}

ns.Hints = {
    DRUID = {
        ["Balance"] = {
            solo  = "Moonkin Form + Mark of the Wild + Thorns. Keep Moonfire & Insect Swarm up, weave 1x Wrath -> 2x Starfire for Eclipse speed.",
            group = "Buff Mark of the Wild. Maintain Moonfire & Insect Swarm, weave 1x Wrath -> 2x Starfire. Save Innervate/Battle Rez for key moments.",
        },
        ["Feral"] = {
            solo  = "Mark of the Wild + Thorns. Cat: Rake -> Shred (behind) -> 5 CP Rip; Shift/use Shifting Power when energy-starved.",
            group = "Buff Mark of the Wild. Cat: keep Rake/Rip up & Shred behind. Bear: Primal Bite on CD, Demo Roar packs, 5x Lacerate, dump Rage in Maul.",
        },
        ["Restoration"] = {
            solo  = "Keep Mark of the Wild & Thorns up. Moonfire/Wrath or Cat form for kills; HoTs keep you rolling with zero downtime.",
            group = "Buff Mark of the Wild. Keep Rejuv & Regrowth on tanks, Swiftmend spikes (doesn't eat HoTs!), and use Wild Growth for AoE.",
        },
    },
    HUNTER = {
        ["Beast Mastery"] = {
            solo  = "Aspect of the Hawk + pet Growl ON. Hunter's Mark -> send pet -> Serpent Sting -> Summon Hawk (up to 2) -> Aimed Shot.",
            group = "Turn OFF pet Growl! Hunter's Mark -> Serpent Sting -> keep 2 Hawks up -> Aimed Shot; Arcane Shot only with 2 Hawks >6s.",
        },
        ["Marksmanship"] = {
            solo  = "Aspect of the Hawk + pet Growl ON. Hunter's Mark -> Sniper Shot -> Aimed Shot -> Serpent Sting -> Arcane Shot.",
            group = "Turn OFF pet Growl! Hunter's Mark -> Sniper Shot & Aimed Shot on CD -> Serpent Sting -> Arcane Shot. Trap/Tranq Shot when asked.",
        },
        ["Survival"] = {
            solo  = "Pet Growl ON. Hunter's Mark -> Serpent Sting -> Immolation Trap -> Summon Hawk -> Mongoose Bite / Strider Kick / Raptor Strike.",
            group = "Turn OFF pet Growl! Keep Mark, Serpent Sting, Immo Trap & Hawk up; cycle Mongoose Bite, Strider Kick, Raptor Strike (weave ranged if talented).",
        },
    },
    MAGE = {
        ["Arcane"] = {
            solo  = "Arcane Intellect + Mage Armor. Keep conjured water handy. Stack Arcane Blast carefully (high mana), finish with Missiles/wand.",
            group = "Buff Arcane Intellect & give water. Ramp Arcane Blast to 4 stacks -> Arcane Wrath at 3-4 -> Missile Barrage procs. Align Arcane Power + PoM.",
        },
        ["Fire"] = {
            solo  = "Arcane Intellect + Ice/Mage Armor. Open Fireball/Pyroblast -> Fire Blast on CD -> instant Pyroblast on Heating Up procs.",
            group = "Buff Arcane Intellect. Keep 5x Scorch (Fire Vuln) up -> Fireball filler -> Fire Blast on CD -> Heating Up Pyroblast. Pop Combustion in burn.",
        },
        ["Frost"] = {
            solo  = "Arcane Intellect + Ice Armor + Ice Barrier (+15% Frost dmg). Frostbolt kite -> Ice Lance on Fingers of Frost -> Cone of Cold at 5x Winter's Chill.",
            group = "Buff Arcane Intellect. Keep Ice Barrier up. Frostbolt filler -> Ice Lance on Fingers of Frost -> CoC at 5x Winter's Chill. Cold Snap to reset CDs.",
        },
    },
    PALADIN = {
        ["Holy"] = {
            solo  = "Blessing of Wisdom (or Might) + Ret Aura. Keep Seal up (Judgement won't break it) + Holy Strike on CD; heal between pulls.",
            group = "1-hr Blessings: Wisdom (casters), Might (melee). Watch mana—Light's Vigil AoE is costly. Dispel with Cleanse & save Lay on Hands/BoP.",
        },
        ["Protection"] = {
            solo  = "Blessing of Wisdom/Might + Ret/Devotion Aura + Righteous Fury. Gather packs carefully and use Consecration when pulling 3+.",
            group = "Keep Righteous Fury ON at all times! Manage mana carefully—don't blindly spam Consecration. Use Freedom/BoP/Salvation utility.",
        },
        ["Retribution"] = {
            solo  = "Blessing of Might (or Wisdom if OOM) + Ret Aura. Seal of Command (slow 2H) / SoR (fast). Judgement (keeps Seal!) -> Holy Strike -> Hammer <20%.",
            group = "1-hr Blessings (Might/Wisdom/Kings) + Ret Aura. Keep Seal up, Judgement & Holy Strike on CD, Exorcism Undead/Demons, Consecrate only on 3+.",
        },
    },
    PRIEST = {
        ["Discipline"] = {
            solo  = "PW: Fortitude + Inner Fire. PW: Shield -> Holy Fire -> Smite -> Mind Blast -> SW: Pain -> wand to conserve mana.",
            group = "Buff PW: Fortitude. Shield tanks/damage proactively, use Penance on CD, leverage Divine Aegis, and dispel Magic/Disease.",
        },
        ["Holy"] = {
            solo  = "PW: Fortitude + Inner Fire. PW: Shield -> Holy Fire -> Smite -> Mind Blast -> SW: Pain -> wand (save Holy Nova for tight AoE).",
            group = "Buff PW: Fortitude. Use Prayer of Mending proactively, match Heal/Greater Heal to incoming hits, and Binding Heal when you take damage.",
        },
        ["Shadow"] = {
            solo  = "PW: Fortitude + Inner Fire + Shadowform. Keep SW: Pain & Vampiric Touch up, Mind Blast on CD, filler/wand to finish.",
            group = "Buff PW: Fortitude. Maintain SW: Pain & Vampiric Touch at 100% uptime, use nukes on CD, and watch your threat/Fade.",
        },
    },
    ROGUE = {
        ["Assassination"] = {
            solo  = "Poisons on! Open Stealth Garrote -> Slice and Dice -> Shank on CD (don't energy-cap) -> Mutilate -> 3+ CP Eviscerate.",
            group = "Poisons on! Expose Armor if no stronger debuff. Keep SnD up, Garrote opener, Shank on CD, Mutilate -> 3+ CP Eviscerate. Kick casts!",
        },
        ["Combat"] = {
            solo  = "Poisons on! Stealth Garrote -> keep Slice and Dice up -> Shank on CD -> Sinister Strike (or Backstab) -> 5 CP Eviscerate.",
            group = "Poisons on! Expose Armor if needed. Keep SnD running, Shank on CD (avoid energy cap), Sinister Strike/Backstab -> 4-5 CP Eviscerate. Kick!",
        },
        ["Subtlety"] = {
            solo  = "Poisons on! Stealth opener -> keep Rupture & Garrote rolling -> Hemorrhage builder -> pool energy before burst CDs.",
            group = "Poisons on! Pool energy instead of spamming. Maintain Rupture & Garrote bleeds, build with Hemorrhage, align burst CDs & finishers.",
        },
    },
    SHAMAN = {
        ["Elemental"] = {
            solo  = "Lightning Shield + weapon imbue. Flame Shock -> Lightning Bolt filler -> Chain Lightning/Fire Nova on multi-pulls.",
            group = "Drop requested totems (Wrath/Mana Spring/etc.). Keep Flame Shock active, Chain Lightning & Fire Nova on CD, watch Lightning Bolt mana.",
        },
        ["Enhancement"] = {
            solo  = "Lightning Shield + Windfury Weapon. Call of the Elements totems -> Flame Shock -> Stormstrike on CD -> 5x Maelstrom Lightning Bolt.",
            group = "Drop Windfury/Strength of Earth/Mana Spring totems. Keep Flame Shock up, Stormstrike on CD, spend 5x Maelstrom on Lightning Bolt, weave Earth Shock.",
        },
        ["Restoration"] = {
            solo  = "Lightning Shield + weapon imbue. Flame Shock -> shocks/bolts/swings; heal yourself cleanly between pulls.",
            group = "Drop group totems & Mana Tide when needed. Riptide on CD (+25% next Chain Heal!), Healing Wave ST, Chain Heal after Riptide for AoE.",
        },
    },
    WARLOCK = {
        ["Affliction"] = {
            solo  = "Demon Armor + Spellstone. Keep Corruption, Bane of Agony & Siphon Life up -> channel Wrack (2x ticks!) -> instant Shadow Bolt on Nightfall.",
            group = "Healthstones + Soulstone + assigned Curse! Pre-pull Demonic Sacrifice Imp if specced. Maintain DoTs, channel Wrack, break for Nightfall procs.",
        },
        ["Demonology"] = {
            solo  = "Demon Armor + Soul Link/pet up. Apply Curse + Corruption -> let demon hold aggro -> weave Shadow/Fire filler & Life Tap safely.",
            group = "Healthstones + Soulstone + assigned Curse! Keep Succubus/pet scaling (or Demonic Sacrifice). Bring Spell Lock/Devour Magic utility.",
        },
        ["Destruction"] = {
            solo  = "Demon Armor + Spellstone. Curse/Immolate -> Incinerate filler -> Conflagrate & Shadowburn to finish mobs fast.",
            group = "Healthstones + Soulstone + assigned Curse! Maintain baseline DoTs/curse, spam Incinerate filler, use Conflagrate & Shadowburn on move/execute.",
        },
    },
    WARRIOR = {
        ["Arms"] = {
            solo  = "Battle Stance + Battle Shout. Spearing Strike (+15 Rage/15s) -> Rend (Bloodthrill) -> Mortal Strike > Overpower > Slam. Dump excess in HS.",
            group = "Battle Stance + Battle Shout. Stack 5x Sunder Armor if asked. Save Rage for Mortal Strike, press Overpower procs, dump excess in HS/Cleave.",
        },
        ["Fury"] = {
            solo  = "Berserker Stance + Battle Shout. Keep ~30 Rage for Bloodthirst -> Whirlwind on CD -> dump excess in HS/Cleave. Bandage between pulls.",
            group = "Berserker Stance + Battle Shout/Demo Shout/Sunder. Hold ~30 Rage for Bloodthirst, Whirlwind on CD (even execute), dump surplus in HS/Cleave.",
        },
        ["Protection"] = {
            solo  = "Battle/Defensive Stance + Battle Shout. Shield Slam & Revenge on CD; Shield Block (off-GCD) triggers extra Rage & Revenge.",
            group = "Defensive Stance + Battle/Demo Shout! Shield Block off-GCD, Shield Slam & Revenge on CD, stack 5x Sunder fast. Save Rage for interrupts/CDs.",
        },
    },
}
