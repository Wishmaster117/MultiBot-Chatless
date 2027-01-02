-- Modern strategy catalogue: only audited EveryBar commands are enabled.
local S = {}
MultiBot.ModernStrategies = S
local function L(key) return MultiBot.L("modern." .. key) end
local function row(id, name, scope, route)
    return {id=id, name=name, scope=scope, route=route}
end
local nc = {
    row("food", "food", "N", "strategy"),
    row("loot", "loot", "N", "strategy"),
    row("gather", "gather", "N", "strategy"),
}
local selfCombat = {row("focus", "focus", "C", "strategy")}
local combat = {
    row("focus", "focus", "C", "combat"),
    row("aoe", "aoe", "C", "combat"),
}
local dps = {
    row("avoid_aoe", "avoid aoe", "C", "combat"),
    row("save_mana", "save mana", "C", "combat"),
    row("threat", "threat", "C", "combat"),
    row("behind", "behind", "C", "combat"),
}
local roles = {
    row("dps_assist", "dps assist", "C"),
    row("tank_assist", "tank assist", "C"),
}
-- Audited class-specific legacy controls; routes are enabled class by class.
-- Columns: legacy id, state scope, legacy command token, tooltip key, group key, state tokens.
local classRows = {
    DEATHKNIGHT = {
        {"Unholy", "C", "unholy", "tips.deathknight.presence.unholy", "tips.deathknight.presence.master", {"unholy"}},
        {"Frost", "C", "frost", "tips.deathknight.presence.frost", "tips.deathknight.presence.master", {"frost"}},
        {"Blood", "C", "blood", "tips.deathknight.presence.blood", "tips.deathknight.presence.master", {"blood", "tank"}},
        {"DpsAssist", "C", "dps assist", "tips.deathknight.dps.dpsAssist", "tips.deathknight.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.deathknight.dps.dpsAoe", "tips.deathknight.dps.master", {"dps aoe"}},
        {"FrostAoe", "C", "frost aoe", "tips.deathknight.dps.frostAoe", "tips.deathknight.dps.master", {"frost aoe"}},
        {"UnholyAoe", "C", "unholy aoe", "tips.deathknight.dps.unholyAoe", "tips.deathknight.dps.master", {"unholy aoe"}},
        {"TankAssist", "C", "tank assist", "tips.deathknight.tankAssist", "modern.group_role", {"tank assist"}},
        {"TankFace", "C", "tank face", "tips.tankFace", "modern.group_role", {"tank face"}},
    },
    DRUID = {
        {"Heal", "C", "resto", "tips.druid.heal", "modern.group_role", {"resto"}},
        {"Buff", "N", "buff", "tips.druid.buff", "modern.group_buffs", {"buff"}},
        {"CasterAoe", "C", "aoe", "tips.druid.playbook.casterAoe", "tips.druid.playbook.master", {"aoe"}},
        {"Caster", "C", "balance", "tips.druid.playbook.caster", "tips.druid.playbook.master", {"balance"}},
        {"Cat", "C", "cat", "tips.druid.playbook.cat", "tips.druid.playbook.master", {"cat"}},
        {"Bear", "C", "bear", "tips.druid.playbook.bear", "tips.druid.playbook.master", {"bear"}},
        {"DpsAssist", "C", "dps assist", "tips.druid.dps.dpsAssist", "tips.druid.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.druid.dps.dpsAoe", "tips.druid.dps.master", {"dps aoe"}},
        {"HealerDps", "C", "healer dps", "tips.druid.dps.healerdps", "tips.druid.dps.master", {"healer dps"}},
        {"Dps", "C", "cat", "tips.druid.dps.dps", "tips.druid.dps.master", {"cat"}},
        {"OffHeal", "C", "offheal", "tips.druid.dps.offheal", "tips.druid.dps.master", {"offheal"}},
        {"TankAssist", "C", "tank assist", "tips.druid.tankAssist", "modern.group_role", {"tank assist"}},
        {"Tank", "C", "bear", "tips.druid.tank", "modern.group_role", {"bear"}},
        {"TankFace", "C", "tank face", "tips.tankFace", "modern.group_role", {"tank face"}},
    },
    HUNTER = {
        {"NonCombatNature", "N", "rnature", "tips.hunter.naspect.rnature", "tips.hunter.naspect.master", {"rnature"}},
        {"NonCombatSpeed", "N", "bspeed", "tips.hunter.naspect.bspeed", "tips.hunter.naspect.master", {"bspeed"}},
        {"NonCombatDps", "N", "bdps", "tips.hunter.naspect.bdps", "tips.hunter.naspect.master", {"bdps"}},
        {"CombatNature", "C", "rnature", "tips.hunter.caspect.rnature", "tips.hunter.caspect.master", {"rnature"}},
        {"CombatSpeed", "C", "bspeed", "tips.hunter.caspect.bspeed", "tips.hunter.caspect.master", {"bspeed"}},
        {"CombatDps", "C", "bdps", "tips.hunter.caspect.bdps", "tips.hunter.caspect.master", {"bdps"}},
        {"Aoe", "C", "aoe", "tips.hunter.playbook.aoe", "tips.hunter.playbook.master", {"aoe"}},
        {"BeastMastery", "C", "bm", "tips.hunter.playbook.bm", "tips.hunter.playbook.master", {"bm"}},
        {"Marksmanship", "C", "mm", "tips.hunter.playbook.mm", "tips.hunter.playbook.master", {"mm"}},
        {"Survival", "C", "surv", "tips.hunter.playbook.surv", "tips.hunter.playbook.master", {"surv"}},
        {"DpsAssist", "C", "dps assist", "tips.hunter.dps.dpsAssist", "tips.hunter.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.hunter.dps.dpsAoe", "tips.hunter.dps.master", {"dps aoe"}},
        {"TrapWeave", "C", "trap weave", "tips.hunter.trapweave", "tips.hunter.dps.master", {"trap weave"}},
        {"TankAssist", "C", "tank assist", "tips.hunter.tankAssist", "modern.group_role", {"tank assist"}},
    },
    MAGE = {
        {"NonCombatMana", "N", "bmana", "tips.mage.buff.bmana", "tips.mage.buff.master", {"bmana"}},
        {"NonCombatDps", "N", "bdps", "tips.mage.buff.bdps", "tips.mage.buff.master", {"bdps"}},
        {"Aoe", "C", "aoe", "tips.mage.playbook.aoe", "tips.mage.playbook.master", {"aoe"}},
        {"Arcane", "C", "arcane", "tips.mage.playbook.arcane", "tips.mage.playbook.master", {"arcane"}},
        {"Frost", "C", "frost", "tips.mage.playbook.frost", "tips.mage.playbook.master", {"frost"}},
        {"Fire", "C", "fire", "tips.mage.playbook.fire", "tips.mage.playbook.master", {"fire"}},
        {"FrostFire", "C", "frostfire", "tips.mage.playbook.frostfire", "tips.mage.playbook.master", {"frostfire"}},
        {"Firestarter", "C", "firestarter", "tips.mage.playbook.firestarter", "tips.mage.playbook.master", {"firestarter"}},
        {"DpsAssist", "C", "dps assist", "tips.mage.dps.dpsAssist", "tips.mage.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.mage.dps.dpsAoe", "tips.mage.dps.master", {"dps aoe"}},
        {"TankAssist", "C", "tank assist", "tips.mage.tankAssist", "modern.group_role", {"tank assist"}},
    },
    PALADIN = {
        {"Heal", "C", "heal", "tips.paladin.heal", "modern.group_role", {"holy", "heal"}},
        {"SealHealth", "N", "bsanc", "tips.paladin.seal.bhealth", "tips.paladin.seal.master", {"bsanc"}},
        {"SealMana", "N", "bwisdom", "tips.paladin.seal.bmana", "tips.paladin.seal.master", {"bwisdom"}},
        {"SealStats", "N", "bkings", "tips.paladin.seal.bstats", "tips.paladin.seal.master", {"bkings"}},
        {"SealDps", "N", "bmight", "tips.paladin.seal.bdps", "tips.paladin.seal.master", {"bmight"}},
        {"NonCombatSpeed", "N", "bspeed", "tips.paladin.naura.bspeed", "tips.paladin.naura.master", {"bspeed"}},
        {"NonCombatFire", "N", "rfire", "tips.paladin.naura.rfire", "tips.paladin.naura.master", {"rfire"}},
        {"NonCombatFrost", "N", "rfrost", "tips.paladin.naura.rfrost", "tips.paladin.naura.master", {"rfrost"}},
        {"NonCombatShadow", "N", "rshadow", "tips.paladin.naura.rshadow", "tips.paladin.naura.master", {"rshadow"}},
        {"NonCombatDamage", "N", "baoe", "tips.paladin.naura.baoe", "tips.paladin.naura.master", {"baoe"}},
        {"NonCombatArmor", "N", "barmor", "tips.paladin.naura.barmor", "tips.paladin.naura.master", {"barmor"}},
        {"NonCombatCast", "N", "bcast", "tips.paladin.naura.bcast", "tips.paladin.naura.master", {"bcast"}},
        {"CombatSpeed", "C", "bspeed", "tips.paladin.caura.bspeed", "tips.paladin.caura.master", {"bspeed"}},
        {"CombatFire", "C", "rfire", "tips.paladin.caura.rfire", "tips.paladin.caura.master", {"rfire"}},
        {"CombatFrost", "C", "rfrost", "tips.paladin.caura.rfrost", "tips.paladin.caura.master", {"rfrost"}},
        {"CombatShadow", "C", "rshadow", "tips.paladin.caura.rshadow", "tips.paladin.caura.master", {"rshadow"}},
        {"CombatDamage", "C", "baoe", "tips.paladin.caura.baoe", "tips.paladin.caura.master", {"baoe"}},
        {"CombatArmor", "C", "barmor", "tips.paladin.caura.barmor", "tips.paladin.caura.master", {"barmor"}},
        {"CombatCast", "C", "bcast", "tips.paladin.caura.bcast", "tips.paladin.caura.master", {"bcast"}},
        {"DpsAssist", "C", "dps assist", "tips.paladin.dps.dpsAssist", "tips.paladin.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.paladin.dps.dpsAoe", "tips.paladin.dps.master", {"dps aoe"}},
        {"Dps", "C", "dps", "tips.paladin.dps.dps", "tips.paladin.dps.master", {"ret", "dps"}},
        {"OffHeal", "C", "offheal", "tips.paladin.dps.offheal", "tips.paladin.dps.master", {"offheal"}},
        {"HealerDps", "C", "healer dps", "tips.paladin.dps.healerdps", "tips.paladin.dps.master", {"healer dps"}},
        {"TankAssist", "C", "tank assist", "tips.paladin.tankAssist", "modern.group_role", {"tank assist"}},
        {"Tank", "C", "tank", "tips.paladin.tank", "modern.group_role", {"prot", "tank"}},
        {"TankFace", "C", "tank face", "tips.tankFace", "modern.group_role", {"tank face"}},
    },
    PRIEST = {
        {"Heal", "C", "heal", "tips.priest.heal", "modern.group_role", {"disc", "heal"}},
        {"Buff", "N", "buff", "tips.priest.buff", "modern.group_buffs", {"buff"}},
        {"ShadowDebuff", "C", "shadow debuff", "tips.priest.playbook.shadowDebuff", "tips.priest.playbook.master", {"shadow debuff"}},
        {"ShadowAoe", "C", "shadow aoe", "tips.priest.playbook.shadowAoe", "tips.priest.playbook.master", {"shadow aoe"}},
        {"Shadow", "C", "shadow", "tips.priest.playbook.shadow", "tips.priest.playbook.master", {"shadow"}},
        {"HolyHeal", "C", "holy heal", "tips.priest.playbook.holyheal", "tips.priest.playbook.master", {"holy heal"}},
        {"HolyDps", "C", "holy dps", "tips.priest.playbook.holydps", "tips.priest.playbook.master", {"holy dps"}},
        {"ShadowRes", "N", "rshadow", "tips.priest.playbook.rshadow", "tips.priest.playbook.master", {"rshadow"}},
        {"DpsAssist", "C", "healer dps", "tips.priest.dps.dpsAssist", "tips.priest.dps.master", {"healer dps"}},
        {"DpsDebuff", "C", "shadow debuff", "tips.priest.dps.dpsDebuff", "tips.priest.dps.master", {"shadow debuff"}},
        {"DpsAoe", "C", "dps aoe", "tips.priest.dps.dpsAoe", "tips.priest.dps.master", {"dps aoe"}},
        {"Dps", "C", "shadow", "tips.priest.dps.dps", "tips.priest.dps.master", {"shadow"}},
        {"TankAssist", "C", "tank assist", "tips.priest.tankAssist", "modern.group_role", {"tank assist"}},
    },
    ROGUE = {
        {"DpsAssist", "C", "dps assist", "tips.rogue.dps.dpsAssist", "tips.rogue.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.rogue.dps.dpsAoe", "tips.rogue.dps.master", {"dps aoe"}},
        {"Dps", "C", "dps", "tips.rogue.dps.dps", "tips.rogue.dps.master", {"combat", "assassin"}},
        {"Stealth", "N", "stealth", "tips.rogue.dps.stealth", "tips.rogue.dps.master", {"stealth"}},
        {"Stealthed", "C", "stealthed", "tips.rogue.dps.stealthed", "tips.rogue.dps.master", {"stealthed"}},
        {"Boost", "C", "boost", "tips.rogue.dps.boost", "tips.rogue.dps.master", {"boost"}},
        {"TankAssist", "C", "tank assist", "tips.rogue.tankAssist", "modern.group_role", {"tank assist"}},
    },
    SHAMAN = {
        {"Aoe", "C", "aoe", "tips.shaman.playbook.aoe", "tips.shaman.playbook.master", {"aoe"}},
        {"Restoration", "C", "resto", "tips.shaman.playbook.resto", "tips.shaman.playbook.master", {"resto"}},
        {"Elemental", "C", "ele", "tips.shaman.playbook.ele", "tips.shaman.playbook.master", {"ele"}},
        {"Enhancement", "C", "enh", "tips.shaman.playbook.enh", "tips.shaman.playbook.master", {"enh"}},
        {"DpsAssist", "C", "dps assist", "tips.shaman.dps.dpsAssist", "tips.shaman.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.shaman.dps.dpsAoe", "tips.shaman.dps.master", {"dps aoe"}},
        {"HealerDps", "C", "healer dps", "tips.shaman.dps.healerdps", "tips.shaman.dps.master", {"healer dps"}},
        {"TankAssist", "C", "tank assist", "tips.shaman.tankAssist", "modern.group_role", {"tank assist"}},
        {"Cure", "C", "cure", "tips.shaman.playbook.cure", "tips.shaman.playbook.master", {"cure"}},
    },
    WARLOCK = {
        {"DpsAssist", "C", "dps assist", "tips.warlock.dps.dpsAssist", "tips.warlock.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.warlock.dps.dpsAoe", "tips.warlock.dps.master", {"dps aoe"}},
        {"MetaMelee", "C", "meta melee", "tips.warlock.dps.metamelee", "tips.warlock.dps.master", {"meta melee"}},
        {"TankAssist", "C", "tank assist", "tips.warlock.tankAssist", "modern.group_role", {"tank assist"}},
        {"Tank", "C", "tank", "tips.warlock.tank", "modern.group_role", {"tank"}},
        {"StoneSpellstone", "N", "spellstone", "tips.warlock.stones.spellstone", "tips.warlock.stones.master", {"spellstone"}},
        {"StoneFirestone", "N", "firestone", "tips.warlock.stones.firestone", "tips.warlock.stones.master", {"firestone"}},
        {"SSSelf", "N", "ss self", "tips.warlock.soulstones.self", "tips.warlock.soulstones.masterbutton", {"ss self"}},
        {"SSMaster", "N", "ss master", "tips.warlock.soulstones.master", "tips.warlock.soulstones.masterbutton", {"ss master"}},
        {"SSTank", "N", "ss tank", "tips.warlock.soulstones.tank", "tips.warlock.soulstones.masterbutton", {"ss tank"}},
        {"SSHealer", "N", "ss healer", "tips.warlock.soulstones.healer", "tips.warlock.soulstones.masterbutton", {"ss healer"}},
        {"PetImp", "N", "imp", "tips.warlock.pets.imp", "tips.warlock.pets.master", {"imp"}},
        {"PetVoidwalker", "N", "voidwalker", "tips.warlock.pets.voidwalker", "tips.warlock.pets.master", {"voidwalker"}},
        {"PetSuccubus", "N", "succubus", "tips.warlock.pets.succubus", "tips.warlock.pets.master", {"succubus"}},
        {"PetFelhunter", "N", "felhunter", "tips.warlock.pets.felhunter", "tips.warlock.pets.master", {"felhunter"}},
        {"PetFelguard", "N", "felguard", "tips.warlock.pets.felguard", "tips.warlock.pets.master", {"felguard"}},
        {"CurseAgony", "C", "curse of agony", "tips.warlock.curses.agony", "tips.warlock.curses.master", {"curse of agony"}},
        {"CurseElements", "C", "curse of elements", "tips.warlock.curses.elements", "tips.warlock.curses.master", {"curse of elements"}},
        {"CurseExhaustion", "C", "curse of exhaustion", "tips.warlock.curses.exhaustion", "tips.warlock.curses.master", {"curse of exhaustion"}},
        {"CurseDoom", "C", "curse of doom", "tips.warlock.curses.doom", "tips.warlock.curses.master", {"curse of doom"}},
        {"CurseWeakness", "C", "curse of weakness", "tips.warlock.curses.weakness", "tips.warlock.curses.master", {"curse of weakness"}},
        {"CurseTongues", "C", "curse of tongues", "tips.warlock.curses.tongues", "tips.warlock.curses.master", {"curse of tongues"}},
    },
    WARRIOR = {
        {"DpsAssist", "C", "dps assist", "tips.warrior.dps.dpsAssist", "tips.warrior.dps.master", {"dps assist"}},
        {"DpsAoe", "C", "dps aoe", "tips.warrior.dps.dpsAoe", "tips.warrior.dps.master", {"dps aoe"}},
        {"TankAssist", "C", "tank assist", "tips.warrior.tankAssist", "modern.group_role", {"tank assist"}},
        {"Tank", "C", "tank", "tips.warrior.tank", "modern.group_role", {"prot", "tank"}},
        {"TankFace", "C", "tank face", "tips.tankFace", "modern.group_role", {"tank face"}},
    },
}

