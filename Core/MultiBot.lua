MultiBot = CreateFrame("Frame", nil, UIParent)

local function ensureValue(root, key, defaultValue)
  if root[key] == nil then
    root[key] = defaultValue
  end
  return root[key]
end

local aceConsole = LibStub and LibStub("AceConsole-3.0", true)
local aceAddon = LibStub and LibStub("AceAddon-3.0", true)
if aceConsole then
  aceConsole:Embed(MultiBot)
end

ensureValue(MultiBot, "_registeredCommands", {})
ensureValue(MultiBot, "_coreEventsRegistered", false)
ensureValue(MultiBot, "_initEventsRegistered", false)

local CORE_EVENTS = {
  "WORLD_MAP_UPDATE",
  "PLAYER_ENTERING_WORLD",
  "GROUP_ROSTER_UPDATE",
  "PARTY_MEMBERS_CHANGED",
  "RAID_ROSTER_UPDATE",
  "UNIT_PET",
  "PLAYER_TARGET_CHANGED",
  "PLAYER_LOGOUT",
  "CHAT_MSG_WHISPER",
  "CHAT_MSG_SYSTEM",
  "CHAT_MSG_ADDON",
  "CHAT_MSG_LOOT",
  "QUEST_COMPLETE",
  "QUEST_LOG_UPDATE",
  "TRADE_CLOSED",
  "INSPECT_READY",
  "CHAT_MSG_PARTY",
  "CHAT_MSG_RAID",
}

local INIT_EVENTS = { "ADDON_LOADED", "PLAYER_REGEN_ENABLED" }
local LIFECYCLE_BRIDGE_NAME = "MultiBotLifecycleBridge"

local function normalizeTextToken(value)
  if type(value) ~= "string" then return nil end
  local cleaned = value:gsub("^%s+", ""):gsub("%s+$", "")
  if cleaned == "" then return nil end
  return cleaned
end

local function normalizeAlias(alias)
  local cleaned = normalizeTextToken(alias)
  if not cleaned then return nil end
  cleaned = cleaned:gsub("^/+", "")
  if cleaned == "" then return nil end
  return string.upper(cleaned)
end

local function normalizeCommandName(name)
  local cleaned = normalizeTextToken(tostring(name or "MULTIBOT")) or "MULTIBOT"
  return string.upper(cleaned)
end

local function registerNativeSlashAlias(commandName, aliasIndex, lowerAlias, handler)
  _G["SLASH_" .. commandName .. tostring(aliasIndex)] = "/" .. lowerAlias
  SlashCmdList = SlashCmdList or {}
  SlashCmdList[commandName] = handler
end

local function createAliasRegistrar(commandName, handler, registerWithAce)
  if registerWithAce then
    return function(aliasIndex, normalizedAlias)
      MultiBot:RegisterChatCommand(string.lower(normalizedAlias), handler)
    end
  end

  return function(aliasIndex, normalizedAlias)
    registerNativeSlashAlias(commandName, aliasIndex, string.lower(normalizedAlias), handler)
  end
end