-- UI-04C1: native PaladinResistanceStrategyFactoryInternal siblings.
-- Same seven canonical names in each scope; the native Engine removes the
-- sibling strategies on activation. No client-side multi-command sequence.
local paladinAuraNames = {
    bspeed=true, rfire=true, rfrost=true, rshadow=true,
    baoe=true, barmor=true, bcast=true,
}
local function isPaladinAura(class, data)
    return class == "PALADIN" and paladinAuraNames[data[3]] == true
        and ((data[2] == "N" and data[5] == "tips.paladin.naura.master")
            or (data[2] == "C" and data[5] == "tips.paladin.caura.master"))
end

-- UI-04C2: native Paladin sibling families (factory keys and aliases).
-- Healer DPS belongs to the non-sibling PaladinStrategyFactoryInternal;
-- Tank Face is a generic independent strategy. Do not copy legacy
-- presentation-only setDisable calls into server mutations.
local paladinBlessingNames = {bsanc=true, bwisdom=true, bkings=true, bmight=true}
local paladinRoleNames = {prot=true, tank=true, ret=true, dps=true, holy=true, heal=true, offheal=true}
local assistNames = {["dps assist"]=true, ["dps aoe"]=true, ["tank assist"]=true}

local function paladinRule(class, data)
    if class ~= "PALADIN" then return false end
    if isPaladinAura(class,data) then return true,paladinAuraNames end
    local name,scope = data[3],data[2]
    if scope == "N" and data[5] == "tips.paladin.seal.master" and paladinBlessingNames[name] then
        return true,paladinBlessingNames
    end
    if scope == "C" then
        if paladinRoleNames[name] then return true,paladinRoleNames end
        if assistNames[name] then return true,assistNames end
        if name == "healer dps" or name == "tank face" then return true end
    end
    return false
end

-- UI-06A: the native Warrior combat role factory owns the prot/tank,
-- arms and fury siblings. Only the Legacy Tank control is exposed;
-- no stance buttons or arbitrary strategy names are introduced.
local warriorRoleNames = {prot=true, tank=true, arms=true, fury=true}
local function warriorRule(class, data)
    if class ~= "WARRIOR" or data[2] ~= "C" then return false end
    local name=data[3]
    if assistNames[name] then return true,assistNames end
    if name == "tank" then return true,warriorRoleNames end
    if name == "tank face" then return true end
    return false
end

-- UI-06B: native DK combat siblings are blood/tank, frost, unholy.
-- Frost AOE and Unholy AOE live in a non-sibling factory, independently
-- of the generic assist family; Legacy visual setDisable is not a mutation.
local dkRoleNames = {blood=true, tank=true, frost=true, unholy=true}
local function deathKnightRule(class, data)
    if class ~= "DEATHKNIGHT" or data[2] ~= "C" then return false end
    local name=data[3]
    if dkRoleNames[name] then return true,dkRoleNames end
    if assistNames[name] then return true,assistNames end
    if name == "frost aoe" or name == "unholy aoe" or name == "tank face" then return true end
    return false
end

-- UI-06C1: native Hunter aspect siblings are exclusive within each state.
-- Hunter spec strategies are NOT native siblings. Reuse Legacy's explicit
-- three-operation selection, including reselecting an already-active role.
local hunterAspectNames = {rnature=true, bspeed=true, bdps=true}
local hunterRoleNames = {bm=true, mm=true, surv=true}
local hunterRoleChanges = {
    bm="-mm,-surv,+bm", mm="-bm,-surv,+mm", surv="-bm,-mm,+surv",
}
local function hunterRule(class, data)
    if class ~= "HUNTER" then return false end
    local name,scope = data[3],data[2]
    if hunterAspectNames[name] then return true,hunterAspectNames end
    if scope ~= "C" then return false end
    if hunterRoleNames[name] then return true,hunterRoleNames,hunterRoleChanges[name] end
    if assistNames[name] then return true,assistNames end
    if name == "aoe" or name == "trap weave" then return true end
    return false