local function collectNormalizedAliases(aliases)
  local normalizedAliases = {}
  local seen = {}

  for _, alias in ipairs(aliases) do
    local normalized = normalizeAlias(alias)
    if normalized and not seen[normalized] then
      seen[normalized] = true
      normalizedAliases[#normalizedAliases + 1] = normalized
    end
  end

  return normalizedAliases
end

local function buildCommandRegistrationContext(name, handler, aliases)
  if type(handler) ~= "function" or type(aliases) ~= "table" then
    return nil
  end

  local commandName = normalizeCommandName(name)
  local registeredAliases = ensureValue(MultiBot._registeredCommands, commandName, {})

  local registerAlias = createAliasRegistrar(commandName, handler, type(MultiBot.RegisterChatCommand) == "function")

  return {
    commandName = commandName,
    aliases = collectNormalizedAliases(aliases),
    registeredAliases = registeredAliases,
    registerAlias = registerAlias,
  }
end

local function registerCommandAliasesFromContext(context)
  for aliasIndex, normalized in ipairs(context.aliases) do
    if not context.registeredAliases[normalized] then
      context.registerAlias(aliasIndex, normalized)
      context.registeredAliases[normalized] = true
    end
  end
end

function MultiBot.RegisterCommandAliases(name, handler, aliases)
  local context = buildCommandRegistrationContext(name, handler, aliases)
  if not context then return end
  registerCommandAliasesFromContext(context)
end

local MAIN_VISIBILITY_EXCLUDED_FRAMES = {
  ShamanQuick = true,
  HunterQuick = true,
}

function MultiBot.ShouldAffectMainVisibility(frameKey)
  return not MAIN_VISIBILITY_EXCLUDED_FRAMES[frameKey]
end

local function setFrameVisibility(frame, visible)
  if not frame or not frame.Show or not frame.Hide then return end
  if visible then
    frame:Show()
  else
    frame:Hide()
  end
end

local function applyMainVisibility(frames, visible)
  for frameKey, frame in pairs(frames or {}) do
    if MultiBot.ShouldAffectMainVisibility(frameKey) then
      setFrameVisibility(frame, visible)
    end
  end
end

local function ensureSavedVariables()
  MultiBotSave = ensureValue(_G, "MultiBotSave", {})
  MultiBotGlobalSave = ensureValue(_G, "MultiBotGlobalSave", {})
  return MultiBotSave, MultiBotGlobalSave
end

local MINIMAP_CONFIG_MIGRATION_VERSION = 1
local STRATA_LEVEL_MIGRATION_VERSION = 1
local MAIN_VISIBLE_MIGRATION_VERSION = 1
local QUICK_FRAME_POSITIONS_MIGRATION_VERSION = 1
local HUNTER_PET_STANCE_MIGRATION_VERSION = 1
local FAVORITES_MIGRATION_VERSION = 1
local GLOBAL_BOT_STORE_MIGRATION_VERSION = 1

local GLOBAL_BOT_STORE_MIGRATION_KEY = "globalBotStoreVersion"
local MINIMAP_CONFIG_MIGRATION_KEY = "minimapConfigVersion"
local STRATA_LEVEL_MIGRATION_KEY = "strataLevelVersion"
local MAIN_VISIBLE_MIGRATION_KEY = "mainVisibleVersion"
local QUICK_FRAME_POSITIONS_MIGRATION_KEY = "quickFramePositionsVersion"
local HUNTER_PET_STANCE_MIGRATION_KEY = "hunterPetStanceVersion"
local FAVORITES_MIGRATION_KEY = "favoritesVersion"

local function getUiMigrationStore()
  if not (MultiBot.Store and MultiBot.Store.GetMigrationStore) then
    return nil
  end
  return MultiBot.Store.GetMigrationStore()
end

local function shouldSyncLegacyUiState(versionKey, targetVersion)
  local migrations = getUiMigrationStore()
  if not migrations then
    return true
  end

  local version = migrations[versionKey]
  return type(version) ~= "number" or version < targetVersion
end

local function markLegacyUiStateMigrated(versionKey, targetVersion)
  local migrations = MultiBot.Store and MultiBot.Store.EnsureMigrationStore and MultiBot.Store.EnsureMigrationStore()
  if not migrations then
    return
  end

  migrations[versionKey] = targetVersion
end

function MultiBot.GetProfileMigrationStore()
  return getUiMigrationStore()
end

function MultiBot.ShouldSyncLegacyState(versionKey, targetVersion)
  return shouldSyncLegacyUiState(versionKey, targetVersion)
end

function MultiBot.MarkLegacyStateMigrated(versionKey, targetVersion)
  markLegacyUiStateMigrated(versionKey, targetVersion)
end

local function getLegacyGlobalBotStore()
  local _, globalSave = ensureSavedVariables()
  return globalSave
end

local function isGlobalBotRosterEntry(value)
  return MultiBot.Store
    and MultiBot.Store.IsValidGlobalBotRosterEntry
    and MultiBot.Store.IsValidGlobalBotRosterEntry(value)
end

local function migrateLegacyGlobalBotStoreIfNeeded(store, legacyStore)
  if not store or not shouldSyncLegacyUiState(GLOBAL_BOT_STORE_MIGRATION_KEY, GLOBAL_BOT_STORE_MIGRATION_VERSION) then
    return
  end

  for botName, value in pairs(legacyStore or {}) do
    if store[botName] == nil and isGlobalBotRosterEntry(value) then
      store[botName] = value
    end
  end

  markLegacyUiStateMigrated(GLOBAL_BOT_STORE_MIGRATION_KEY, GLOBAL_BOT_STORE_MIGRATION_VERSION)

  -- Purge migrated legacy global bot entries without touching unrelated global keys.
  for botName, value in pairs(legacyStore or {}) do
    if isGlobalBotRosterEntry(value) then
      legacyStore[botName] = nil
    end
  end
end

function MultiBot.GetGlobalBotStore()
  local legacyStore = getLegacyGlobalBotStore()
  local store = MultiBot.Store and MultiBot.Store.GetBotsStore and MultiBot.Store.GetBotsStore()
  if not store and shouldSyncLegacyUiState(GLOBAL_BOT_STORE_MIGRATION_KEY, GLOBAL_BOT_STORE_MIGRATION_VERSION) then
    for _, value in pairs(legacyStore or {}) do
      if isGlobalBotRosterEntry(value) then
        store = MultiBot.Store and MultiBot.Store.EnsureBotsStore and MultiBot.Store.EnsureBotsStore()
        break
      end
    end
  end
  if store then
    migrateLegacyGlobalBotStoreIfNeeded(store, legacyStore)
    MultiBot.Store.SanitizeGlobalBotStore(store)
    return store
  end

  return legacyStore
end

function MultiBot.SetGlobalBotEntry(name, value)
  if type(name) ~= "string" or name == "" then
    return nil
  end
  if not isGlobalBotRosterEntry(value) then
    return nil
  end

  local store = MultiBot.Store and MultiBot.Store.EnsureBotsStore and MultiBot.Store.EnsureBotsStore()
  if not store then
    store = getLegacyGlobalBotStore()
  end
  store[name] = value

  if shouldSyncLegacyUiState(GLOBAL_BOT_STORE_MIGRATION_KEY, GLOBAL_BOT_STORE_MIGRATION_VERSION) then
    local legacyStore = getLegacyGlobalBotStore()
    legacyStore[name] = value
  end

  return value
end

function MultiBot.RemoveGlobalBotEntry(name)
  if type(name) ~= "string" or name == "" then
    return false
  end

  local removed = false
  local store = MultiBot.Store and MultiBot.Store.GetBotsStore and MultiBot.Store.GetBotsStore()
  if store and store[name] ~= nil then
    store[name] = nil
    removed = true
  end

  local legacyStore = getLegacyGlobalBotStore()
  if legacyStore[name] ~= nil and isGlobalBotRosterEntry(legacyStore[name]) then
    legacyStore[name] = nil
    removed = true
  end

  return removed
end

function MultiBot.ClearGlobalBotStore()
  local store = MultiBot.Store and MultiBot.Store.EnsureBotsStore and MultiBot.Store.EnsureBotsStore()
  if not store then
    store = getLegacyGlobalBotStore()
  end
  if wipe then
    wipe(store)
  else
    for key in pairs(store) do
      store[key] = nil
    end
  end

  if shouldSyncLegacyUiState(GLOBAL_BOT_STORE_MIGRATION_KEY, GLOBAL_BOT_STORE_MIGRATION_VERSION) then
    local legacyStore = getLegacyGlobalBotStore()
    if wipe then
      wipe(legacyStore)
    else
      for key in pairs(legacyStore) do
        legacyStore[key] = nil
      end
    end
  end
end

local MINIMAP_CONFIG_DEFAULTS = {
  hide = false,
  angle = 220,
}

local function getLegacyMinimapConfig(createIfMissing)
  local save = ensureSavedVariables()
  local minimap = save.Minimap

  if type(minimap) ~= "table" then
    if not createIfMissing then
      return nil
    end

    minimap = {}
    save.Minimap = minimap
  end

  if type(minimap.hide) ~= "boolean" then
    minimap.hide = MINIMAP_CONFIG_DEFAULTS.hide
  end
  if type(minimap.angle) ~= "number" then
    minimap.angle = MINIMAP_CONFIG_DEFAULTS.angle
  end

  return save.Minimap
end

function MultiBot.GetMinimapConfig()
  local minimap = MultiBot.Store and MultiBot.Store.GetUIChildStore and MultiBot.Store.GetUIChildStore("minimap")
  local legacy = getLegacyMinimapConfig(false)

  if not minimap and shouldSyncLegacyUiState(MINIMAP_CONFIG_MIGRATION_KEY, MINIMAP_CONFIG_MIGRATION_VERSION) and legacy then
    minimap = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("minimap")
  end
  if minimap then
    if shouldSyncLegacyUiState(MINIMAP_CONFIG_MIGRATION_KEY, MINIMAP_CONFIG_MIGRATION_VERSION) then
      if type(minimap.hide) ~= "boolean" then
        minimap.hide = (legacy and legacy.hide) or MINIMAP_CONFIG_DEFAULTS.hide
      end
      if type(minimap.angle) ~= "number" then
        minimap.angle = (legacy and legacy.angle) or MINIMAP_CONFIG_DEFAULTS.angle
      end
      markLegacyUiStateMigrated(MINIMAP_CONFIG_MIGRATION_KEY, MINIMAP_CONFIG_MIGRATION_VERSION)

      -- Purge migrated legacy minimap payload to avoid stale duplicate persistence.
      local save = ensureSavedVariables()
      save.Minimap = nil
    end

    if type(minimap.hide) ~= "boolean" then
      minimap.hide = MINIMAP_CONFIG_DEFAULTS.hide
    end
    if type(minimap.angle) ~= "number" then
      minimap.angle = MINIMAP_CONFIG_DEFAULTS.angle
    end
    return minimap
  end

  return legacy or { hide = MINIMAP_CONFIG_DEFAULTS.hide, angle = MINIMAP_CONFIG_DEFAULTS.angle }
end

function MultiBot.SetMinimapConfig(key, value)
  local minimap = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("minimap")
  if not minimap then
    minimap = getLegacyMinimapConfig(true)
  end
  minimap[key] = value

  if shouldSyncLegacyUiState(MINIMAP_CONFIG_MIGRATION_KEY, MINIMAP_CONFIG_MIGRATION_VERSION) then
    local legacy = getLegacyMinimapConfig(true)
    legacy[key] = value
  end

  return minimap
end

local STRATA_LEVEL_DEFAULT = "HIGH"

local function getLegacyGlobalStrataLevel(createIfMissing)
  local _, globalSave = ensureSavedVariables()
  local value = globalSave["Strata.Level"]
  if type(value) ~= "string" or value == "" then
    if not createIfMissing then
      return nil
    end

    value = STRATA_LEVEL_DEFAULT
    globalSave["Strata.Level"] = value
  end

  return value
end

function MultiBot.GetGlobalStrataLevel()
  local strata = MultiBot.Store and MultiBot.Store.GetUIValue and MultiBot.Store.GetUIValue("strataLevel")
  if MultiBot.Store and MultiBot.Store.GetUIStore and MultiBot.Store.GetUIStore() then
    if shouldSyncLegacyUiState(STRATA_LEVEL_MIGRATION_KEY, STRATA_LEVEL_MIGRATION_VERSION) then
      local legacyLevel = getLegacyGlobalStrataLevel(false)
      if (type(strata) ~= "string" or strata == "") and legacyLevel then
        strata = MultiBot.Store.SetUIValue and MultiBot.Store.SetUIValue("strataLevel", legacyLevel)
      end
      markLegacyUiStateMigrated(STRATA_LEVEL_MIGRATION_KEY, STRATA_LEVEL_MIGRATION_VERSION)

      -- Purge migrated legacy strata key to avoid stale duplicate persistence.
      local _, globalSave = ensureSavedVariables()
      globalSave["Strata.Level"] = nil
    end
    if type(strata) ~= "string" or strata == "" then
      strata = STRATA_LEVEL_DEFAULT
    end
    return strata
  end

  return getLegacyGlobalStrataLevel(false) or STRATA_LEVEL_DEFAULT
end

function MultiBot.SetGlobalStrataLevel(level)
  if type(level) ~= "string" or level == "" then
    level = STRATA_LEVEL_DEFAULT
  end

  if shouldSyncLegacyUiState(STRATA_LEVEL_MIGRATION_KEY, STRATA_LEVEL_MIGRATION_VERSION) then
    local _, globalSave = ensureSavedVariables()
    globalSave["Strata.Level"] = level
  end

  if MultiBot.Store and MultiBot.Store.SetUIValue then
    MultiBot.Store.SetUIValue("strataLevel", level)
  end

  return level
end

local function callIfFunction(fn, ...)
  if type(fn) == "function" then
    return fn(...)
  end
end

local function callMethodIfFunction(target, methodName, passSelf, ...)
  local fn = target and target[methodName]
  if passSelf then
    return callIfFunction(fn, target, ...)
  end
  return callIfFunction(fn, ...)
end

local MAIN_UI_VISIBLE_DEFAULT = true

local function getLegacyMainUIVisible(createIfMissing)
  local save = ensureSavedVariables()
  local value = save["UIVisible"]
  if type(value) ~= "boolean" then
    if not createIfMissing then
      return nil
    end

    value = MAIN_UI_VISIBLE_DEFAULT
    save["UIVisible"] = value
  end

  return value
end

function MultiBot.GetMainUIVisibleConfig()
  local uiStore = MultiBot.Store and MultiBot.Store.GetUIStore and MultiBot.Store.GetUIStore()
  local visible = MultiBot.Store and MultiBot.Store.GetUIValue and MultiBot.Store.GetUIValue("mainVisible")
  if uiStore then
    if shouldSyncLegacyUiState(MAIN_VISIBLE_MIGRATION_KEY, MAIN_VISIBLE_MIGRATION_VERSION) then
      if type(visible) ~= "boolean" then
        local legacyValue = getLegacyMainUIVisible(false)
        if type(legacyValue) == "boolean" then
          visible = MultiBot.Store.SetUIValue and MultiBot.Store.SetUIValue("mainVisible", legacyValue)
        end
      end
      markLegacyUiStateMigrated(MAIN_VISIBLE_MIGRATION_KEY, MAIN_VISIBLE_MIGRATION_VERSION)

      -- Purge migrated legacy main UI visibility key to avoid stale duplicate persistence.
      local save = ensureSavedVariables()
      save["UIVisible"] = nil
    end
    if type(visible) ~= "boolean" then
      visible = MAIN_UI_VISIBLE_DEFAULT
    end
    return visible
  end

  local legacyVisible = getLegacyMainUIVisible(false)
  if legacyVisible == nil then return MAIN_UI_VISIBLE_DEFAULT end
  return legacyVisible
end

function MultiBot.SetMainUIVisibleConfig(value)
  local visible = not not value
  if shouldSyncLegacyUiState(MAIN_VISIBLE_MIGRATION_KEY, MAIN_VISIBLE_MIGRATION_VERSION) then
    local save = ensureSavedVariables()
    save["UIVisible"] = visible
  end

  if MultiBot.Store and MultiBot.Store.SetUIValue then
    MultiBot.Store.SetUIValue("mainVisible", visible)
  end

  return visible
end

local LOOT_MASTER_UI_ENABLED_DEFAULT = true

function MultiBot.GetLootMasterUIEnabled()
  local value = MultiBot.Store and MultiBot.Store.GetUIValue and MultiBot.Store.GetUIValue("lootMasterUIEnabled")
  if type(value) == "boolean" then
    return value
  end

  local save = ensureSavedVariables()
  if type(save.LootMasterUIEnabled) == "boolean" then
    return save.LootMasterUIEnabled
  end

  return LOOT_MASTER_UI_ENABLED_DEFAULT
end

function MultiBot.SetLootMasterUIEnabled(value)
  local enabled = not not value

  if MultiBot.Store and MultiBot.Store.SetUIValue then
    MultiBot.Store.SetUIValue("lootMasterUIEnabled", enabled)
  else
    local save = ensureSavedVariables()
    save.LootMasterUIEnabled = enabled
  end

  return enabled
end

local function getLegacyCharacterStateRoot(createIfMissing)
  local saved = _G.MultiBotSaved
  if type(saved) ~= "table" then
    if not createIfMissing then
      return nil
    end

    saved = {}
    _G.MultiBotSaved = saved
  end

  return saved
end

local function cleanupLegacyCharacterStateKey(key)
  if type(key) ~= "string" or key == "" then
    return
  end

  local saved = getLegacyCharacterStateRoot(false)
  if type(saved) ~= "table" then
    return
  end

  local value = saved[key]
  if type(value) == "table" and next(value) == nil then
    saved[key] = nil
  end

  if next(saved) == nil then
    _G.MultiBotSaved = nil
  end
end

local function getLegacyQuickFramePositionStore(createIfMissing)
  local saved = getLegacyCharacterStateRoot(createIfMissing)
  local pos = saved and saved.pos

  if type(pos) ~= "table" then
    if not createIfMissing then
      return nil
    end

    pos = {}
    saved.pos = pos
  end

  return pos
end

local function migrateLegacyQuickFramePositionsIfNeeded(store, legacyStore)
  if not store or not shouldSyncLegacyUiState(QUICK_FRAME_POSITIONS_MIGRATION_KEY, QUICK_FRAME_POSITIONS_MIGRATION_VERSION) then
    return
  end

  for frameKey, legacyEntry in pairs(legacyStore or {}) do
    local legacyFrame = legacyEntry and legacyEntry.frame
    if store[frameKey] == nil and legacyFrame ~= nil then
      store[frameKey] = legacyFrame
    end
  end

  local migrations = getUiMigrationStore()
  if migrations then
    migrations[QUICK_FRAME_POSITIONS_MIGRATION_KEY] = QUICK_FRAME_POSITIONS_MIGRATION_VERSION
  end

  -- Purge migrated legacy quick-frame payload to avoid stale duplicate persistence.
  if type(legacyStore) == "table" then
    if wipe then
      wipe(legacyStore)
    else
      for key in pairs(legacyStore) do
        legacyStore[key] = nil
      end
    end
  end

  cleanupLegacyCharacterStateKey("pos")
end

function MultiBot.GetQuickFramePosition(frameKey)
  if type(frameKey) ~= "string" or frameKey == "" then
    return nil
  end

  local legacyPosStore = getLegacyQuickFramePositionStore(false)
  local store = MultiBot.Store and MultiBot.Store.GetUIChildStore and MultiBot.Store.GetUIChildStore("quickFramePositions")
  if not store and shouldSyncLegacyUiState(QUICK_FRAME_POSITIONS_MIGRATION_KEY, QUICK_FRAME_POSITIONS_MIGRATION_VERSION) and legacyPosStore then
    store = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("quickFramePositions")
  end
  if store then
    migrateLegacyQuickFramePositionsIfNeeded(store, legacyPosStore)

    local pos = store[frameKey]
    if pos == nil and shouldSyncLegacyUiState(QUICK_FRAME_POSITIONS_MIGRATION_KEY, QUICK_FRAME_POSITIONS_MIGRATION_VERSION) then
      local legacyFrame = legacyPosStore and legacyPosStore[frameKey] and legacyPosStore[frameKey].frame
      if legacyFrame ~= nil then
        store[frameKey] = legacyFrame
        pos = legacyFrame
      end
    end

    return pos
  end

  return legacyPosStore and legacyPosStore[frameKey] and legacyPosStore[frameKey].frame
end

function MultiBot.SetQuickFramePosition(frameKey, point, relPoint, x, y)
  if type(frameKey) ~= "string" or frameKey == "" then
    return nil
  end

  local position = {
    point = point,
    relPoint = relPoint,
    x = x,
    y = y,
  }

  local legacyPosStore = getLegacyQuickFramePositionStore(false)
  local store = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("quickFramePositions")
  if store then
    migrateLegacyQuickFramePositionsIfNeeded(store, legacyPosStore)
    store[frameKey] = position
  end

  if shouldSyncLegacyUiState(QUICK_FRAME_POSITIONS_MIGRATION_KEY, QUICK_FRAME_POSITIONS_MIGRATION_VERSION) then
    legacyPosStore = legacyPosStore or getLegacyQuickFramePositionStore(true)
    local legacyEntry
    if MultiBot.Store and MultiBot.Store.EnsureTableField then
      legacyEntry = MultiBot.Store.EnsureTableField(legacyPosStore, frameKey, {})
    else
      legacyEntry = legacyPosStore[frameKey]
      if type(legacyEntry) ~= "table" then
        legacyEntry = {}
        legacyPosStore[frameKey] = legacyEntry
      end
    end
    legacyEntry.frame = position
  end

  return position
end

function MultiBot.GetQuickFrameVisibleConfig(frameKey)
  if type(frameKey) ~= "string" or frameKey == "" then
    return true
  end

  local store = MultiBot.Store and MultiBot.Store.GetUIChildStore and MultiBot.Store.GetUIChildStore("quickFrameVisibility")
  if not store then
    return true
  end

  local value = store[frameKey]
  if type(value) ~= "boolean" then
    store[frameKey] = true
    return true
  end

  return value
end

function MultiBot.SetQuickFrameVisibleConfig(frameKey, visible)
  if type(frameKey) ~= "string" or frameKey == "" then
    return true
  end

  local value = not not visible
  local store = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("quickFrameVisibility")
  if store then
    store[frameKey] = value
  end

  return value
end

local function getLegacyHunterPetStanceStore(createIfMissing)
  local saved = getLegacyCharacterStateRoot(createIfMissing)
  local store = saved and saved.hunterPetStance

  if type(store) ~= "table" then
    if not createIfMissing then
      return nil
    end

    store = {}
    saved.hunterPetStance = store
  end

  return store
end

local function migrateLegacyHunterPetStanceIfNeeded(store, legacyStore)
  if not store or not shouldSyncLegacyUiState(HUNTER_PET_STANCE_MIGRATION_KEY, HUNTER_PET_STANCE_MIGRATION_VERSION) then
    return
  end

  for botName, stance in pairs(legacyStore or {}) do
    if store[botName] == nil and stance ~= nil then
      store[botName] = stance
    end
  end

  local migrations = getUiMigrationStore()
  if migrations then
    migrations[HUNTER_PET_STANCE_MIGRATION_KEY] = HUNTER_PET_STANCE_MIGRATION_VERSION
  end

  -- Purge migrated legacy hunter-pet stance payload to avoid stale duplicate persistence.
  if type(legacyStore) == "table" then
    if wipe then
      wipe(legacyStore)
    else
      for key in pairs(legacyStore) do
        legacyStore[key] = nil
      end
    end
  end

  cleanupLegacyCharacterStateKey("hunterPetStance")
end

function MultiBot.GetHunterPetStance(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  local legacyStore = getLegacyHunterPetStanceStore(false)
  local store = MultiBot.Store and MultiBot.Store.GetUIChildStore and MultiBot.Store.GetUIChildStore("hunterPetStance")
  if not store and shouldSyncLegacyUiState(HUNTER_PET_STANCE_MIGRATION_KEY, HUNTER_PET_STANCE_MIGRATION_VERSION) and legacyStore then
    store = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("hunterPetStance")
  end
  if store then
    migrateLegacyHunterPetStanceIfNeeded(store, legacyStore)

    local value = store[name]
    if value == nil and shouldSyncLegacyUiState(HUNTER_PET_STANCE_MIGRATION_KEY, HUNTER_PET_STANCE_MIGRATION_VERSION) then
      value = legacyStore and legacyStore[name]
      if value ~= nil then
        store[name] = value
      end
    end

    return value
  end

  return legacyStore and legacyStore[name]
end

function MultiBot.SetHunterPetStance(name, stance)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  local legacyStore = getLegacyHunterPetStanceStore(false)
  local store = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("hunterPetStance")
  if store then
    migrateLegacyHunterPetStanceIfNeeded(store, legacyStore)
    store[name] = stance
  end

  if shouldSyncLegacyUiState(HUNTER_PET_STANCE_MIGRATION_KEY, HUNTER_PET_STANCE_MIGRATION_VERSION) then
    legacyStore = legacyStore or getLegacyHunterPetStanceStore(true)
    legacyStore[name] = stance
  end

  return stance
end

local SHAMAN_TOTEMS_MIGRATION_VERSION = 1

local function getLegacyShamanTotemsStore(createIfMissing)
  local saved = getLegacyCharacterStateRoot(createIfMissing)
  local store = saved and saved.shamanTotems

  if type(store) ~= "table" then
    if not createIfMissing then
      return nil
    end

    store = {}
    saved.shamanTotems = store
  end

  return store
end

local function getShamanTotemsStore(createLegacyIfMissing)
  local store
  if createLegacyIfMissing then
    store = MultiBot.Store and MultiBot.Store.EnsureUIChildStore and MultiBot.Store.EnsureUIChildStore("shamanTotems")
  else
    store = MultiBot.Store and MultiBot.Store.GetUIChildStore and MultiBot.Store.GetUIChildStore("shamanTotems")
  end
  if store then
    return store, true
  end

  return getLegacyShamanTotemsStore(createLegacyIfMissing), false
end

local function getShamanTotemsMigrationStore()
  if not (MultiBot.Store and MultiBot.Store.EnsureMigrationStore) then
    return nil
  end
  return MultiBot.Store.EnsureMigrationStore()
end

local function shouldSyncLegacyShamanTotems()
  local migrationStore = getShamanTotemsMigrationStore()
  if not migrationStore then
    return true
  end

  local version = migrationStore.shamanTotemsVersion
  return type(version) ~= "number" or version < SHAMAN_TOTEMS_MIGRATION_VERSION
end

local function migrateLegacyShamanTotemsIfNeeded(store)
  local migrationStore = getShamanTotemsMigrationStore()
  if not migrationStore then
    return
  end

  local version = migrationStore.shamanTotemsVersion
  if type(version) == "number" and version >= SHAMAN_TOTEMS_MIGRATION_VERSION then
    return
  end

  local legacyStore = getLegacyShamanTotemsStore(false)
  for botName, perBot in pairs(legacyStore or {}) do
    if store[botName] == nil and perBot ~= nil then
      store[botName] = perBot
    end
  end

  migrationStore.shamanTotemsVersion = SHAMAN_TOTEMS_MIGRATION_VERSION

  -- Purge migrated legacy shaman-totems payload to avoid stale duplicate persistence.
  if type(legacyStore) == "table" then
    if wipe then
      wipe(legacyStore)
    else
      for key in pairs(legacyStore) do
        legacyStore[key] = nil
      end
    end
  end

  cleanupLegacyCharacterStateKey("shamanTotems")
end

function MultiBot.GetShamanTotemsForBot(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  local store = getShamanTotemsStore(false)
  migrateLegacyShamanTotemsIfNeeded(store)

  local perBot = store and store[name]
  if perBot ~= nil then
    return perBot
  end

  if shouldSyncLegacyShamanTotems() then
    local legacyStore = getLegacyShamanTotemsStore(false)
    perBot = legacyStore and legacyStore[name]
    if perBot ~= nil then
      if store then
        store[name] = perBot
      end
    end
  end

  return perBot
end

function MultiBot.SetShamanTotemChoice(name, elementKey, icon)
  if type(name) ~= "string" or name == "" then
    return nil
  end
  if type(elementKey) ~= "string" or elementKey == "" then
    return nil
  end

  local store = getShamanTotemsStore(true)
  migrateLegacyShamanTotemsIfNeeded(store)
  if not store then
    return nil
  end
  local botStore
  if MultiBot.Store and MultiBot.Store.EnsureTableField then
    botStore = MultiBot.Store.EnsureTableField(store, name, {})
  else
    botStore = store[name]
    if type(botStore) ~= "table" then
      botStore = {}
      store[name] = botStore
    end
  end
  botStore[elementKey] = icon

  if shouldSyncLegacyShamanTotems() then
    local legacyStore = getLegacyShamanTotemsStore(true)
    local legacyBotStore
    if MultiBot.Store and MultiBot.Store.EnsureTableField then
      legacyBotStore = MultiBot.Store.EnsureTableField(legacyStore, name, {})
    else
      legacyBotStore = legacyStore[name]
      if type(legacyBotStore) ~= "table" then
        legacyBotStore = {}
        legacyStore[name] = legacyBotStore
      end
    end
    legacyBotStore[elementKey] = icon
  end

  return icon
end

function MultiBot.ClearShamanTotemChoice(name, elementKey)
  if type(name) ~= "string" or name == "" then
    return
  end
  if type(elementKey) ~= "string" or elementKey == "" then
    return
  end

  local store = getShamanTotemsStore(true)
  migrateLegacyShamanTotemsIfNeeded(store)
  if store and store[name] then
    store[name][elementKey] = nil
  end

  if shouldSyncLegacyShamanTotems() then
    local legacyStore = getLegacyShamanTotemsStore(true)
    if legacyStore[name] then
      legacyStore[name][elementKey] = nil
    end
  end
end

local pendingMainVisibility
local pendingMainRestore = false

function MultiBot.ToggleMainUIVisibility(desiredState)
  local targetState = desiredState
  if targetState == nil then
    local current = pendingMainVisibility
    if current == nil then current = MultiBot.state end
    targetState = not current
  else
    targetState = not not targetState
  end

  -- MultiBar contains secure RTSC buttons. Defer frame updates until combat ends.
  if _G.InCombatLockdown() then
    if desiredState ~= nil then pendingMainRestore = true end
    pendingMainVisibility = targetState
    if not pendingMainRestore and targetState == MultiBot.state then
      -- Auto-hide can hide the bar without changing the saved visibility.
      local bar = MultiBot.frames and MultiBot.frames.MultiBar
      if bar and (not not bar:IsShown()) == targetState then
        pendingMainVisibility = nil
      end
    end
    return targetState
  end

  pendingMainVisibility = nil
  pendingMainRestore = false
  applyMainVisibility(MultiBot.frames, targetState)

  MultiBot.state = targetState
  if MultiBot.MainBarVisibilityApplied then MultiBot.MainBarVisibilityApplied() end
  MultiBot.SetMainUIVisibleConfig(targetState and true or false)
  return targetState
end

function MultiBot.FlushPendingMainVisibility()
  if pendingMainVisibility ~= nil then
    MultiBot.ToggleMainUIVisibility(pendingMainVisibility)
  end
end

function MultiBot.DispatchEvent(eventName, ...)
  -- Logout and /reload can precede PLAYER_REGEN_ENABLED. Save only the preference.
  if eventName == "PLAYER_LOGOUT" and pendingMainVisibility ~= nil then
    MultiBot.SetMainUIVisibleConfig(pendingMainVisibility)
  end
  callMethodIfFunction(MultiBot, "HandleMultiBotEvent", false, eventName, ...)
end

function MultiBot.DispatchUpdate(pElapsed)
  callMethodIfFunction(MultiBot, "HandleOnUpdate", false, pElapsed)
end

local function registerEventsOnce(self, flagKey, eventList)
  if not self or self[flagKey] then return end
  self[flagKey] = true

  for _, eventName in ipairs(eventList) do
    if type(eventName) == "string" then
      callMethodIfFunction(self, "RegisterEvent", true, eventName)
    end
  end
end

function MultiBot:RegisterCoreEventsOnce()
  registerEventsOnce(self, "_coreEventsRegistered", CORE_EVENTS)
end

function MultiBot:RegisterInitEventsOnce()
  registerEventsOnce(self, "_initEventsRegistered", INIT_EVENTS)
end

callIfFunction(MultiBot.RegisterInitEventsOnce, MultiBot)

-- ACE3 lifecycle bridge: keep legacy startup logic, but route it through
-- OnInitialize/OnEnable so migration can stay incremental.
local LIFECYCLE_INIT_STEPS = {
  { name = "EnsureFavorites" },
  { name = "UpdateFavoritesIndex" },
  { name = "Config_Ensure" },
  { name = "ApplyTimersToRuntime" },
  { name = "BuildGlyphClassTable" },
  { name = "BuildOptionsPanel" },
}

local LIFECYCLE_ENABLE_STEPS = {
  { name = "RegisterCoreEventsOnce", passSelf = true },
  { name = "Throttle_Init" },
  { name = "ApplyGlobalStrata" },
  { name = "Minimap_Refresh" },
}

local function runLifecycleSteps(self, steps)
  for _, step in ipairs(steps) do
    callMethodIfFunction(self, step.name, step.passSelf)
  end
end

local function runLifecyclePhase(self, guardKey, steps)
  if not self or self[guardKey] then return end
  self[guardKey] = true
  runLifecycleSteps(self, steps)
end

function MultiBot:OnInitialize()
  runLifecyclePhase(self, "_initializedOnce", LIFECYCLE_INIT_STEPS)
end

function MultiBot:OnEnable()
  runLifecyclePhase(self, "_enabledOnce", LIFECYCLE_ENABLE_STEPS)
end

local function runLifecycle()
  MultiBot:OnInitialize()
  MultiBot:OnEnable()
end

local function bindLifecycleBridge(bridge)
  if not bridge then return false end

  function bridge:OnInitialize()
    MultiBot:OnInitialize()
  end

  function bridge:OnEnable()
    MultiBot:OnEnable()
  end

  return true
end

local function tryCreateLifecycleBridge()
  if not aceAddon then
    return false
  end

  local bridge = callIfFunction(aceAddon.NewAddon, aceAddon, LIFECYCLE_BRIDGE_NAME)
  return bindLifecycleBridge(bridge)
end

if not tryCreateLifecycleBridge() then
  -- Fallback for environments where AceAddon is not available.
  runLifecycle()
end

-- GM core --
MultiBot.GM = MultiBot.GM or false


function MultiBot.SetGM(isGM)
  isGM = not not isGM
  if MultiBot.GM ~= isGM then
    MultiBot.GM = isGM
    if MultiBot.ApplyGMVisibility then MultiBot.ApplyGMVisibility() end
  end
end
-- end GM core --

-- UI helper: promote a frame to the foreground without breaking tooltips
local pendingStrata = {}
local raiseHooked = setmetatable({}, { __mode = "k" })

function MultiBot.PromoteFrame(f, strata)
  if not f or not f.SetFrameStrata then return end
  -- Add a default fallback kept at "DIALOG" to avoid regressions and it's safer
  local level = strata or (MultiBot.GetGlobalStrataLevel and MultiBot.GetGlobalStrataLevel()) or STRATA_LEVEL_DEFAULT
  if _G.InCombatLockdown() then
    pendingStrata[f] = level
    return
  end
  pendingStrata[f] = nil
  f:SetFrameStrata(level)
  if f.SetToplevel then f:SetToplevel(true) end
  if f.HookScript and not raiseHooked[f] then
    f:HookScript("OnShow", function(self)
      if self.Raise and not _G.InCombatLockdown() then self:Raise() end
    end)
    raiseHooked[f] = true
  end
end

function MultiBot.FlushPendingStrata()
  if _G.InCombatLockdown() then return end
  for frame, level in pairs(pendingStrata) do
    MultiBot.PromoteFrame(frame, level)
  end
end

function MultiBot.ApplyGlobalStrata()
  local level = (MultiBot.GetGlobalStrataLevel and MultiBot.GetGlobalStrataLevel()) or nil
  if not MultiBot.frames then return end
  --for name, frm in pairs(MultiBot.frames) do
    for _, frm in pairs(MultiBot.frames) do
    if type(frm) == "table" and frm.SetFrameStrata then
      MultiBot.PromoteFrame(frm, level)
    end
  end
end

-- Account level detection (multi-locale, no hardcoding in handler) --
-- Set your GM threshold here (>= value means GM). ONLY set it once.
MultiBot.GM_THRESHOLD = 3

-- DEBUG (set to true temporarily if you want to see what gets parsed)
MultiBot.DEBUG_GM = false

-- Only explicit account-level responses can change the local GM display.
MultiBot._acctlvl_patterns = {
  "^[Yy]our%s+account%s+level%s+is",
  "^[Aa]ccount%s+[Ll]evel%s+is",
  "^[Aa]ccount%s+[Ll]evel",
  "^[Vv]otre%s+niveau%s+de%s+compte%s+est",
  "^[Ll]e%s+niveau%s+de%s+votre%s+compte%s+est",
  "^[Nn]iveau%s+de%s+compte",
  "^[Ss]u%s+nivel%s+de%s+cuenta%s+es",
  "^[Nn]ivel%s+de%s+cuenta",
  "^[Ee]uer%s+Accountlevel%s+ist",
  "^[Aa]ccount%s*[Ss]tufe",
  "^[Kk]onto%s*[Ss]tufe",
  "^Уровень%s+аккаунта",
  "^你账号的等级为",
  "^账号%s*等级",
  "^帳號%s*等級",
  "^계정%s*등급",
}

function MultiBot.ParseAccountLevel(msg)
  if type(msg) ~= "string" then return nil end
  msg = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("：", ":"):gsub("^%s+", "")
  for _, prefix in ipairs(MultiBot._acctlvl_patterns) do
    local level = msg:match(prefix .. "%s*:%s*(%d+)%s*%.?%s*$")
    if level then return tonumber(level) end
  end
  return nil
end

function MultiBot.GM_DetectFromSystem(msg)
  local lvl = MultiBot.ParseAccountLevel(msg)
  if lvl ~= nil then MultiBot.LastAccountLevel = lvl end

  if MultiBot.DEBUG_GM and DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage(
      ("[GMDetect] msg='%s' -> lvl=%s, thr=%d"):format(
        tostring(msg),
        tostring(lvl),
        MultiBot.GM_THRESHOLD
      )
    )
  end

  if lvl ~= nil then
    MultiBot.SetGM(lvl >= MultiBot.GM_THRESHOLD)
    if MultiBot.DEBUG_GM and DEFAULT_CHAT_FRAME then
      DEFAULT_CHAT_FRAME:AddMessage(("[GMDetect] GM=%s"):format(tostring(MultiBot.GM)))
    end
    --if MultiBot.RaidPool then MultiBot.RaidPool("player") end
    if MultiBot.RaidPool then
      local timerAfter = MultiBot.TimerAfter or _G.TimerAfter
      if type(timerAfter) == "function" then
        timerAfter(0.2, function() MultiBot.RaidPool("player") end)
      else
        MultiBot.RaidPool("player")
      end
    end
    return true
  end
  return false
end

-- end account level detection --

MultiBot:SetPoint("BOTTOMRIGHT", 0, 0)
MultiBot:SetSize(1, 1)
MultiBot:Show()

-- ============================================================================
-- SANITY : reconstruire l'index 'players' à partir des boutons existants
-- ============================================================================
function MultiBot.RebuildPlayersIndexFromButtons()
  if not (MultiBot.frames and MultiBot.frames["MultiBar"]
          and MultiBot.frames["MultiBar"].frames
          and MultiBot.frames["MultiBar"].frames["Units"]) then
    return
  end
  local units = MultiBot.frames["MultiBar"].frames["Units"]
  local buttons = units.buttons or {}
  MultiBot.index.players = {}
  MultiBot.index.classes.players = {}
  for name, btn in pairs(buttons) do
    if btn and (btn.roster == "players" or btn.roster == nil) then
      table.insert(MultiBot.index.players, name)
      local cls = (btn.class and MultiBot.toClass(btn.class)) or "UNKNOWN"
      MultiBot.index.classes.players[cls] = MultiBot.index.classes.players[cls] or {}
      table.insert(MultiBot.index.classes.players[cls], name)
    end
  end
end

local BRIDGE_CLASS_ID_TO_CLASS = {
  [1] = "WARRIOR",
  [2] = "PALADIN",
  [3] = "HUNTER",
  [4] = "ROGUE",
  [5] = "PRIEST",
  [6] = "DEATHKNIGHT",
  [7] = "SHAMAN",
  [8] = "MAGE",
  [9] = "WARLOCK",
  [11] = "DRUID",
}

local function GetBridgeRosterClass(classId)
  local rawClass = BRIDGE_CLASS_ID_TO_CLASS[tonumber(classId or 0) or 0]
  if not rawClass then
    return "UNKNOWN"
  end

  return MultiBot.toClass(rawClass)
end

local function IsBridgeRosterBotActive(botName)
  if type(botName) ~= "string" or botName == "" then
    return false
  end

  local playerName = type(UnitName) == "function" and UnitName("player") or nil
  if botName == playerName then
    return false
  end

  if type(IsInRaid) == "function" and IsInRaid() then
    local raidCount = 0
    if type(GetNumGroupMembers) == "function" then
      raidCount = GetNumGroupMembers() or 0
    elseif type(GetNumRaidMembers) == "function" then
      raidCount = GetNumRaidMembers() or 0
    end

    for index = 1, raidCount do
      if UnitName("raid" .. index) == botName then
        return true
      end
    end
  end

  local partyCount = 0
  if type(GetNumSubgroupMembers) == "function" then
    partyCount = GetNumSubgroupMembers() or 0
  elseif type(GetNumPartyMembers) == "function" then
    partyCount = GetNumPartyMembers() or 0
  end

  for index = 1, partyCount do
    if UnitName("party" .. index) == botName then
      return true
    end
  end

  return false
end

MultiBot.IsBridgeRosterBotActive = IsBridgeRosterBotActive

local function GetCurrentBridgeGroupMemberNames()
  local result = {}
  local seen = {}
  local playerName = type(UnitName) == "function" and UnitName("player") or nil

  local function addUnit(unit)
    local name = type(UnitName) == "function" and UnitName(unit) or nil
    if type(name) == "string" and name ~= "" and name ~= playerName
        and seen[string.lower(name)] ~= true then
      seen[string.lower(name)] = true
      table.insert(result, name)
    end
  end

  if type(IsInRaid) == "function" and IsInRaid() then
    local raidCount = type(GetNumGroupMembers) == "function"
        and (GetNumGroupMembers() or 0)
        or (type(GetNumRaidMembers) == "function" and (GetNumRaidMembers() or 0) or 0)
    for index = 1, raidCount do
      addUnit("raid" .. index)
    end
    return result
  end

  local partyCount = type(GetNumSubgroupMembers) == "function"
      and (GetNumSubgroupMembers() or 0)
      or (type(GetNumPartyMembers) == "function" and (GetNumPartyMembers() or 0) or 0)
  for index = 1, partyCount do
    addUnit("party" .. index)
  end
  return result
end

-- HOTFIX FAVORITES METADATA + ROSTER SYNC V1 START
local FAVORITE_ROSTER_REFRESH_DELAYS = { 0, 0.8, 1.8, 3.2, 5.0, 7.5, 9.5 }
local FAVORITE_ROSTER_REFRESH_TTL = 10.0

local function GetBridgeWorkflowNow()
  if type(GetTime) == "function" then
    return GetTime()
  end

  if type(time) == "function" then
    return time()
  end

  return 0
end

local function NormalizeBridgeWorkflowName(name)
  if type(name) ~= "string" then
    return ""
  end

  return string.lower(name)
end

local function GetFavoriteRosterRefreshState()
  if type(MultiBot._favoriteRosterRefresh) ~= "table" then
    MultiBot._favoriteRosterRefresh = {}
  end

  local state = MultiBot._favoriteRosterRefresh
  state.sequence = tonumber(state.sequence or 0) or 0
  state.targets = type(state.targets) == "table" and state.targets or {}
  return state
end

local function PruneFavoriteRosterRefreshTargets(state)
  local now = GetBridgeWorkflowNow()
  local unresolved = 0

  for key, target in pairs(state.targets) do
    if type(target) ~= "table"
        or tonumber(target.expiresAt or 0) <= now
        or IsBridgeRosterBotActive(target.name) then
      state.targets[key] = nil
    else
      unresolved = unresolved + 1
    end
  end

  return unresolved
end

function MultiBot.ObserveFavoriteRosterRefresh(_)
  local state = GetFavoriteRosterRefreshState()
  return PruneFavoriteRosterRefreshTargets(state)
end

function MultiBot.BeginFavoriteRosterRefresh(name)
  if type(name) ~= "string" or name == "" then
    return false
  end

  if not (MultiBot.bridge and MultiBot.bridge.connected
      and MultiBot.Comm and type(MultiBot.Comm.RequestRoster) == "function") then
    return false
  end

  local state = GetFavoriteRosterRefreshState()
  local key = NormalizeBridgeWorkflowName(name)
  local now = GetBridgeWorkflowNow()

  state.sequence = state.sequence + 1
  local generation = state.sequence

  state.targets[key] = {
    name = name,
    expiresAt = now + FAVORITE_ROSTER_REFRESH_TTL,
    generation = generation,
  }

  local function requestRoster(attempt)
    local target = state.targets[key]
    if type(target) ~= "table" or target.generation ~= generation then
      return
    end

    if tonumber(target.expiresAt or 0) <= GetBridgeWorkflowNow() then
      state.targets[key] = nil
      return
    end

    if MultiBot.bridge and MultiBot.bridge.connected
        and MultiBot.Comm and type(MultiBot.Comm.RequestRoster) == "function" then
      MultiBot.Comm.RequestRoster()
    end

    if attempt >= #FAVORITE_ROSTER_REFRESH_DELAYS then
      PruneFavoriteRosterRefreshTargets(state)
    end
  end

  for index = 1, #FAVORITE_ROSTER_REFRESH_DELAYS do
    local attempt = index
    local delay = FAVORITE_ROSTER_REFRESH_DELAYS[index]

    if delay <= 0 then
      requestRoster(attempt)
    elseif type(MultiBot.TimerAfter) == "function" then
      MultiBot.TimerAfter(delay, function()
        requestRoster(attempt)
      end)
    end
  end

  return true
end

local function UpdateBridgeUnitButton(button, className, level, name)
  if not button then
    return false
  end

  local classCanon = (MultiBot.toClass and MultiBot.toClass(className or "UNKNOWN")) or "UNKNOWN"
  if type(classCanon) ~= "string" or classCanon == "" then
    classCanon = "UNKNOWN"
  end

  if string.lower(classCanon) == "unknown"
      and type(button.class) == "string"
      and button.class ~= ""
      and string.lower(button.class) ~= "unknown" then
    classCanon = button.class
  end

  local texture = "Interface\\Icons\\INV_Misc_QuestionMark"
  if string.lower(classCanon) ~= "unknown" then
    texture = "Interface\\AddOns\\MultiBot\\Icons\\class_"
        .. string.lower(classCanon) .. ".blp"
  end

  local displayClass = classCanon
  if string.lower(classCanon) == "unknown" then
    displayClass = "Unknown"
  elseif MultiBot.GetClassDisplay then
    displayClass = MultiBot.GetClassDisplay(classCanon) or classCanon
  end

  local numericLevel = tonumber(level)
  if numericLevel and numericLevel <= 0 then
    numericLevel = nil
  end

  local tooltip = MultiBot.toTip
      and MultiBot.toTip(displayClass, numericLevel, name or button.name)
      or (name or button.name)

  if button.setButton then
    button.setButton(texture, tooltip)
  elseif button.icon and button.icon.SetTexture then
    button.icon:SetTexture(
      MultiBot.SafeTexturePath and MultiBot.SafeTexturePath(texture) or texture
    )
  end

  button.class = classCanon
  if numericLevel then
    button.level = numericLevel
  end

  return true
end
-- HOTFIX FAVORITES METADATA + ROSTER SYNC V1 END

-- HOTFIX ADDCLASS AUTO-GROUP ROSTER V1 START
local ADDCLASS_AUTO_GROUP_CLASS_IDS = {
  warrior = 1,
  paladin = 2,
  hunter = 3,
  rogue = 4,
  priest = 5,
  deathknight = 6,
  dk = 6,
  shaman = 7,
  mage = 8,
  warlock = 9,
  druid = 11,
}

local ADDCLASS_AUTO_GROUP_TIMEOUT = 12.0
local ADDCLASS_AUTO_GROUP_MAX_PENDING = 8
local ADDCLASS_AUTO_GROUP_MAX_ATTEMPTS = 3
local ADDCLASS_AUTO_GROUP_RETRY_DELAY = 1.5

local function GetAddClassAutoGroupState()
  if type(MultiBot._addClassAutoGroup) ~= "table" then
    MultiBot._addClassAutoGroup = {}
  end

  local state = MultiBot._addClassAutoGroup
  state.sequence = tonumber(state.sequence or 0) or 0
  state.pending = type(state.pending) == "table" and state.pending or {}
  state.claimed = type(state.claimed) == "table" and state.claimed or {}
  return state
end

local function ReleaseAddClassAutoGroupClaim(state, transaction)
  if not state or not transaction or not transaction.candidateKey then
    return
  end

  if state.claimed[transaction.candidateKey] == transaction.id then
    state.claimed[transaction.candidateKey] = nil
  end
end

local function CompleteAddClassAutoGroupTransaction(state, transaction)
  if not transaction or transaction.completed then
    return
  end

  transaction.completed = true
  transaction.inviteScheduled = false
  ReleaseAddClassAutoGroupClaim(state, transaction)
end

local function CompactAddClassAutoGroupState(state)
  local now = GetBridgeWorkflowNow()
  local pending = {}

  for _, transaction in ipairs(state.pending) do
    if transaction.completed or now >= transaction.expiresAt then
      ReleaseAddClassAutoGroupClaim(state, transaction)
    else
      pending[#pending + 1] = transaction
    end
  end

  state.pending = pending
end

local function BuildAddClassAutoGroupBaseline()
  local names = {}

  if MultiBot.bridge and type(MultiBot.bridge.roster) == "table" then
    for _, entry in ipairs(MultiBot.bridge.roster) do
      if type(entry) == "table" and type(entry.name) == "string" and entry.name ~= "" then
        names[NormalizeBridgeWorkflowName(entry.name)] = true
      end
    end
  end

  if MultiBot.index and type(MultiBot.index.players) == "table" then
    for _, name in ipairs(MultiBot.index.players) do
      if type(name) == "string" and name ~= "" then
        names[NormalizeBridgeWorkflowName(name)] = true
      end
    end
  end

  local playerName = type(UnitName) == "function" and UnitName("player") or nil
  if type(playerName) == "string" and playerName ~= "" then
    names[NormalizeBridgeWorkflowName(playerName)] = true
  end

  return names
end

local function ScheduleAddClassAutoGroupInvite(state, transaction)
  if not state or not transaction or transaction.completed or transaction.inviteScheduled then
    return false
  end

  local botName = transaction.candidateName
  if type(botName) ~= "string" or botName == "" then
    return false
  end

  if IsBridgeRosterBotActive(botName) then
    CompleteAddClassAutoGroupTransaction(state, transaction)
    return true
  end

  if transaction.inviteAttempts >= ADDCLASS_AUTO_GROUP_MAX_ATTEMPTS then
    return false
  end

  transaction.inviteScheduled = true

  local delay = 0
  local inRaid = type(IsInRaid) == "function" and IsInRaid()
  local partyCount = type(GetNumPartyMembers) == "function" and (GetNumPartyMembers() or 0) or 0

  if not inRaid and partyCount >= 4 and type(ConvertToRaid) == "function" then
    ConvertToRaid()
    delay = 0.25
  end

  local function inviteCandidate()
    transaction.inviteScheduled = false

    if transaction.completed then
      return
    end

    local now = GetBridgeWorkflowNow()
    if now >= transaction.expiresAt then
      CompleteAddClassAutoGroupTransaction(state, transaction)
      return
    end

    if IsBridgeRosterBotActive(botName) then
      CompleteAddClassAutoGroupTransaction(state, transaction)
      return
    end

    transaction.inviteAttempts = transaction.inviteAttempts + 1
    transaction.lastInviteAt = now

    if MultiBot.doSlash then
      MultiBot.doSlash("/invite", botName)
    elseif type(InviteUnit) == "function" then
      InviteUnit(botName)
    else
      return
    end

    if type(MultiBot.TimerAfter) == "function" then
      MultiBot.TimerAfter(ADDCLASS_AUTO_GROUP_RETRY_DELAY, function()
        if transaction.completed then
          return
        end

        if IsBridgeRosterBotActive(botName) then
          CompleteAddClassAutoGroupTransaction(state, transaction)
        elseif transaction.inviteAttempts < ADDCLASS_AUTO_GROUP_MAX_ATTEMPTS
            and GetBridgeWorkflowNow() < transaction.expiresAt then
          ScheduleAddClassAutoGroupInvite(state, transaction)
        end

        CompactAddClassAutoGroupState(state)
      end)
    end
  end

  if delay > 0 and type(MultiBot.TimerAfter) == "function" then
    MultiBot.TimerAfter(delay, inviteCandidate)
  else
    inviteCandidate()
  end

  return true
end

function MultiBot.BeginAddClassAutoGroup(classCmd)
  if not (MultiBot.bridge and MultiBot.bridge.connected
          and MultiBot.Comm and type(MultiBot.Comm.RequestRoster) == "function") then
    return false
  end

  local normalizedClass = type(classCmd) == "string" and string.lower(classCmd) or ""
  local classId = ADDCLASS_AUTO_GROUP_CLASS_IDS[normalizedClass]
  if not classId then
    return false
  end

  local state = GetAddClassAutoGroupState()
  CompactAddClassAutoGroupState(state)

  while #state.pending >= ADDCLASS_AUTO_GROUP_MAX_PENDING do
    local removed = table.remove(state.pending, 1)
    ReleaseAddClassAutoGroupClaim(state, removed)
  end

  state.sequence = state.sequence + 1
  local now = GetBridgeWorkflowNow()
  local transaction = {
    id = state.sequence,
    classId = classId,
    baseline = BuildAddClassAutoGroupBaseline(),
    createdAt = now,
    expiresAt = now + ADDCLASS_AUTO_GROUP_TIMEOUT,
    inviteAttempts = 0,
    inviteScheduled = false,
    completed = false,
  }

  state.pending[#state.pending + 1] = transaction

  if type(MultiBot.TimerAfter) == "function" then
    MultiBot.TimerAfter(4.0, function()
      if not transaction.completed and GetBridgeWorkflowNow() < transaction.expiresAt
          and MultiBot.bridge and MultiBot.bridge.connected
          and MultiBot.Comm and type(MultiBot.Comm.RequestRoster) == "function" then
        MultiBot.Comm.RequestRoster()
      end
    end)

    MultiBot.TimerAfter(8.0, function()
      if not transaction.completed and GetBridgeWorkflowNow() < transaction.expiresAt
          and MultiBot.bridge and MultiBot.bridge.connected
          and MultiBot.Comm and type(MultiBot.Comm.RequestRoster) == "function" then
        MultiBot.Comm.RequestRoster()
      end
    end)
  end

  return true
end

function MultiBot.ProcessPendingAddClassRoster(roster)
  if type(roster) ~= "table" then
    return 0
  end

  local state = GetAddClassAutoGroupState()
  CompactAddClassAutoGroupState(state)

  local scheduled = 0
  local now = GetBridgeWorkflowNow()

  for _, transaction in ipairs(state.pending) do
    if not transaction.completed then
      if transaction.candidateName then
        if IsBridgeRosterBotActive(transaction.candidateName) then
          CompleteAddClassAutoGroupTransaction(state, transaction)
        elseif not transaction.inviteScheduled
            and transaction.inviteAttempts < ADDCLASS_AUTO_GROUP_MAX_ATTEMPTS
            and (not transaction.lastInviteAt
                 or now - transaction.lastInviteAt >= ADDCLASS_AUTO_GROUP_RETRY_DELAY) then
          if ScheduleAddClassAutoGroupInvite(state, transaction) then
            scheduled = scheduled + 1
          end
        end
      else
        for _, entry in ipairs(roster) do
          local name = type(entry) == "table" and entry.name or nil
          local classId = type(entry) == "table" and tonumber(entry.classId or 0) or 0
          local key = NormalizeBridgeWorkflowName(name)

          if key ~= "" and classId == transaction.classId
              and not transaction.baseline[key]
              and not state.claimed[key] then
            transaction.candidateName = name
            transaction.candidateKey = key
            state.claimed[key] = transaction.id

            if IsBridgeRosterBotActive(name) then
              CompleteAddClassAutoGroupTransaction(state, transaction)
            elseif ScheduleAddClassAutoGroupInvite(state, transaction) then
              scheduled = scheduled + 1
            end

            break
          end
        end
      end
    end
  end

  CompactAddClassAutoGroupState(state)
  return scheduled
end
-- HOTFIX ADDCLASS AUTO-GROUP ROSTER V1 END

local function HideButtonUnitFrame(button)
  if not button or not button.parent or not button.parent.frames then
    return
  end

  local unitFrame = button.parent.frames[button.name]
  if unitFrame and unitFrame.Hide then
    unitFrame:Hide()
  end
end

-- MB_GROUP_OFFLINE_RECONNECT_V1_BEGIN
local function IsCurrentUnitsRoster(roster)
  local multiBar = MultiBot.frames and MultiBot.frames["MultiBar"]
  local unitsButton = multiBar and multiBar.buttons and multiBar.buttons["Units"]
  return unitsButton and unitsButton.roster == roster
end

local function HasStructuredGroupLifecycle()
  local bridge = MultiBot.bridge
  return bridge
      and bridge.connected == true
      and bridge.botLifecycleCapable == true
      and bridge.botTargetResolveCapable == true
      and MultiBot.Comm
      and type(MultiBot.Comm.ResolveBotTarget) == "function"
      and type(MultiBot.Comm.RunBotLifecycle) == "function"
end

local function RefreshGroupReconnectState(button)
  if MultiBot.Comm then
    if type(MultiBot.Comm.RequestRoster) == "function" then
      MultiBot.Comm.RequestRoster()
    end
    if button and type(MultiBot.Comm.RequestState) == "function" then
      MultiBot.Comm.RequestState(button.name)
    end
  end

  if MultiBot.TimerAfter then
    MultiBot.TimerAfter(0.35, function()
      if MultiBot.Comm and type(MultiBot.Comm.RequestRoster) == "function" then
        MultiBot.Comm.RequestRoster()
      end
      if button and MultiBot.Comm and type(MultiBot.Comm.RequestState) == "function" then
        MultiBot.Comm.RequestState(button.name)
      end
      if MultiBot.RelayoutUnitsDisplay then
        MultiBot.RelayoutUnitsDisplay()
      end
    end)
  elseif MultiBot.RelayoutUnitsDisplay then
    MultiBot.RelayoutUnitsDisplay()
  end
end

function MultiBot.IsUnitBotOnline(button, name)
  if not button then
    return false
  end

  if button._mbBridgeOnline ~= nil then
    return button._mbBridgeOnline == true
  end

  local altState = string.upper(tostring(button._mbAltState or ""))
  if altState ~= "" then
    return altState == "ONLINE"
  end

  local rosterPresence = string.upper(tostring(button._mbRosterPresence or ""))
  if rosterPresence ~= "" then
    return rosterPresence == "ONLINE"
  end

  return button.state == true
end

local function GetGuildManualOfflineSuppression()
  if type(MultiBot._guildManualOfflineSuppression) ~= "table" then
    MultiBot._guildManualOfflineSuppression = {}
  end
  return MultiBot._guildManualOfflineSuppression
end

local function GetUnitsButtonByName(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  local units = MultiBot.frames
      and MultiBot.frames["MultiBar"]
      and MultiBot.frames["MultiBar"].frames
      and MultiBot.frames["MultiBar"].frames["Units"]
      or nil
  local buttons = units and units.buttons
  if type(buttons) ~= "table" then
    return nil
  end

  if buttons[name] then
    return buttons[name]
  end

  local key = string.lower(name)
  for buttonName, button in pairs(buttons) do
    if type(buttonName) == "string" and string.lower(buttonName) == key then
      return button
    end
  end
  return nil
end

function MultiBot.SetGuildRosterManualOffline(buttonOrName, offline)
  local button = type(buttonOrName) == "table" and buttonOrName or nil
  local name = button and button.name or buttonOrName
  if type(name) ~= "string" or name == "" then
    return false
  end

  if not button then
    button = GetUnitsButtonByName(name)
  end

  local key = string.lower(name)
  local suppression = GetGuildManualOfflineSuppression()
  if offline == true then
    suppression[key] = true
    if button then
      button._mbGuildManualOffline = true
    end
  else
    suppression[key] = nil
    if button then
      button._mbGuildManualOffline = nil
    end
  end

  return true
end

function MultiBot.IsGuildStructuredAutoReconnectSuppressed(name)
  if type(name) ~= "string" or name == "" then
    return false
  end

  local key = string.lower(name)
  local suppression = GetGuildManualOfflineSuppression()
  if suppression[key] == true then
    return true
  end

  local button = GetUnitsButtonByName(name)
  return button and button._mbGuildManualOffline == true or false
end

function MultiBot.IsGuildRosterBotOnline(button, name)
  if not button then
    return false
  end

  -- BOT_TARGET_RESOLVE / BOT_LIFECYCLE is only a temporary authority while a
  -- Guild connect/disconnect is converging. Manual-offline suppression is not
  -- a visual state: it only vetoes structured Group auto-reconnect.
  local guildState = string.upper(tostring(button._mbGuildBridgeState or ""))
  if guildState == "ONLINE" then
    return true
  end
  if guildState == "OFFLINE"
      or guildState == "CONNECTING"
      or guildState == "DISCONNECTING" then
    return false
  end

  -- Once lifecycle convergence is complete, GuildRoster presence owns the
  -- orange Guild row. The shared Bridge/ALT/Group button state must not
  -- override a known GuildRoster ONLINE/OFFLINE value.
  local rosterPresence = string.upper(tostring(button._mbRosterPresence or ""))
  if button._mbSocialRoster == "members" and rosterPresence ~= "" then
    return rosterPresence == "ONLINE"
  end

  -- Fallback only before a Guild social snapshot has populated this button.
  if button._mbBridgeOnline ~= nil then
    return button._mbBridgeOnline == true
  end

  return button.state == true
end

function MultiBot.IsFriendRosterBotOnline(button, name)
  if not button then
    return false
  end

  local friendState = string.upper(tostring(button._mbFriendBridgeState or ""))
  if friendState == "ONLINE" then
    return true
  end
  if friendState == "OFFLINE"
      or friendState == "CONNECTING"
      or friendState == "DISCONNECTING" then
    return false
  end

  local rosterPresence = string.upper(tostring(button._mbRosterPresence or ""))
  if button._mbSocialRoster == "friends" and rosterPresence ~= "" then
    return rosterPresence == "ONLINE"
  end

  if button._mbBridgeOnline ~= nil then
    return button._mbBridgeOnline == true
  end

  return button.state == true
end

-- MB_FAVORITE_ROSTER_ONLINE_AUTHORITY_V1_BEGIN
function MultiBot.IsFavoriteRosterBotOnline(button, name)
  if not button then
    return false
  end

  -- A local structured mutation owns the visual while it is converging.
  local favoriteState = string.upper(tostring(button._mbFavoriteBridgeState or ""))
  if favoriteState == "CONNECTING" or favoriteState == "DISCONNECTING" then
    return false
  end

  -- ALT_ROSTER is the durable lifecycle authority for Favorites. Prefer it
  -- over a completed local Favorite state so a lifecycle change performed
  -- from another roster cannot leave Favorites stale.
  local altState = string.upper(tostring(button._mbAltState or ""))
  if altState == "ONLINE" or altState == "OFFLINE" then
    return altState == "ONLINE"
  end

  if favoriteState == "ONLINE" then
    return true
  end
  if favoriteState == "OFFLINE" then
    return false
  end

  if button._mbBridgeOnline ~= nil then
    return button._mbBridgeOnline == true
  end

  return button.state == true
end
-- MB_FAVORITE_ROSTER_ONLINE_AUTHORITY_V1_END

function MultiBot.SetBridgeBotOnlineState(buttonOrName, online)
  local button = buttonOrName

  if type(buttonOrName) == "string" then
    local units = MultiBot.frames
        and MultiBot.frames["MultiBar"]
        and MultiBot.frames["MultiBar"].frames
        and MultiBot.frames["MultiBar"].frames["Units"]
        or nil
    button = units and units.buttons and units.buttons[buttonOrName] or nil
  end

  if not button then
    return false
  end

  button._mbBridgeOnline = online == true

  if button._mbBridgeOnline then
    if IsBridgeRosterBotActive(button.name) and button.setEnable then
      button.setEnable()
    end
  else
    if button.setDisable then
      button.setDisable()
    end
    HideButtonUnitFrame(button)
  end

  if MultiBot.RefreshEveryGroupActions then
    MultiBot.RefreshEveryGroupActions()
  end
  if MultiBot.RelayoutUnitsDisplay then
    MultiBot.RelayoutUnitsDisplay()
  end

  return true
end

function MultiBot.TryStructuredGroupReconnect(button)
  if not button or type(button.name) ~= "string" or button.name == "" then
    return false
  end
  if not HasStructuredGroupLifecycle() then
    return false
  end

  if button._mbGroupDisconnectPending == true then
    return true
  end

  -- Structured mode owns this click. Never fall through to chat.
  if not IsBridgeRosterBotActive(button.name) then
    RefreshGroupReconnectState(button)
    return true
  end

  if button._mbGroupLifecyclePhase == "RESOLVING"
      or button._mbGroupLifecyclePhase == "CONNECTING" then
    return true
  end

  button._mbGroupLifecyclePhase = "RESOLVING"
  local resolveToken = MultiBot.Comm.ResolveBotTarget(button.name, function(result)
    button._mbGroupLifecyclePhase = nil

    if not result or result.status ~= "OK" then
      RefreshGroupReconnectState(button)
      return
    end

    local guid = tonumber(result.guid)
    if not guid or guid <= 0 then
      RefreshGroupReconnectState(button)
      return
    end

    button._mbGroupResolvedGuid = guid

    if result.lifecycleState == "ONLINE" then
      if MultiBot.SetBridgeBotOnlineState then
        MultiBot.SetBridgeBotOnlineState(button, true)
      elseif button.setEnable then
        button.setEnable()
      end
      RefreshGroupReconnectState(button)
      return
    end

    if result.lifecycleState ~= "OFFLINE" or result.reason == "IN_USE" then
      RefreshGroupReconnectState(button)
      return
    end

    button._mbGroupLifecyclePhase = "CONNECTING"
    local lifecycleToken = MultiBot.Comm.RunBotLifecycle("CONNECT", guid, function(lifecycleResult)
      button._mbGroupLifecyclePhase = nil
      if lifecycleResult and lifecycleResult.status == "OK"
          and lifecycleResult.lifecycleState == "ONLINE" then
        if MultiBot.SetBridgeBotOnlineState then
          MultiBot.SetBridgeBotOnlineState(button, true)
        elseif button.setEnable then
          button.setEnable()
        end
      end
      RefreshGroupReconnectState(button)
    end)

    if not lifecycleToken then
      button._mbGroupLifecyclePhase = nil
      RefreshGroupReconnectState(button)
    end
  end)

  if not resolveToken then
    button._mbGroupLifecyclePhase = nil
    RefreshGroupReconnectState(button)
  end

  return true
end

function MultiBot.TryStructuredGroupDisconnect(button)
  if not button or type(button.name) ~= "string" or button.name == "" then
    return false
  end
  if not HasStructuredGroupLifecycle() then
    return false
  end

  -- Structured mode owns this click. Keep the row OFFLINE while the
  -- disconnect is resolving so an intermediate ROSTER cannot reopen it.
  if button._mbGroupDisconnectPending == true then
    return true
  end

  button._mbGroupDisconnectPending = true
  button._mbGroupLifecyclePhase = "DISCONNECT_RESOLVING"

  if MultiBot.SetBridgeBotOnlineState then
    MultiBot.SetBridgeBotOnlineState(button, false)
  else
    HideButtonUnitFrame(button)
    if button.setDisable then
      button.setDisable()
    end
  end

  local function failDisconnect()
    button._mbGroupDisconnectPending = nil
    button._mbGroupLifecyclePhase = nil
    RefreshGroupReconnectState(button)
  end

  local resolveToken = MultiBot.Comm.ResolveBotTarget(button.name, function(result)
    if button._mbGroupDisconnectPending ~= true then
      return
    end

    if not result or result.status ~= "OK" then
      failDisconnect()
      return
    end

    local guid = tonumber(result.guid)
    if not guid or guid <= 0 then
      failDisconnect()
      return
    end

    button._mbGroupResolvedGuid = guid

    if result.lifecycleState == "OFFLINE" then
      -- MB_GROUP_ALREADY_OFFLINE_PENDING_CLEANUP_V1_BEGIN
      -- No disconnect mutation is in flight: BOT_TARGET_RESOLVE already
      -- confirmed OFFLINE, so release the UI latch immediately.
      button._mbGroupDisconnectPending = nil
      -- MB_GROUP_ALREADY_OFFLINE_PENDING_CLEANUP_V1_END
      button._mbGroupLifecyclePhase = nil
      if MultiBot.SetBridgeBotOnlineState then
        MultiBot.SetBridgeBotOnlineState(button, false)
      end
      RefreshGroupReconnectState(button)
      return
    end

    if result.lifecycleState ~= "ONLINE" then
      failDisconnect()
      return
    end

    button._mbGroupLifecyclePhase = "DISCONNECTING"
    local lifecycleToken = MultiBot.Comm.RunBotLifecycle("DISCONNECT", guid, function(lifecycleResult)
      button._mbGroupLifecyclePhase = nil

      if lifecycleResult and lifecycleResult.status == "OK"
          and lifecycleResult.lifecycleState == "OFFLINE" then
        if MultiBot.SetBridgeBotOnlineState then
          MultiBot.SetBridgeBotOnlineState(button, false)
        end
        RefreshGroupReconnectState(button)
        return
      end

      button._mbGroupDisconnectPending = nil
      RefreshGroupReconnectState(button)
    end)

    if not lifecycleToken then
      failDisconnect()
    end
  end)

  if not resolveToken then
    failDisconnect()
  end

  return true
end
-- MB_GROUP_OFFLINE_RECONNECT_V1_END
-- MB_STRUCTURED_GROUP_AUTORECONNECT_V1_BEGIN
local function RefreshStructuredGroupAutoReconnectState()
  if MultiBot.Comm then
    if type(MultiBot.Comm.RequestRoster) == "function" then
      MultiBot.Comm.RequestRoster()
    end
    if type(MultiBot.Comm.RequestStates) == "function" then
      MultiBot.Comm.RequestStates()
    end
  end

  if MultiBot.RelayoutUnitsDisplay then
    MultiBot.RelayoutUnitsDisplay()
  end
end

local function IsStructuredGroupAutoReconnectMember(name)
  if type(name) ~= "string" or name == "" then
    return false
  end

  local key = string.lower(name)
  for _, currentName in ipairs(GetCurrentBridgeGroupMemberNames()) do
    if type(currentName) == "string" and string.lower(currentName) == key then
      return true
    end
  end
  return false
end

function MultiBot.AutoStructuredGroupReconnect()
  if not HasStructuredGroupLifecycle()
      or type(MultiBot.Comm.CanAutoReconnect) ~= "function"
      or not MultiBot.Comm.CanAutoReconnect() then
    return false
  end

  local generation = MultiBot.bridge.connectionGeneration
  local names = GetCurrentBridgeGroupMemberNames()
  if #names <= 0 then
    return false
  end

  if type(MultiBot._structuredGroupAutoReconnect) ~= "table" then
    MultiBot._structuredGroupAutoReconnect = {}
  end

  local state = MultiBot._structuredGroupAutoReconnect
  state.pending = type(state.pending) == "table" and state.pending or {}

  local entries = {}
  for _, name in ipairs(names) do
    if type(name) == "string" and name ~= "" then
      local key = string.lower(name)
      local guildSuppressed = MultiBot.IsGuildStructuredAutoReconnectSuppressed
          and MultiBot.IsGuildStructuredAutoReconnectSuppressed(name)
      if state.pending[key] == nil and not guildSuppressed then
        local entry = {
          key = key,
          name = name,
          phase = "QUEUED",
        }
        state.pending[key] = entry
        table.insert(entries, entry)
      end
    end
  end

  if #entries <= 0 then
    return false
  end

  local batch = {
    remaining = #entries,
    refreshDone = false,
  }

  local function finishEntry(entry)
    if entry.finished == true then
      return
    end
    entry.finished = true

    if state.pending[entry.key] == entry then
      state.pending[entry.key] = nil
    end

    if batch.remaining > 0 then
      batch.remaining = batch.remaining - 1
    end

    if batch.remaining <= 0 and batch.refreshDone ~= true then
      batch.refreshDone = true
      RefreshStructuredGroupAutoReconnectState()
    end
  end

  for _, entry in ipairs(entries) do
    local currentEntry = entry
    currentEntry.phase = "RESOLVING"

    local resolveToken = MultiBot.Comm.ResolveBotTarget(currentEntry.name, function(result)
      if state.pending[currentEntry.key] ~= currentEntry
          or currentEntry.phase ~= "RESOLVING" then
        return
      end

      if not result or result.status ~= "OK" then
        finishEntry(currentEntry)
        return
      end

      local guid = tonumber(result.guid)
      local lifecycleState = string.upper(tostring(result.lifecycleState or ""))
      if not guid or guid <= 0 then
        finishEntry(currentEntry)
        return
      end

      if lifecycleState == "ONLINE" or lifecycleState == "CONNECTING" then
        finishEntry(currentEntry)
        return
      end

      if lifecycleState ~= "OFFLINE" or result.reason == "IN_USE" then
        finishEntry(currentEntry)
        return
      end

      if not MultiBot.Comm.CanAutoReconnect()
          or MultiBot.bridge.connectionGeneration ~= generation
          or not IsStructuredGroupAutoReconnectMember(currentEntry.name) then
        finishEntry(currentEntry)
        return
      end

      if MultiBot.IsGuildStructuredAutoReconnectSuppressed
          and MultiBot.IsGuildStructuredAutoReconnectSuppressed(currentEntry.name) then
        finishEntry(currentEntry)
        return
      end

      currentEntry.phase = "CONNECTING"
      local lifecycleToken = MultiBot.Comm.RunBotLifecycle("AUTO_CONNECT", guid, function()
        if state.pending[currentEntry.key] == currentEntry then
          finishEntry(currentEntry)
        end
      end)

      if not lifecycleToken then
        finishEntry(currentEntry)
      end
    end, true)

    if not resolveToken then
      finishEntry(currentEntry)
    end
  end

  return true
end
-- MB_STRUCTURED_GROUP_AUTORECONNECT_V1_END

function MultiBot.BindUnitToggleHandlers(button, options)
  if not button then
    return nil
  end

  local requireEnabledStateOnRight = options and options.requireEnabledStateOnRight

  button.doRight = function(unitButton)
    if IsCurrentUnitsRoster("players")
        and MultiBot.TryBridgePlayerRosterRightClick
        and MultiBot.TryBridgePlayerRosterRightClick(unitButton) then
      return
    end

    -- Named unit buttons are shared across rosters and may be rebound by
    -- Bridge ROSTER/ALT_ROSTER refreshes. Dispatch Guild at click time and
    -- consume the click before the legacy chat fallback.
    if IsCurrentUnitsRoster("members") then
      if MultiBot.TryGuildRosterRightClick then
        MultiBot.TryGuildRosterRightClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("friends") then
      if MultiBot.TryFriendRosterRightClick then
        MultiBot.TryFriendRosterRightClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("favorites") then
      if MultiBot.TryFavoriteRosterRightClick then
        MultiBot.TryFavoriteRosterRightClick(unitButton)
      end
      return
    end

    if requireEnabledStateOnRight and unitButton.state == false then
      return
    end

    if IsCurrentUnitsRoster("actives")
        and IsBridgeRosterBotActive(unitButton.name)
        and MultiBot.TryStructuredGroupDisconnect
        and MultiBot.TryStructuredGroupDisconnect(unitButton) then
      return
    end

  end

  button.doLeft = function(unitButton)
    if IsCurrentUnitsRoster("players")
        and MultiBot.TryBridgePlayerRosterLeftClick
        and MultiBot.TryBridgePlayerRosterLeftClick(unitButton) then
      return
    end

    -- Same invariant for Guild left-click even if another roster rebound
    -- this shared button after the Guild roster was rendered.
    if IsCurrentUnitsRoster("members") then
      if MultiBot.TryGuildRosterLeftClick then
        MultiBot.TryGuildRosterLeftClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("friends") then
      if MultiBot.TryFriendRosterLeftClick then
        MultiBot.TryFriendRosterLeftClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("favorites") then
      if MultiBot.TryFavoriteRosterLeftClick then
        MultiBot.TryFavoriteRosterLeftClick(unitButton)
      end
      return
    end

    if unitButton.state then
      if unitButton.parent and unitButton.parent.frames and unitButton.parent.frames[unitButton.name] ~= nil then
        if unitButton._mbGroupRejoinCollapsed == true then
          unitButton._mbGroupRejoinCollapsed = false
        end
        MultiBot.ShowHideSwitch(unitButton.parent.frames[unitButton.name])
      end
      return
    end

    if IsCurrentUnitsRoster("actives")
        and IsBridgeRosterBotActive(unitButton.name)
        and MultiBot.TryStructuredGroupReconnect
        and MultiBot.TryStructuredGroupReconnect(unitButton) then
      return
    end

    return
  end

  button._mbUnitToggleBound = true
  return button
end

-- MB_ISSUE33_SELF_BOT_V1_UI_BEGIN
local function SetBridgeSelfBotButtonState(active)
  local playerName = type(UnitName) == "function" and UnitName("player") or nil
  local units = MultiBot.frames
      and MultiBot.frames["MultiBar"]
      and MultiBot.frames["MultiBar"].frames
      and MultiBot.frames["MultiBar"].frames["Units"]
      or nil
  local button = units and units.buttons and playerName and units.buttons[playerName] or nil
  if not button then
    return false
  end

  if active == true then
    if button.setEnable then
      button.setEnable()
    end
  elseif button.setDisable then
    button.setDisable()
  end

  button._mbSelfBotPending = false

  if MultiBot.RelayoutUnitsDisplay then
    MultiBot.RelayoutUnitsDisplay()
  end

  return true
end

function MultiBot.OnBridgeSelfBotState(active, _)
  return SetBridgeSelfBotButtonState(active == true)
end

local function BindBridgeSelfBotHandler(button)
  if not button then
    return nil
  end

  button.doLeft = function(pButton)
    if pButton._mbSelfBotPending then
      return
    end

    local bridge = MultiBot.bridge
    local comm = MultiBot.Comm
    if bridge and bridge.connected == true and bridge.selfBotCapable == true
        and comm and type(comm.RunSelfBot) == "function" then
      local desiredState = pButton.state and "DISABLE" or "ENABLE"
      pButton._mbSelfBotPending = true

      local token = comm.RunSelfBot(desiredState, function()
        pButton._mbSelfBotPending = false
      end)

      if not token then
        pButton._mbSelfBotPending = false
      end
      return
    end

  end

  button._mbSelfBotHandlerBound = true
  return button
end
-- MB_ISSUE33_SELF_BOT_V1_UI_END

-- MB_ADDON_ALT_ROSTER_UI_V1_BEGIN
local function RemoveBridgeAltNameFromList(list, name)
  if type(list) ~= "table" or type(name) ~= "string" then
    return false
  end

  local removed = false
  for index = #list, 1, -1 do
    if list[index] == name then
      table.remove(list, index)
      removed = true
    end
  end
  return removed
end

local function IsBridgeMainRosterName(name)
  if type(name) ~= "string" or name == "" then
    return false
  end

  local roster = MultiBot.bridge and MultiBot.bridge.roster or nil
  if type(roster) ~= "table" then
    return false
  end

  local key = string.lower(name)
  for index = 1, #roster do
    local entry = roster[index]
    if entry and type(entry.name) == "string"
        and string.lower(entry.name) == key then
      return true
    end
  end
  return false
end

function MultiBot.GetBridgeAltEntry(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  local roster = MultiBot.bridge and MultiBot.bridge.altRoster or nil
  if type(roster) ~= "table" then
    return nil
  end

  local key = string.lower(name)
  for index = 1, #roster do
    local entry = roster[index]
    if entry and type(entry.name) == "string"
        and string.lower(entry.name) == key then
      return entry
    end
  end
  return nil
end

function MultiBot.IsBridgeAltUnavailable(name)
  local entry = MultiBot.GetBridgeAltEntry and MultiBot.GetBridgeAltEntry(name) or nil
  if not entry then
    return false
  end
  return string.upper(tostring(entry.state or "")) ~= "ONLINE"
end

function MultiBot.IsBridgePlayerRosterBotOnline(button, name)
  if not button then
    return false
  end

  local resolvedName = type(name) == "string" and name or button.name
  local playerName = type(UnitName) == "function" and UnitName("player") or nil
  if type(resolvedName) == "string" and resolvedName ~= ""
      and type(playerName) == "string" and playerName ~= ""
      and string.lower(resolvedName) == string.lower(playerName) then
    return button.state == true
  end

  local entry = MultiBot.GetBridgeAltEntry
      and MultiBot.GetBridgeAltEntry(resolvedName) or nil
  if entry then
    return string.upper(tostring(entry.state or "OFFLINE")) == "ONLINE"
  end

  if button._mbBridgeOnline ~= nil then
    return button._mbBridgeOnline == true
  end

  return button.state == true
end

local function BuildBridgeAltTooltip(button, entry)
  local className = button and button.class or GetBridgeRosterClass(entry and entry.classId)
  className = className or "UNKNOWN"

  local displayClass = className
  if MultiBot.GetClassDisplay then
    displayClass = MultiBot.GetClassDisplay(className) or className
  end

  local level = tonumber(entry and entry.level or 0) or 0
  local name = entry and entry.name or (button and button.name) or ""
  local prefix = displayClass .. " - "
  if level > 0 then
    prefix = prefix .. tostring(level) .. " - "
  end

  return prefix .. name .. "\n" .. MultiBot.L(
    "tips.unit.altbot",
    "Account alt\nLeft-click while offline to log in.\nLeft-click while online to open controls.\nRight-click while online to log out."
  )
end

local function UpdateBridgeAltButton(button, entry)
  if not button or type(entry) ~= "table" then
    return false
  end

  local botClass = GetBridgeRosterClass(entry.classId)
  button.class = botClass
  button.classId = tonumber(entry.classId or 0) or 0
  button.level = tonumber(entry.level or 0) or 0
  button._mbAltGuid = tonumber(entry.guid)
  button._mbAltState = string.upper(tostring(entry.state or "OFFLINE"))
  button._mbAltEntry = entry

  local texture = "Interface\\Icons\\INV_Misc_QuestionMark"
  if string.lower(botClass or "unknown") ~= "unknown" then
    texture = "Interface\\AddOns\\MultiBot\\Icons\\class_"
        .. string.lower(botClass) .. ".blp"
  end

  local tooltip = BuildBridgeAltTooltip(button, entry)
  if button.setButton then
    button.setButton(texture, tooltip)
  elseif button.icon and button.icon.SetTexture then
    button.icon:SetTexture(
      MultiBot.SafeTexturePath and MultiBot.SafeTexturePath(texture) or texture
    )
    button.tip = tooltip
  end
  return true
end

local function OpenBridgePlayerRosterControls(unitButton)
  if not unitButton then
    return
  end

  if unitButton.parent and unitButton.parent.frames
      and unitButton.parent.frames[unitButton.name] ~= nil then
    if unitButton._mbGroupRejoinCollapsed == true then
      unitButton._mbGroupRejoinCollapsed = false
    end
    MultiBot.ShowHideSwitch(unitButton.parent.frames[unitButton.name])
  end
end

local function ApplyBridgePlayerRosterAltVisual(unitButton, lifecycleState)
  if not unitButton or not IsCurrentUnitsRoster("players") then
    return false
  end

  local state = string.upper(tostring(lifecycleState or "OFFLINE"))
  if state == "ONLINE" then
    if unitButton.setEnable then
      unitButton.setEnable()
    end
  else
    if unitButton.setDisable then
      unitButton.setDisable()
    end
    HideButtonUnitFrame(unitButton)
  end
  return true
end

function MultiBot.TryBridgePlayerRosterLeftClick(unitButton)
  if not unitButton or type(unitButton.name) ~= "string" or unitButton.name == "" then
    return false
  end

  local playerName = type(UnitName) == "function" and UnitName("player") or nil
  if type(playerName) == "string" and playerName ~= ""
      and string.lower(unitButton.name) == string.lower(playerName) then
    return false
  end

  if unitButton._mbAltGuid then
    if unitButton._mbAltLifecyclePending then
      return true
    end

    local lifecycleState = string.upper(tostring(unitButton._mbAltState or "OFFLINE"))
    if lifecycleState == "ONLINE" then
      OpenBridgePlayerRosterControls(unitButton)
      return true
    end

    if lifecycleState ~= "OFFLINE" then
      return true
    end

    local bridge = MultiBot.bridge
    local comm = MultiBot.Comm
    if not (bridge and bridge.connected == true
        and bridge.altRosterCapable == true
        and bridge.botLifecycleCapable == true
        and comm and type(comm.RunBotLifecycle) == "function") then
      return true
    end

    unitButton._mbAltLifecyclePending = true
    unitButton._mbAltState = "CONNECTING"
    if unitButton._mbAltEntry then
      unitButton._mbAltEntry.state = "CONNECTING"
    end
    ApplyBridgePlayerRosterAltVisual(unitButton, "CONNECTING")

    local token = comm.RunBotLifecycle("CONNECT", unitButton._mbAltGuid)
    if not token then
      unitButton._mbAltLifecyclePending = false
      unitButton._mbAltState = "OFFLINE"
      if unitButton._mbAltEntry then
        unitButton._mbAltEntry.state = "OFFLINE"
      end
      ApplyBridgePlayerRosterAltVisual(unitButton, "OFFLINE")
    else
      unitButton._mbAltLifecycleToken = token
    end

    if MultiBot.RelayoutUnitsDisplay then
      MultiBot.RelayoutUnitsDisplay()
    end
    return true
  end

  if unitButton.bridge ~= nil then
    if MultiBot.IsBridgePlayerRosterBotOnline
        and MultiBot.IsBridgePlayerRosterBotOnline(unitButton, unitButton.name) then
      OpenBridgePlayerRosterControls(unitButton)
      return true
    end

    if MultiBot.TryStructuredGroupReconnect
        and MultiBot.TryStructuredGroupReconnect(unitButton) then
      return true
    end
  end

  return false
end

function MultiBot.TryBridgePlayerRosterRightClick(unitButton)
  if not unitButton or type(unitButton.name) ~= "string" or unitButton.name == "" then
    return false
  end

  local playerName = type(UnitName) == "function" and UnitName("player") or nil
  if type(playerName) == "string" and playerName ~= ""
      and string.lower(unitButton.name) == string.lower(playerName) then
    return false
  end

  if unitButton._mbAltGuid then
    if unitButton._mbAltLifecyclePending then
      return true
    end

    local lifecycleState = string.upper(tostring(unitButton._mbAltState or "OFFLINE"))
    if lifecycleState ~= "ONLINE" then
      return true
    end

    local bridge = MultiBot.bridge
    local comm = MultiBot.Comm
    if not (bridge and bridge.connected == true
        and bridge.altRosterCapable == true
        and bridge.botLifecycleCapable == true
        and comm and type(comm.RunBotLifecycle) == "function") then
      return true
    end

    unitButton._mbAltLifecyclePending = true
    unitButton._mbAltState = "DISCONNECTING"
    if unitButton._mbAltEntry then
      unitButton._mbAltEntry.state = "DISCONNECTING"
    end
    ApplyBridgePlayerRosterAltVisual(unitButton, "DISCONNECTING")

    local token = comm.RunBotLifecycle("DISCONNECT", unitButton._mbAltGuid)
    if not token then
      unitButton._mbAltLifecyclePending = false
      unitButton._mbAltState = "ONLINE"
      if unitButton._mbAltEntry then
        unitButton._mbAltEntry.state = "ONLINE"
      end
      ApplyBridgePlayerRosterAltVisual(unitButton, "ONLINE")
    else
      unitButton._mbAltLifecycleToken = token
    end

    if MultiBot.RelayoutUnitsDisplay then
      MultiBot.RelayoutUnitsDisplay()
    end
    return true
  end

  if unitButton.bridge ~= nil then
    local isOnline = MultiBot.IsBridgePlayerRosterBotOnline
        and MultiBot.IsBridgePlayerRosterBotOnline(unitButton, unitButton.name)
    if not isOnline then
      return true
    end

    if MultiBot.TryStructuredGroupDisconnect
        and MultiBot.TryStructuredGroupDisconnect(unitButton) then
      return true
    end
  end

  return false
end

local function BindBridgeAltBotHandler(button)
  if not button or not button._mbAltGuid then
    return nil
  end

  button.doLeft = function(unitButton)
    -- ALT_ROSTER can rebind the same named button object. Guild retains
    -- click-time ownership when the displayed roster is "members".
    if IsCurrentUnitsRoster("members") then
      if MultiBot.TryGuildRosterLeftClick then
        MultiBot.TryGuildRosterLeftClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("friends") then
      if MultiBot.TryFriendRosterLeftClick then
        MultiBot.TryFriendRosterLeftClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("favorites") then
      if MultiBot.TryFavoriteRosterLeftClick then
        MultiBot.TryFavoriteRosterLeftClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("actives") then
      local isOnline = MultiBot.IsUnitBotOnline
          and MultiBot.IsUnitBotOnline(unitButton, unitButton.name)
      if isOnline then
        OpenBridgePlayerRosterControls(unitButton)
      elseif IsBridgeRosterBotActive(unitButton.name)
          and MultiBot.TryStructuredGroupReconnect then
        MultiBot.TryStructuredGroupReconnect(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("players") then
      MultiBot.TryBridgePlayerRosterLeftClick(unitButton)
      return
    end
  end

  button.doRight = function(unitButton)
    -- Never allow a Guild right-click to inherit ALT/Group ownership.
    if IsCurrentUnitsRoster("members") then
      if MultiBot.TryGuildRosterRightClick then
        MultiBot.TryGuildRosterRightClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("friends") then
      if MultiBot.TryFriendRosterRightClick then
        MultiBot.TryFriendRosterRightClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("favorites") then
      if MultiBot.TryFavoriteRosterRightClick then
        MultiBot.TryFavoriteRosterRightClick(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("actives") then
      local isOnline = MultiBot.IsUnitBotOnline
          and MultiBot.IsUnitBotOnline(unitButton, unitButton.name)
      if isOnline and IsBridgeRosterBotActive(unitButton.name)
          and MultiBot.TryStructuredGroupDisconnect then
        MultiBot.TryStructuredGroupDisconnect(unitButton)
      end
      return
    end

    if IsCurrentUnitsRoster("players") then
      MultiBot.TryBridgePlayerRosterRightClick(unitButton)
      return
    end
  end

  button._mbAltLifecycleBound = true
  return button
end

function MultiBot.OnBridgeAltLifecycleResult(result)
  if type(result) ~= "table" then
    return false
  end

  local guid = tonumber(result.guid)
  local name = type(result.name) == "string" and result.name or ""
  local units = MultiBot.frames
      and MultiBot.frames["MultiBar"]
      and MultiBot.frames["MultiBar"].frames
      and MultiBot.frames["MultiBar"].frames["Units"]
      or nil

  local button = nil
  if units and units.buttons then
    if name ~= "" then
      button = units.buttons[name]
    end

    if not button and guid then
      for _, candidate in pairs(units.buttons) do
        if candidate
            and (tonumber(candidate._mbAltGuid) == guid
                or tonumber(candidate._mbGuildResolvedGuid) == guid) then
          button = candidate
          break
        end
      end
    end
  end

  local lifecycleState = string.upper(tostring(result.lifecycleState or ""))
  local lifecycleStatus = string.upper(tostring(result.status or ""))
  local lifecycleConfirmed = lifecycleStatus == "OK" or lifecycleStatus == "PENDING"

  if button and lifecycleState ~= "" then
    button._mbAltState = lifecycleState
    if button._mbAltEntry then
      button._mbAltEntry.state = lifecycleState
    end

    if result.final == true then
      button._mbAltLifecyclePending = false
      button._mbAltLifecycleToken = nil
    end

    if button._mbAltEntry then
      UpdateBridgeAltButton(button, button._mbAltEntry)
    end
    ApplyBridgePlayerRosterAltVisual(button, lifecycleState)

    -- Persist only confirmed Bridge lifecycle evidence for the shared bot
    -- object. ERR fallback states are synthetic and are not authoritative.
    if lifecycleConfirmed
        and (lifecycleState == "ONLINE"
            or lifecycleState == "OFFLINE"
            or lifecycleState == "CONNECTING"
            or lifecycleState == "DISCONNECTING") then
      if guid and guid > 0 then
        button._mbGuildResolvedGuid = guid
      end
      button._mbGuildBridgeState = lifecycleState

      -- Only confirmed ONLINE Bridge evidence can release a prior manual
      -- Guild OFFLINE intent. GuildRoster ONLINE is not sufficient.
      if lifecycleState == "ONLINE"
          and MultiBot.SetGuildRosterManualOffline then
        MultiBot.SetGuildRosterManualOffline(button, false)
      end
    end
  end

  if MultiBot.RelayoutUnitsDisplay then
    MultiBot.RelayoutUnitsDisplay()
  end
  return true
end

function MultiBot.ApplyBridgeAltRosterToPlayers(roster, options)
  if type(roster) ~= "table" then
    return false
  end

  if not (MultiBot.frames and MultiBot.frames["MultiBar"]
          and MultiBot.frames["MultiBar"].frames
          and MultiBot.frames["MultiBar"].frames["Units"]
          and MultiBot.addPlayer) then
    return false
  end

  local units = MultiBot.frames["MultiBar"].frames["Units"]
  local buttons = units.buttons or {}
  local frames = units.frames or {}
  local newAltNames = {}
  local previousAltNames = type(MultiBot._bridgeAltNames) == "table"
      and MultiBot._bridgeAltNames or {}

  for index = 1, #roster do
    local entry = roster[index]
    if entry and type(entry.name) == "string" and entry.name ~= "" then
      newAltNames[string.lower(entry.name)] = entry.name
    end
  end

  for oldKey, oldName in pairs(previousAltNames) do
    if not newAltNames[oldKey] then
      local oldButton = buttons[oldName]
      if oldButton and oldButton._mbAltGuid then
        oldButton._mbAltGuid = nil
        oldButton._mbAltState = nil
        oldButton._mbAltEntry = nil
        oldButton._mbAltLifecyclePending = nil
        oldButton._mbAltLifecycleToken = nil
        oldButton._mbAltLifecycleBound = nil

        if not IsBridgeMainRosterName(oldName) then
          if frames[oldName] then
            frames[oldName]:Hide()
          end
          oldButton:Hide()
          if oldButton.setDisable then
            oldButton.setDisable()
          end
          RemoveBridgeAltNameFromList(MultiBot.index.players, oldName)
          for _, classList in pairs(MultiBot.index.classes.players or {}) do
            RemoveBridgeAltNameFromList(classList, oldName)
          end
        end
      end
    end
  end

  MultiBot._bridgeAltNames = newAltNames

  for index = 1, #roster do
    local entry = roster[index]
    if entry and type(entry.name) == "string" and entry.name ~= "" then
      local botClass = GetBridgeRosterClass(entry.classId)
      local button = MultiBot.addPlayer(botClass, entry.name)
      if button then
        button._mbFavoritePlaceholder = nil
        UpdateBridgeAltButton(button, entry)
        BindBridgeAltBotHandler(button)

        local lifecycleState = string.upper(tostring(entry.state or "OFFLINE"))
        ApplyBridgePlayerRosterAltVisual(button, lifecycleState)
      end
    end
  end

  if not (options and options.deferRelayout) and MultiBot.RelayoutUnitsDisplay then
    MultiBot.RelayoutUnitsDisplay()
  end
  return true
end
-- MB_ADDON_ALT_ROSTER_UI_V1_END

function MultiBot.SyncBridgeRosterToPlayers(roster)
  if type(roster) ~= "table" then
    return false
  end

  if MultiBot.ObserveFavoriteRosterRefresh then
    MultiBot.ObserveFavoriteRosterRefresh(roster)
  end

  if not (MultiBot.frames and MultiBot.frames["MultiBar"]
          and MultiBot.frames["MultiBar"].frames
          and MultiBot.frames["MultiBar"].frames["Units"]
          and MultiBot.addPlayer
          and MultiBot.addSelf) then
    return false
  end

  local units = MultiBot.frames["MultiBar"].frames["Units"]
  local buttons = units.buttons or {}
  local frames = units.frames or {}
  local visibleNames = {}
  local previousActive = {}
  local actualGroupMembers = GetCurrentBridgeGroupMemberNames()

  -- Loaded main-bot presence is authoritative for connection truth.
  -- Reset only buttons previously identified by a Bridge main ROSTER;
  -- current entries are marked ONLINE again below.
  for _, existingButton in pairs(buttons) do
    if existingButton and existingButton.bridge ~= nil then
      existingButton._mbBridgeOnline = false
    end
  end

  for _, activeName in ipairs(MultiBot.index.actives or {}) do
    if type(activeName) == "string" and activeName ~= "" then
      previousActive[string.lower(activeName)] = true
    end
  end

  local playerName = nil
  if type(UnitName) == "function" then
    playerName = UnitName("player")
  end
  if type(playerName) == "string" and playerName ~= "" then
    visibleNames[playerName] = true
  end

  for _, entry in ipairs(roster) do
    if entry and type(entry.name) == "string" and entry.name ~= "" then
      visibleNames[entry.name] = true
    end
  end

  -- Membership in the players roster is broader than loaded-bot presence.
  -- Keep every current ALT_ROSTER character visible even when it disappears
  -- from the main ROSTER after a structured disconnect. Its ALT lifecycle
  -- state will be reapplied below by ApplyBridgeAltRosterToPlayers().
  if MultiBot.bridge and type(MultiBot.bridge.altRoster) == "table" then
    for _, altEntry in ipairs(MultiBot.bridge.altRoster) do
      if altEntry and type(altEntry.name) == "string" and altEntry.name ~= "" then
        visibleNames[altEntry.name] = true
      end
    end
  end

  -- A loaded Bridge bot that is still a real party/raid member remains a
  -- member of "players" even after BOT_LIFECYCLE disconnect removes it from
  -- the main ROSTER. Require prior Bridge/ALT bot identity so ordinary human
  -- party members cannot be pulled into the bot roster by name alone.
  for _, groupName in ipairs(actualGroupMembers) do
    local groupButton = buttons[groupName]
    if groupButton and (groupButton.bridge ~= nil or groupButton._mbAltGuid ~= nil) then
      visibleNames[groupName] = true
    end
  end

  for name, btn in pairs(buttons) do
    if btn and btn.roster == "players" and not visibleNames[name] then
      local frame = frames[name]
      if frame then
        frame:Hide()
      end
      btn:Hide()
      if btn.setDisable then
        btn.setDisable()
      end
    end
  end

  MultiBot.index.players = {}
  MultiBot.index.classes.players = {}
  MultiBot.index.actives = {}
  MultiBot.index.classes.actives = {}

  if type(playerName) == "string" and playerName ~= "" and type(UnitClass) == "function" then
    local _, playerClassToken = UnitClass("player")
    local playerClass = MultiBot.toClass(playerClassToken or "UNKNOWN")
    local selfButton = MultiBot.addSelf(playerClass, playerName)
    if selfButton then
      if MultiBot.bridge and MultiBot.bridge.selfBotLastActive == true then
        if selfButton.setEnable then
          selfButton.setEnable()
        end
      elseif selfButton.setDisable then
        selfButton.setDisable()
      end

      BindBridgeSelfBotHandler(selfButton)

      if MultiBot.bridge and MultiBot.bridge.connected == true
          and MultiBot.bridge.selfBotCapable == true
          and MultiBot.Comm and type(MultiBot.Comm.RequestSelfBotState) == "function" then
        MultiBot.Comm.RequestSelfBotState()
      end
    end
  end

  for _, entry in ipairs(roster) do
    if entry and type(entry.name) == "string" and entry.name ~= "" then
      local botClass = GetBridgeRosterClass(entry.classId)
      local button = MultiBot.addPlayer(botClass, entry.name)
      if button then
        button._mbFavoritePlaceholder = nil
        local disconnectPending = button._mbGroupDisconnectPending == true
        button._mbBridgeOnline = not disconnectPending
        local isActive = IsBridgeRosterBotActive(entry.name)

        button.class = botClass
        button.classId = tonumber(entry.classId or 0) or 0
        button.level = tonumber(entry.level or 0) or 0
        button.mapId = tonumber(entry.mapId or 0) or 0
        button.alive = entry.alive and true or false
        button.hpPct = tonumber(entry.hpPct or 0) or 0
        button.mpPct = tonumber(entry.mpPct or 0) or 0
        button.bridge = entry
        UpdateBridgeUnitButton(button, botClass, button.level, entry.name)

        if MultiBot.BindUnitToggleHandlers then
          MultiBot.BindUnitToggleHandlers(button, { requireEnabledStateOnRight = true })
        end

        if isActive then
          if MultiBot.index.classes.actives[botClass] == nil then
            MultiBot.index.classes.actives[botClass] = {}
          end
          table.insert(MultiBot.index.classes.actives[botClass], entry.name)
          table.insert(MultiBot.index.actives, entry.name)
          if disconnectPending then
            if button.setDisable then
              button.setDisable()
            end
            HideButtonUnitFrame(button)
          elseif button.setEnable then
            button.setEnable()
          end

          local activeKey = string.lower(entry.name)
          if previousActive[activeKey] ~= true
              and MultiBot.bridge and MultiBot.bridge.connected
              and MultiBot.Comm and type(MultiBot.Comm.RequestState) == "function" then
            local stateRequest = MultiBot.Comm.RequestState(entry.name)
            if stateRequest then
              button.waitFor = "BRIDGE_STATE"
            end
          end
        else
          if button.setDisable then
            button.setDisable()
          end
        end
      end
    end
  end

  local activeSeen = {}
  for _, activeName in ipairs(MultiBot.index.actives or {}) do
    if type(activeName) == "string" and activeName ~= "" then
      activeSeen[string.lower(activeName)] = true
    end
  end

  for _, groupName in ipairs(actualGroupMembers) do
    local key = string.lower(groupName)
    if activeSeen[key] ~= true then
      local button = buttons[groupName]
      if button then
        local botClass = MultiBot.toClass(button.class or "UNKNOWN")
        if MultiBot.index.classes.actives[botClass] == nil then
          MultiBot.index.classes.actives[botClass] = {}
        end
        table.insert(MultiBot.index.classes.actives[botClass], groupName)
        table.insert(MultiBot.index.actives, groupName)
        activeSeen[key] = true

        -- The same known bot remains a member of "players" while it is still
        -- physically present in the party/raid, even when disconnected and
        -- therefore absent from the main Bridge ROSTER. Do not extend this to
        -- arbitrary human group members that merely have a shared social row.
        if button.bridge ~= nil or button._mbAltGuid ~= nil then
          if MultiBot.index.classes.players[botClass] == nil then
            MultiBot.index.classes.players[botClass] = {}
          end
          table.insert(MultiBot.index.classes.players[botClass], groupName)
          table.insert(MultiBot.index.players, groupName)
        end

        -- A real group member missing from the Bridge loaded-bot roster is
        -- retained as an offline reconnectable row, not as a stale member.
        -- Absence from the authoritative ROSTER also confirms any pending
        -- structured group disconnect.
        button._mbGroupDisconnectPending = nil
        button._mbBridgeOnline = false
        if button.setDisable then
          button.setDisable()
        end
      end
    end
  end

  if MultiBot.ProcessPendingAddClassRoster then
    MultiBot.ProcessPendingAddClassRoster(roster)
  end

  if MultiBot.ApplyBridgeAltRosterToPlayers
      and MultiBot.bridge
      and type(MultiBot.bridge.altRoster) == "table" then
    MultiBot.ApplyBridgeAltRosterToPlayers(
      MultiBot.bridge.altRoster,
      { deferRelayout = true }
    )
  end

  if MultiBot.UpdateFavoritesIndex then
    MultiBot.UpdateFavoritesIndex()
  end

  if MultiBot.ApplyAllBridgeStates then
    MultiBot.ApplyAllBridgeStates()
  end

  if MultiBot.RefreshEveryGroupActions then
    MultiBot.RefreshEveryGroupActions()
  end

   if MultiBot.RelayoutUnitsDisplay then
     MultiBot.RelayoutUnitsDisplay()
   end

  return true
end

function MultiBot.GetCachedBridgeState(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  if not (MultiBot and MultiBot.bridge and MultiBot.bridge.states) then
    return nil
  end

  return MultiBot.bridge.states[string.lower(name)]
end

function MultiBot.ApplyAllBridgeStates()
  if not (MultiBot and MultiBot.bridge and MultiBot.bridge.states) then
    return 0
  end

  local applied = 0
  for _, entry in pairs(MultiBot.bridge.states) do
    if type(entry) == "table" and entry.name and MultiBot.ApplyBridgeBotState then
      if MultiBot.ApplyBridgeBotState(entry.name, entry.combat or "", entry.normal or "") then
        applied = applied + 1
      end
    end
  end

  return applied
end

function MultiBot.GetCachedBridgeDetail(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  if not (MultiBot and MultiBot.bridge and MultiBot.bridge.details) then
    return nil
  end

  return MultiBot.bridge.details[string.lower(name)]
end

local function NormalizeBridgeDetailStoreGender(value)
  local gender = tostring(value or "")
  local normalized = string.lower(gender)

  if normalized == "male" or normalized == "m" or normalized == "[m]" then
    return "[M]"
  end

  if normalized == "female" or normalized == "f" or normalized == "[f]" then
    return "[F]"
  end

  if string.match(gender, "^%[[^%],]+%]$") then
    return gender
  end

  return "[?]"
end

local function BuildBridgeDetailStoreValue(detail)
  if type(detail) ~= "table" or type(detail.name) ~= "string" or detail.name == "" then
    return nil
  end

  local classCanon = (MultiBot.toClass and MultiBot.toClass(detail.className or detail.class or "Unknown")) or "Unknown"
  if classCanon == "" then
    classCanon = "Unknown"
  end

  local talent1 = tonumber(detail.talent1 or 0) or 0
  local talent2 = tonumber(detail.talent2 or 0) or 0
  local talent3 = tonumber(detail.talent3 or 0) or 0
  local tabIndex = 1
  if talent3 > talent2 and talent3 > talent1 then
    tabIndex = 3
  elseif talent2 > talent3 and talent2 > talent1 then
    tabIndex = 2
  end

  local special = tostring(classCanon)
  if MultiBot.L and classCanon ~= "Unknown" then
    local localized = MultiBot.L("info.talent." .. classCanon .. tabIndex)
    if localized and localized ~= "" then
      special = (MultiBot.CLEAR and MultiBot.CLEAR(localized, 1)) or localized
    end
  end

  local classDisplay = (MultiBot.GetClassDisplay and MultiBot.GetClassDisplay(classCanon)) or classCanon
  local race = tostring(detail.race or "Unknown")
  local gender = NormalizeBridgeDetailStoreGender(detail.gender)
  local talents = talent1 .. "/" .. talent2 .. "/" .. talent3
  local level = tonumber(detail.level or 0) or 0
  local score = tonumber(detail.score or 0) or 0

  return race .. "," .. gender .. "," .. special .. "," .. talents .. "," .. classDisplay .. "," .. level .. "," .. score
end

function MultiBot.ApplyBridgeBotDetail(detail)
  if type(detail) ~= "table" or type(detail.name) ~= "string" or detail.name == "" then
    return false
  end

  local value = BuildBridgeDetailStoreValue(detail)
  if not value then
    return false
  end

  local storedValue
  if MultiBot.SetGlobalBotEntry then
    storedValue = MultiBot.SetGlobalBotEntry(detail.name, value)
  else
    if type(_G.MultiBotGlobalSave) ~= "table" then
      _G.MultiBotGlobalSave = {}
    end
    _G.MultiBotGlobalSave[detail.name] = value
    storedValue = value
  end

  if not storedValue then
    return false
  end

  local units = MultiBot.frames
      and MultiBot.frames["MultiBar"]
      and MultiBot.frames["MultiBar"].frames
      and MultiBot.frames["MultiBar"].frames["Units"]
  local button = units and units.buttons and units.buttons[detail.name]
  local classCanon = (MultiBot.toClass
      and MultiBot.toClass(detail.className or detail.class or "Unknown"))
      or "Unknown"

  if button then
    UpdateBridgeUnitButton(button, classCanon, detail.level, detail.name)
  end

  if MultiBot.IsFavorite and MultiBot.IsFavorite(detail.name)
      and MultiBot.UpdateFavoritesIndex then
    MultiBot.UpdateFavoritesIndex()
  end

  if MultiBot.raidus and MultiBot.raidus.refreshPreservingLayout and MultiBot.raidus.IsShown and MultiBot.raidus:IsShown() then
    MultiBot.raidus.refreshPreservingLayout()
  end

  return true
end


local function RequestBridgeUnitsRelayout()
  if MultiBot._bridgeUnitsRelayoutPending then
    return
  end

  MultiBot._bridgeUnitsRelayoutPending = true

  local function runRelayout()
    MultiBot._bridgeUnitsRelayoutPending = nil
    if MultiBot.RelayoutUnitsDisplay then
      MultiBot.RelayoutUnitsDisplay()
    end
  end

  if MultiBot.NextTick then
    MultiBot.NextTick(runRelayout)
  elseif MultiBot.TimerAfter then
    MultiBot.TimerAfter(0, runRelayout)
  else
    runRelayout()
  end
end

local function ShouldRebuildBridgeUnitFrame(unitFrame, button, combat, normal)
  if not unitFrame or not button then
    return true
  end

  if unitFrame._mbBridgeBuilt ~= true then
    return true
  end

  if unitFrame._mbBridgeClass ~= button.class then
    return true
  end

  if unitFrame._mbBridgeCombat ~= combat then
    return true
  end

  if unitFrame._mbBridgeNormal ~= normal then
    return true
  end

  return false
end

local function MarkBridgeUnitFrameBuilt(unitFrame, button, combat, normal)
  if not unitFrame or not button then
    return
  end

  unitFrame._mbBridgeBuilt = true
  unitFrame._mbBridgeClass = button.class
  unitFrame._mbBridgeCombat = combat
  unitFrame._mbBridgeNormal = normal
end



local function IsBridgeUnitDisplayedNow(name)
  if type(name) ~= "string" or name == "" then
    return false
  end

  local multiBar = MultiBot.frames and MultiBot.frames["MultiBar"] or nil
  local unitsButton = multiBar and multiBar.buttons and multiBar.buttons["Units"] or nil
  local visibleNames = unitsButton and unitsButton._visibleNames or nil
  if type(visibleNames) ~= "table" then
    return false
  end

  for index = 1, #visibleNames do
    if visibleNames[index] == name then
      return true
    end
  end

  return false
end

local function BuildBridgeUnitFrame(units, button, name, combat, normal, preserveShown)
  if not (units and button and button.class and button.class ~= "") then
    return nil
  end

  local existingFrame = units.frames and units.frames[name] or nil
  local wasShown = preserveShown and existingFrame and existingFrame.IsShown and existingFrame:IsShown()
  local unitFrame = units.addFrame(name, -34, 2)
  if not unitFrame then
    return nil
  end

  if unitFrame.Hide then
    unitFrame:Hide()
  end

  unitFrame.class = button.class
  unitFrame.name = button.name or name

  local classBuilder = MultiBot["add" .. button.class]
  if type(classBuilder) == "function" then
    classBuilder(unitFrame, combat, normal)
  end

  if MultiBot.addEvery then
    MultiBot.addEvery(unitFrame, combat, normal)
  end

  MarkBridgeUnitFrameBuilt(unitFrame, button, combat, normal)

  if wasShown and unitFrame.Show then
    unitFrame:Show()
  elseif unitFrame.Hide then
    unitFrame:Hide()
  end

  return unitFrame
end

function MultiBot.EnsureBridgeUnitFrame(name)
  if type(name) ~= "string" or name == "" then
    return nil
  end

  if not (MultiBot.frames and MultiBot.frames["MultiBar"]
          and MultiBot.frames["MultiBar"].frames
          and MultiBot.frames["MultiBar"].frames["Units"]) then
    return nil
  end

  local units = MultiBot.frames["MultiBar"].frames["Units"]
  local button = units.buttons and units.buttons[name] or nil
  local isOnline = button and (
      (MultiBot.IsUnitBotOnline and MultiBot.IsUnitBotOnline(button, name))
      or (not MultiBot.IsUnitBotOnline and button.state == true)
  )
  if not button or not isOnline or not button.class or button.class == "" then
    return nil
  end

  local combat = button.combat or ""
  local normal = button.normal or ""
  local existingFrame = units.frames and units.frames[name] or nil

  if not ShouldRebuildBridgeUnitFrame(existingFrame, button, combat, normal) then
    return existingFrame
  end

  return BuildBridgeUnitFrame(units, button, name, combat, normal, false)
end

function MultiBot.ApplyBridgeBotState(name, combat, normal)
  if type(name) ~= "string" or name == "" then
    return false
  end

  combat = combat or ""
  normal = normal or ""

  if not (MultiBot.frames and MultiBot.frames["MultiBar"]
          and MultiBot.frames["MultiBar"].frames
          and MultiBot.frames["MultiBar"].frames["Units"]) then
    return false
  end

  local units = MultiBot.frames["MultiBar"].frames["Units"]
  local button = units.buttons and units.buttons[name] or nil
  if not button then
    return false
  end

  local existingFrame = units.frames and units.frames[name] or nil
  local shouldRebuildFrame = ShouldRebuildBridgeUnitFrame(existingFrame, button, combat, normal)

  button.combat = combat or ""
  button.normal = normal or ""
  button.waitFor = ""

  if not button.class or button.class == "" then
    RequestBridgeUnitsRelayout()
    return true
  end

  if not shouldRebuildFrame then
    RequestBridgeUnitsRelayout()
    return true
  end

  -- MB_BRIDGE_ONLINE_FALLBACK_V1_BEGIN
  local isOnline = (
      (MultiBot.IsUnitBotOnline and MultiBot.IsUnitBotOnline(button, name))
      or (not MultiBot.IsUnitBotOnline and button.state == true)
  )
  -- MB_BRIDGE_ONLINE_FALLBACK_V1_END

  if isOnline and (existingFrame or IsBridgeUnitDisplayedNow(name)) then
    BuildBridgeUnitFrame(units, button, name, button.combat, button.normal, true)
  end

  RequestBridgeUnitsRelayout()

  return true
end

local save, globalSave = ensureSavedVariables()
MultiBotSave = save
MultiBotGlobalSave = globalSave
MultiBot.data = {}
MultiBot.index = {}
MultiBot.index.classes = {}
MultiBot.index.classes.actives = {}
MultiBot.index.classes.players = {}
MultiBot.index.classes.members = {}
MultiBot.index.classes.friends = {}
-- Per-character favorites
MultiBot.index.classes.favorites = {}
MultiBot.index.actives = {}
MultiBot.index.players = {}
MultiBot.index.members = {}
MultiBot.index.friends = {}
MultiBot.index.raidus = {}
MultiBot.index.favorites = {}
MultiBot.spells = {}
MultiBot.frames = {}
MultiBot.units = {}

-- Legacy compatibility bootstrap: this container remains for non-localized runtime metadata
-- and is intentionally not used for user-facing tooltip text lookups anymore.
MultiBot.tips = {}
MultiBot.tips.spec = MultiBot.tips.spec or {}

MultiBot.auto = {}
MultiBot.auto.sort = false
MultiBot.auto.stats = false
MultiBot.auto.talent = false
MultiBot.auto.invite = false
MultiBot.auto.release = false

-- =========================
-- DEBUG helpers (trace chat)
-- =========================
MultiBot.debug = false
local function MB_tostring(v)
  if type(v) == "table" then
    local ok, s = pcall(function() return tostring(v) end)
    if ok then return s else return "<table>" end
  end
  return tostring(v)
end
function MultiBot.dprint(...)
  local debugApi = MultiBot.Debug
  if type(debugApi) == "table" and type(debugApi.IsEnabled) == "function" then
    if not debugApi.IsEnabled("core") then
      return
    end
    MultiBot.debug = true
  elseif not MultiBot.debug then
    return
  end

  local parts = {}
  for i=1,select("#", ...) do
    parts[#parts+1] = MB_tostring(select(i, ...))
  end

  local message = "|cffff7f00[MultiBot]|r " .. table.concat(parts, " ")
  if type(debugApi) == "table" and type(debugApi.PrintRateLimited) == "function" then
    local rateKey = "core.dprint." .. string.lower(tostring(select(1, ...) or "generic"))
    debugApi.PrintRateLimited(rateKey, 0.2, "core", message)
    return
  end

  if type(debugApi) == "table" and type(debugApi.Print) == "function" then
    debugApi.Print("core", message)
    return
  end

  if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
    DEFAULT_CHAT_FRAME:AddMessage(message)
  else
    print("[MultiBot] ".. table.concat(parts, " "))
  end
end


-- ============================================================================
-- FAVORITES (per-character)
-- ============================================================================
local function getLegacyFavoritesStore(createIfMissing)
  local savedVars = ensureSavedVariables()
  local favorites = savedVars.Favorites

  if type(favorites) ~= "table" then
    if not createIfMissing then
      return nil
    end

    favorites = {}
    savedVars.Favorites = favorites
  end

  return favorites
end

local function getFavoritesStore()
  local favorites = MultiBot.Store and MultiBot.Store.GetFavoritesStore and MultiBot.Store.GetFavoritesStore()
  local legacyFavorites = getLegacyFavoritesStore(false) or {}
  local hasLegacyFavorites = next(legacyFavorites) ~= nil
  if not favorites and hasLegacyFavorites and shouldSyncLegacyUiState(FAVORITES_MIGRATION_KEY, FAVORITES_MIGRATION_VERSION) then
    favorites = MultiBot.Store and MultiBot.Store.EnsureFavoritesStore and MultiBot.Store.EnsureFavoritesStore()
  end
  if favorites then
    if shouldSyncLegacyUiState(FAVORITES_MIGRATION_KEY, FAVORITES_MIGRATION_VERSION) then
      for name, isFavorite in pairs(legacyFavorites) do
        if favorites[name] == nil then
          favorites[name] = isFavorite
        end
      end

      markLegacyUiStateMigrated(FAVORITES_MIGRATION_KEY, FAVORITES_MIGRATION_VERSION)

      -- Purge migrated legacy favorites payload to avoid stale duplicate persistence.
      local savedVars = ensureSavedVariables()
      savedVars.Favorites = nil
    end

    return favorites
  end

  return getLegacyFavoritesStore(false) or {}
end

function MultiBot.EnsureFavorites()
  getFavoritesStore()
end

function MultiBot.IsFavorite(name)
  local favorites = getFavoritesStore()
  return favorites and favorites[name] == true
end

local FAVORITE_UNKNOWN_CLASS = "UNKNOWN"
local FAVORITE_UNKNOWN_TEXTURE = "Interface\\Icons\\INV_Misc_QuestionMark"

local function NormalizeFavoriteClass(value)
  if type(value) ~= "string" or value == "" then
    return FAVORITE_UNKNOWN_CLASS
  end

  local className = (MultiBot.toClass and MultiBot.toClass(value)) or value
  if type(className) ~= "string" or className == ""
      or string.lower(className) == "unknown" then
    return FAVORITE_UNKNOWN_CLASS
  end

  return className
end

local function FindFavoriteClassInPlayersIndex(name)
  local byClass = MultiBot.index
      and MultiBot.index.classes
      and MultiBot.index.classes.players

  if type(byClass) ~= "table" then
    return nil
  end

  for className, names in pairs(byClass) do
    for index = 1, (names and #names or 0) do
      if names[index] == name then
        return NormalizeFavoriteClass(className)
      end
    end
  end

  return nil
end

local function GetFavoriteCachedMetadata(name)
  local store = MultiBot.GetGlobalBotStore and MultiBot.GetGlobalBotStore()
  local value = store and store[name]

  if type(value) ~= "string" then
    return FAVORITE_UNKNOWN_CLASS, nil
  end

  local classValue, levelValue = string.match(
    value,
    "^[^,]*,[^,]*,[^,]*,[^,]*,([^,]*),([^,]*),"
  )

  return NormalizeFavoriteClass(classValue), tonumber(levelValue)
end

function MultiBot.ResolveFavoriteButtonMetadata(name, units)
  local button = units and units.buttons and units.buttons[name]
  if button and button.class then
    local buttonClass = NormalizeFavoriteClass(button.class)
    if buttonClass ~= FAVORITE_UNKNOWN_CLASS then
      return buttonClass, tonumber(button.level)
    end
  end

  local indexedClass = FindFavoriteClassInPlayersIndex(name)
  if indexedClass and indexedClass ~= FAVORITE_UNKNOWN_CLASS then
    return indexedClass, button and tonumber(button.level) or nil
  end

  return GetFavoriteCachedMetadata(name)
end

function MultiBot.EnsureFavoriteButtons(favorites)
  local units = MultiBot.frames
      and MultiBot.frames["MultiBar"]
      and MultiBot.frames["MultiBar"].frames
      and MultiBot.frames["MultiBar"].frames["Units"]

  if not units or type(units.addButton) ~= "function" then
    return 0
  end

  favorites = favorites or getFavoritesStore()
  local created = 0

  for name, isFavorite in pairs(favorites or {}) do
    if isFavorite == true and type(name) == "string" and name ~= "" then
      local button = units.buttons and units.buttons[name]
      if button and button._mbFavoritePlaceholder and button.roster ~= "favorites" then
        button._mbFavoritePlaceholder = nil
      end

      local className, level = MultiBot.ResolveFavoriteButtonMetadata(name, units)
      local texture = FAVORITE_UNKNOWN_TEXTURE
      if className ~= FAVORITE_UNKNOWN_CLASS then
        texture = "Interface\\AddOns\\MultiBot\\Icons\\class_"
            .. string.lower(className) .. ".blp"
      end

      local displayClass = className
      if className == FAVORITE_UNKNOWN_CLASS then
        displayClass = "Unknown"
      elseif MultiBot.GetClassDisplay then
        displayClass = MultiBot.GetClassDisplay(className) or className
      end

      local tooltip = MultiBot.toTip
          and MultiBot.toTip(displayClass, level, name)
          or name

      if not button then
        button = units.addButton(name, 0, 0, texture, tooltip)
        button:Hide()
        button._mbFavoritePlaceholder = true
        button.roster = "favorites"
        created = created + 1
      elseif button._mbFavoritePlaceholder and button.setButton then
        button.setButton(texture, tooltip)
      end

      if button then
        button.name = name
        if not button.class
            or NormalizeFavoriteClass(button.class) == FAVORITE_UNKNOWN_CLASS then
          button.class = className
        end
        if level and not button.level then
          button.level = level
        end

        if MultiBot.BindUnitToggleHandlers then
          MultiBot.BindUnitToggleHandlers(
            button,
            { requireEnabledStateOnRight = true }
          )
        end

        if button._mbFavoritePlaceholder and button.setDisable then
          button.setDisable()
        end
      end
    end
  end

  return created
end

function MultiBot.UpdateFavoritesIndex()
  local favorites = getFavoritesStore()
  local units = MultiBot.frames
      and MultiBot.frames["MultiBar"]
      and MultiBot.frames["MultiBar"].frames
      and MultiBot.frames["MultiBar"].frames["Units"]

  MultiBot.index.favorites = {}
  MultiBot.index.classes.favorites = {}

  for name, isFavorite in pairs(favorites or {}) do
    if isFavorite == true and type(name) == "string" and name ~= "" then
      table.insert(MultiBot.index.favorites, name)

      local className = MultiBot.ResolveFavoriteButtonMetadata(name, units)
      MultiBot.index.classes.favorites[className] =
          MultiBot.index.classes.favorites[className] or {}
      table.insert(MultiBot.index.classes.favorites[className], name)
    end
  end

  if MultiBot.EnsureFavoriteButtons then
    MultiBot.EnsureFavoriteButtons(favorites)
  end
end

function MultiBot.SetFavorite(name, isFav)
  local favorites = MultiBot.Store and MultiBot.Store.EnsureFavoritesStore and MultiBot.Store.EnsureFavoritesStore()
  if not favorites then
    favorites = getLegacyFavoritesStore(true)
  end
  if isFav then favorites[name] = true
           else favorites[name] = nil
  end

  if isFav then
    local detail = MultiBot.GetCachedBridgeDetail
        and MultiBot.GetCachedBridgeDetail(name)

    if detail and MultiBot.ApplyBridgeBotDetail then
      MultiBot.ApplyBridgeBotDetail(detail)
    elseif MultiBot.bridge and MultiBot.bridge.connected
        and MultiBot.Comm and type(MultiBot.Comm.RequestBotDetail) == "function" then
      MultiBot.Comm.RequestBotDetail(name)
    end
  end

  MultiBot.UpdateFavoritesIndex()
end

function MultiBot.ToggleFavorite(name)
  MultiBot.SetFavorite(name, not MultiBot.IsFavorite(name))
end

MultiBot.timer = {}
MultiBot.timer.sort = {}
MultiBot.timer.sort.elapsed = 0
MultiBot.timer.sort.interval = 1
MultiBot.timer.stats = {}
MultiBot.timer.stats.elapsed = 0
MultiBot.timer.stats.interval = 45
MultiBot.timer.talent = {}
MultiBot.timer.talent.elapsed = 0
MultiBot.timer.talent.interval = 3
MultiBot.timer.invite = {}
MultiBot.timer.invite.elapsed = 0
MultiBot.timer.invite.interval = 5

-- CLASSES (canonical + backward-compat)
MultiBot.CLASSES_CANON = {
  "DeathKnight","Druid","Hunter","Mage","Paladin",
  "Priest","Rogue","Shaman","Warlock","Warrior"
}

MultiBot.data = MultiBot.data or {}
MultiBot.data.classes = MultiBot.data.classes or {}

local function _mb_copy(a)
  local r = {}
  for i,v in ipairs(a) do r[i] = v end
  return r
end

MultiBot.data.classes.input  = MultiBot.data.classes.input  or _mb_copy(MultiBot.CLASSES_CANON)
MultiBot.data.classes.output = MultiBot.data.classes.output or _mb_copy(MultiBot.CLASSES_CANON)

function MultiBot.BuildClassMaps()
  if MultiBot._classMapsBuilt then return end
  MultiBot._classMapsBuilt = true

  local male   = _G.LOCALIZED_CLASS_NAMES_MALE   or {}
  local female = _G.LOCALIZED_CLASS_NAMES_FEMALE or {}
  local upper = {
    DeathKnight="DEATHKNIGHT", Druid="DRUID", Hunter="HUNTER", Mage="MAGE",
    Paladin="PALADIN", Priest="PRIEST", Rogue="ROGUE", Shaman="SHAMAN",
    Warlock="WARLOCK", Warrior="WARRIOR",
  }

  MultiBot.CLASS_ALIAS = {}

  local function add(alias, canon)
    if alias and alias ~= "" then
      MultiBot.CLASS_ALIAS[string.lower(alias)] = canon
    end
  end

  for _, canon in ipairs(MultiBot.CLASSES_CANON) do
    local token = upper[canon]
    -- variantes évidentes
    add(canon, canon)             -- "DeathKnight"
    add(token, canon)             -- "DEATHKNIGHT"
    add(string.lower(canon), canon)
    add(string.lower(token), canon)

    -- noms localisés (homme/femme) si dispo
    add(male[token],   canon)
    add(female[token], canon)

    -- alias fréquents libres
    if canon == "DeathKnight" then
      add("death knight", canon); add("dk", canon)
    elseif canon == "Warlock" then
      add("lock", canon)
    elseif canon == "Paladin" then
      add("pala", canon)
    elseif canon == "Shaman" then
      add("sham", canon)
    end
  end

  -- alias par locale
  local loc = GetLocale and GetLocale() or "enUS"
  MultiBot.CLASS_EXTRA_ALIASES = MultiBot.CLASS_EXTRA_ALIASES or {
    frFR = { ["chevalier de la mort"]="DeathKnight", ["cdm"]="DeathKnight", ["prêtre"]="Priest" },
    deDE = { ["todesritter"]="DeathKnight" },
    esES = { ["caballero de la muerte"]="DeathKnight" },
    ruRU = { ["рыцарь смерти"]="DeathKnight" },
    zhCN = { ["死亡骑士"]="DeathKnight" },
    zhTW = { ["死亡騎士"]="DeathKnight" },
    koKR = { ["죽음의 기사"]="DeathKnight" },
  }
  local extra = MultiBot.CLASS_EXTRA_ALIASES[loc]
  if extra then
    for alias, canon in pairs(extra) do add(alias, canon) end
  end
end

-- Retourne le canon "DeathKnight"/"Mage"/... à partir d’un texte libre (toutes langues)
function MultiBot.NormalizeClass(text)
  if not text then return nil end
  MultiBot.BuildClassMaps()
  local key = string.lower((tostring(text):gsub("%s+", " ")))
  return MultiBot.CLASS_ALIAS[key]
end

-- Texte à afficher pour une classe canon (localisé si possible)
function MultiBot.GetClassDisplay(canon)
  if not canon then return nil end
  local upper = {
    DeathKnight="DEATHKNIGHT", Druid="DRUID", Hunter="HUNTER", Mage="MAGE",
    Paladin="PALADIN", Priest="PRIEST", Rogue="ROGUE", Shaman="SHAMAN",
    Warlock="WARLOCK", Warrior="WARRIOR",
  }
  local token = upper[canon]
  local male = _G.LOCALIZED_CLASS_NAMES_MALE or {}
  return male[token] or canon
end
-- end CLASS DETECTION --

--  Compatibility API for refactored
if not IsInRaid then
  -- Client 3.3.5 compatibility
  function IsInRaid()
    return GetNumRaidMembers() > 0
  end
end

if not IsInGroup then
  function IsInGroup()              -- Define if it's a raid or party
    return IsInRaid() or GetNumPartyMembers() > 0
  end
end

if not GetNumGroupMembers then
  -- Wrath : raid members in a raid, party members (without player) in a party
  -- (this is a global, so other addons such as Skada rely on it too)
  function GetNumGroupMembers()
    return IsInRaid() and GetNumRaidMembers() or GetNumPartyMembers()
  end
end

if not GetNumSubgroupMembers then
  -- Number of members in party (without player) in Wrath
  function GetNumSubgroupMembers()
    return GetNumPartyMembers()
  end
end

function MultiBot.RequestBridgeRosterRefresh()
  local function requestSnapshot()
    if not (MultiBot and MultiBot.Comm and MultiBot.bridge and MultiBot.bridge.connected) then
      return
    end

    if MultiBot.Comm.RequestRoster then
      MultiBot.Comm.RequestRoster()
    end
    if MultiBot.Comm.RequestStates then
      MultiBot.Comm.RequestStates()
    end
    if MultiBot.Comm.RequestBotDetails then
      MultiBot.Comm.RequestBotDetails()
    end
  end

  requestSnapshot()

  if type(MultiBot.TimerAfter) == "function" then
    MultiBot.TimerAfter(0.8, requestSnapshot)
    MultiBot.TimerAfter(2.0, requestSnapshot)
  end
end

--  AddClassToTarget Wrapper
-- Usage : MultiBot.AddClassToTarget("warlock"        ) -- Random
--         MultiBot.AddClassToTarget("warlock","male" ) -- Male
--         MultiBot.AddClassToTarget("warlock","female") -- Female
-- MB_CREATOR_ADDCLASS_V1_BEGIN
-- Surface immediate Creator dispatch failures without emitting chat traffic.
local function showCreatorDispatchFailure(action, bridge)
  local function label(key, fallback)
    if type(MultiBot.L) == "function" then
      return MultiBot.L("creator.dispatch." .. key, fallback) or fallback
    end
    return fallback
  end

  local reason = bridge and bridge.lastError
  local detail, color
  if not bridge or reason == "CREATOR_ADDCLASS_CAPABILITY_UNAVAILABLE"
      or reason == "CREATOR_INIT_AUTO_CAPABILITY_UNAVAILABLE" then
    detail = label("unavailable", "Bridge or feature unavailable.")
    color = "yellow"
  elseif reason == "CREATOR_ADDCLASS_TOO_MANY_ACTIVE" or reason == "CREATOR_INIT_AUTO_TOO_MANY_ACTIVE" then
    detail = label("busy", "Too many requests in progress. Try again shortly.")
  elseif reason == "CREATOR_ADDCLASS_BAD_CLASS" or reason == "CREATOR_ADDCLASS_BAD_GENDER"
      or reason == "CREATOR_INIT_AUTO_BAD_TARGET" or reason == "CREATOR_INIT_AUTO_BAD_MODE" then
    detail = label("invalid", "Invalid class, gender or target.")
  else
    detail = label("failed", "Unable to send the request.")
  end

  local message = "|cffffff00[MultiBot]|r " .. label(action, action) .. ": " .. detail
  if MultiBot.Comm and type(MultiBot.Comm.ShowSystemMessage) == "function" then
    MultiBot.Comm.ShowSystemMessage(message, color or "red")
  elseif UIErrorsFrame and type(UIErrorsFrame.AddMessage) == "function" then
    UIErrorsFrame:AddMessage(message, 1, color == "yellow" and 1 or 0.25, 0, 1)
  end
end

MultiBot.AddClassToTarget = function(classCmd, gender)
  if not classCmd then return nil end

  classCmd = string.lower(tostring(classCmd))
  gender = gender and string.lower(tostring(gender)) or nil
  if gender == "0" then
    gender = "male"
  elseif gender == "1" then
    gender = "female"
  end

  local bridge = MultiBot.bridge
  local comm = MultiBot.Comm
  local dispatchAvailable = bridge and bridge.connected == true
      and bridge.creatorAddClassCapable == true
      and comm and type(comm.RunCreatorAddClass) == "function"
  if dispatchAvailable then
    local token = comm.RunCreatorAddClass(classCmd, gender)
    if token then
      if MultiBot.BeginAddClassAutoGroup then
        MultiBot.BeginAddClassAutoGroup(classCmd)
      end
      if MultiBot.RequestBridgeRosterRefresh then
        MultiBot.RequestBridgeRosterRefresh()
      end
      return token
    end
  end

  if bridge and not dispatchAvailable then
    bridge.lastError = "CREATOR_ADDCLASS_CAPABILITY_UNAVAILABLE"
  end
  showCreatorDispatchFailure("AddClass", bridge)
  return nil
end
-- MB_CREATOR_ADDCLASS_V1_END
-- Init Wrapper
-- MB_CREATOR_INIT_AUTO_V1_BEGIN
function MultiBot.InitAuto(name)
  if type(name) ~= "string" or name == "" then return nil end

  local bridge = MultiBot.bridge
  local comm = MultiBot.Comm
  if bridge and bridge.connected == true
      and bridge.creatorInitAutoCapable == true
      and comm and type(comm.RunCreatorInitAuto) == "function" then
    local token = comm.RunCreatorInitAuto("TARGET", name)
    if not token then
      showCreatorDispatchFailure("InitAuto", bridge)
    end
    return token
  end

  if bridge then
    bridge.lastError = "CREATOR_INIT_AUTO_CAPABILITY_UNAVAILABLE"
  end
  showCreatorDispatchFailure("InitAuto", bridge)
  return nil
end

function MultiBot.InitAutoGroup()
  local bridge = MultiBot.bridge
  local comm = MultiBot.Comm
  if bridge and bridge.connected == true
      and bridge.creatorInitAutoCapable == true
      and comm and type(comm.RunCreatorInitAuto) == "function" then
    local token = comm.RunCreatorInitAuto("GROUP")
    if not token then
      showCreatorDispatchFailure("InitAutoGroup", bridge)
    end
    return token
  end

  if bridge then
    bridge.lastError = "CREATOR_INIT_AUTO_CAPABILITY_UNAVAILABLE"
  end
  showCreatorDispatchFailure("InitAutoGroup", bridge)
  return nil
end
-- MB_CREATOR_INIT_AUTO_V1_END

-- Localization payload moved to AceLocale files.
-- Keep runtime containers initialized elsewhere; locale files hydrate values.

MultiBot.GM = false