end

-- UI-06D: the Bridge resolves the Legacy DPS alias to combat/assassin.
-- Only native assist siblings are exclusive. Stealth (N), stealthed (C)
-- and boost are separate strategies; Legacy button greying is not a mutation.
local function rogueRule(class, data)
    if class ~= "ROGUE" then return false end
    local name,scope = data[3],data[2]
    if scope == "N" then return name == "stealth" end
    if scope ~= "C" then return false end
    if assistNames[name] then return true,assistNames end
    return name == "dps" or name == "stealthed" or name == "boost"
end

local function isSelf(item)
    local player = UnitName("player")
    return item and type(player) == "string" and string.lower(item.name) == string.lower(player)
end

-- Extract only the existing translated EveryBar title, not its click instructions.
-- Missing legacy translations have modern-only equivalents in all eight locales.
local titleOverrides = {
    ["tips.paladin.caura.bcast"]="modern.catalog_aura_concentration",
    ["tips.paladin.naura.bcast"]="modern.catalog_aura_concentration",
    ["tips.paladin.caura.baoe"]="modern.catalog_aura_damage",
    ["tips.paladin.naura.baoe"]="modern.catalog_aura_damage",
    ["tips.deathknight.presence.unholy"]="modern.catalog_unholy",
}
local function localizedTitle(key, fallback)
    local value = MultiBot.L(titleOverrides[key] or key)
    if type(value) ~= "string" or value == "" or value == key then value=fallback or key end
    value=value:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    value=value:match("^[^\r\n]+") or fallback or key
    return (value:gsub("|","||"):gsub("[%c]"," "))
end
function S.Title(def)
    if def.raw then return (def.name:gsub("|","||"):gsub("[%c]"," ")) end
    return localizedTitle(def.labelKey or ("modern.str_"..def.id),def.name)
end
function S.GroupTitle(group)
    return localizedTitle(group.title)
end

local function scopeState(entry, scope)
    if type(entry) ~= "table" then return nil end
    if scope == "N" then return entry.normal end
    if scope == "C" then return entry.combat end
end
local function normalized(token)
    return (token:gsub("^%s+",""):gsub("%s+$",""):gsub("%s+"," "):lower())
end
local function addGroup(groups, byTitle, title, def)
    local group=byTitle[title]
    if not group then
        group={title=title,rows={}}
        groups[#groups+1]=group
        byTitle[title]=group
    end
    group.rows[#group.rows+1]=def
end
local function addOther(groups, index, entry, scope)
    local raw=scopeState(entry,scope)
    if type(raw)~="string" then return end
    local known={}
    for _,group in ipairs(groups) do
        for _,def in ipairs(group.rows) do
            for _,token in ipairs(def.tokens or {def.name}) do known[normalized(token)]=true end
        end
    end
    for value in raw:gmatch("([^,]+)") do
        local token=normalized(value)
        if token~="" and not known[token] then
            known[token]=true
            addGroup(groups,index,"modern.group_other_active",
                {id="raw:"..scope..":"..token, name=token,scope=scope,raw=true})
        end
    end
end
function S.Groups(item,entry)
    local left,right,leftIndex,rightIndex={},{},{},{}
    if not item then return left,right end
    local self=isSelf(item)
    local class=string.upper(tostring(item.button.class or "")):gsub("[%s_]","")
    for _,def in ipairs(nc) do addGroup(left,leftIndex,"modern.group_auto",def) end
    for _,def in ipairs(self and selfCombat or combat) do
        -- Hunter owns its single AOE control in the class playbook.
        if class ~= "HUNTER" or def.name ~= "aoe" then
            addGroup(right,rightIndex,"modern.group_combat",def)
        end
    end
    local auditedClass = class == "PALADIN" or class == "WARRIOR" or class == "DEATHKNIGHT" or class == "HUNTER" or class == "ROGUE"
    if not self and not auditedClass then
        for _,def in ipairs(roles) do addGroup(right,rightIndex,"modern.group_role",def) end
    end
    -- Audited class rows own their assists; skip duplicate
    -- generic read-only rows above. Other classes keep the existing catalogue.
    for _,data in ipairs(classRows[class] or {}) do
        local def={id=class..":"..data[1],scope=data[2],name=data[3],
            labelKey=data[4],tokens=data[6]}
        local enabled,family,selectChanges = paladinRule(class,data)
        if class == "WARRIOR" then enabled,family = warriorRule(class,data) end
        if class == "DEATHKNIGHT" then enabled,family = deathKnightRule(class,data) end
        if class == "HUNTER" then enabled,family,selectChanges = hunterRule(class,data) end
        if class == "ROGUE" then enabled,family = rogueRule(class,data) end
        if enabled then
            def.route,def.strictAck,def.exclusiveFamily = "strategy",true,family
            def.selectChanges = selectChanges
        end
        local groups,index=right,rightIndex
        if def.scope=="N" then groups,index=left,leftIndex end
        local title = data[5]
        if enabled and title == "modern.group_role" then title = "modern.group_role_controls" end
        addGroup(groups,index,title,def)
    end
    if classRows[class] then
        local dpsTitle="tips."..class:lower()..".dps.master"
        for _,def in ipairs(dps) do
            local display=def
            if self or class == "WARRIOR" or class == "DEATHKNIGHT" or class == "HUNTER" or class == "ROGUE" then
                display={id=def.id,name=def.name,scope=def.scope}
                if auditedClass then
                    display.route,display.strictAck = "strategy",true
                end
            end
            addGroup(right,rightIndex,dpsTitle,display)
        end
    end
    -- Only active tokens that are not represented in this scope are added;
    -- unknown names are never exposed to any command dispatcher.
    addOther(left,leftIndex,entry,"N")
    addOther(right,rightIndex,entry,"C")
    return left,right
end
-- Configuration is a projection of the audited catalogue, not a list of
-- active server tokens. Keep implemented controls visible even when the
-- current bot state or bridge does not allow mutation (CanChange handles it).
function S.ConfigurationGroups(item)
    local left,right = S.Groups(item)
    local function configurable(groups)
        local result = {}
        for _,group in ipairs(groups) do
            local rows = {}
            for _,def in ipairs(group.rows) do
                if def.route == "strategy" or def.route == "combat" then
                    rows[#rows+1] = def
                end
            end
            if #rows > 0 then
                result[#result+1] = {title=group.title,rows=rows}
            end
        end
        return result
    end
    return configurable(left),configurable(right)
end
local function find(item, id)
    local left,right = S.Groups(item)
    for _, groups in ipairs({left,right}) do
        for _, group in ipairs(groups) do
            for _, def in ipairs(group.rows) do
                if def.id == id then return def end
            end
        end
    end
end
function S.Active(def, entry)
    local raw=scopeState(entry,def.scope)
    if type(raw)~="string" or type(MultiBot.hasStrategy)~="function" then return nil end
    for _,token in ipairs(def.tokens or {def.name}) do
        if MultiBot.hasStrategy(raw,token) then return true end
    end
    return false
end
-- Confirm activation only when the selected strategy is active and all
-- sibling strategies in the native family are absent in the same scope.
-- The selected role may be stored under its canonical name or legacy alias.
-- Deactivation confirms only absence of the selected strategy.
local function mutationMatches(p, entry)
    if S.Active(p.def,entry) ~= p.expected then return false end
    local family = p.def.exclusiveFamily
    if not family or not p.expected then return true end
    local own = {}
    for _,token in ipairs(p.def.tokens or {p.def.name}) do own[token] = true end
    local raw = scopeState(entry,p.def.scope)
    for name in pairs(family) do
        if not own[name] and MultiBot.hasStrategy(raw,name) then return false end
    end
    return true
end
local pending, messages = {}, {}
local function key(item) return string.lower(item.name) end
local function busy(item)
    local bridge = MultiBot.bridge
    if not bridge then return true end
    if isSelf(item) then return next(bridge.selfStrategyCommands or {}) ~= nil end
    for _, command in pairs(bridge.strategyMutationCommands or {}) do
        if type(command) == "table" and (command.scope ~= "BOT"
            or string.lower(tostring(command.target or "")) == key(item)) then return true end
    end
    return false
end
-- No periodic requests: one refresh for a user action, existing STATE cache
-- remains authoritative. Never treat transport success as strategy success.
local function request(p)
    local bridge, comm = MultiBot.bridge, MultiBot.Comm
    if bridge ~= p.bridge or not bridge.connected or bridge.connectionGeneration ~= p.generation then return false end
    if p.self then return comm.RequestSelfStrategyState() end
    return comm.RequestState(p.name)
end
local function finish(k, p, message)
    if pending[k] ~= p then return end
    pending[k] = nil
    messages[k] = {text=message, untilTime=GetTime()+8}
end
function S.Update()
    for k,p in pairs(pending) do
        local bridge = MultiBot.bridge
        if bridge ~= p.bridge or bridge.connected ~= true or bridge.connectionGeneration ~= p.generation then
            finish(k,p,"mutation_failed")
        elseif p.waitState then
            local entry = MultiBot.GetCachedBridgeState(p.name)
            if entry and entry ~= p.before and tonumber(entry.lastUpdateAt)
                and tonumber(entry.lastUpdateAt) >= p.requestedAt and mutationMatches(p,entry) then
                finish(k,p,"mutation_confirmed")
            elseif GetTime() >= p.deadline then
                finish(k,p,"mutation_unconfirmed")
            end
        elseif GetTime() >= p.deadline then
            finish(k,p,"mutation_unconfirmed")
        end
    end
    for k,m in pairs(messages) do if GetTime() >= m.untilTime then messages[k] = nil end end
end
function S.Status(item)
    if not item then return "" end
    local p, m = pending[key(item)], messages[key(item)]
    if p then return L("pending") end
    return m and L(m.text) or ""
end
function S.CanChange(item, def, entry)
    local bridge, comm = MultiBot.bridge, MultiBot.Comm
    if not item or not entry or not def or not def.route or not bridge or bridge.connected ~= true
        or not comm or pending[key(item)] or busy(item)
        or S.Active(def,entry) == nil then return false end
    if def.strictAck then
        -- Require the framed state protocol and a recent authoritative entry.
        -- UI-04B2A refreshes the selected bot after 15 seconds of staleness.
        local stamp, now = tonumber(entry.lastUpdateAt), GetTime()
        if bridge.capabilitiesResolved ~= true or bridge.stateFramingCapable ~= true
            or not stamp or stamp > now or now-stamp > 20
            or MultiBot.GetCachedBridgeState(item.name) ~= entry then return false end
    end
    if isSelf(item) then
        return def.route=="strategy" and bridge.selfBotCapable==true and bridge.selfStrategyCapable==true
            and bridge.selfBotLastActive==true and type(comm.RunSelfStrategyCommand)=="function"
            and bridge.stateFramingCapable==true and type(comm.RequestSelfStrategyState)=="function"
    end
    if type(comm.RequestState) ~= "function" then return false end
    if def.route=="combat" then return type(comm.RunCombatCommand)=="function" end
    return bridge.strategyMutationCapable==true and type(comm.RunStrategyCommand)=="function"
end
function S.Toggle(item, entry, id, wasActive)
    local def = find(item,id)
    if not S.CanChange(item,def,entry) or S.Active(def,entry) ~= wasActive then return false end
    local bridge, comm = MultiBot.bridge, MultiBot.Comm
    local k, now = key(item), GetTime()
    local p = {name=item.name, self=isSelf(item), bridge=bridge, generation=bridge.connectionGeneration,
        def=def, expected=def.selectChanges ~= nil or not wasActive, before=entry, deadline=now+15}
    local change = def.selectChanges or ((wasActive and "-" or "+") .. def.name)
    pending[k],messages[k] = p,nil
    local function confirm()
        if pending[k] ~= p then return end
        if MultiBot.bridge ~= bridge or bridge.connected ~= true or bridge.connectionGeneration ~= p.generation then
            finish(k,p,"mutation_failed"); return
        end
        p.before = MultiBot.GetCachedBridgeState(p.name)
        p.requestedAt, p.deadline, p.waitState = GetTime(),GetTime()+12,true
        request(p)
    end
    local function ack(result)
        if pending[k] ~= p then return end
        if type(result) ~= "table" or result.status ~= "ok" then
            finish(k,p,"mutation_failed"); request(p); return
        end
        -- Comm already correlates tokens; insist on exactly one successful
        -- BOT target, or the matching SELF scope, for an audited class strategy.
        if def.strictAck and (result.stateScope ~= def.scope
            or (not p.self and (result.scope ~= "BOT"
                or string.lower(tostring(result.target or "")) ~= k
                or result.matched ~= 1 or result.succeeded ~= 1 or result.failed ~= 0))) then
            finish(k,p,"mutation_failed"); request(p); return
        end
        confirm()
    end
    local sent
    if p.self then sent = comm.RunSelfStrategyCommand(def.scope,change,ack)
    elseif def.route=="strategy" then sent = comm.RunStrategyCommand("BOT",item.name,def.scope,change,ack)
    else
        sent = comm.RunCombatCommand("BOT",item.name,"co "..change)
        if sent then confirm() end
    end
    if not sent then finish(k,p,"mutation_failed"); return false end
    return true
end
