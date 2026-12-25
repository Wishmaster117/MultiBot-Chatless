local Gathering = {}
MultiBot.Gathering = Gathering

local options = {
    { "enabled", "inv_misc_bell_01" },
    { "mining", "trade_mining" },
    { "herbs", "trade_herbalism" },
    { "coords", "inv_misc_map_01" },
    { "waypoints", "ability_hunter_pathfinding" },
    { "sound", "inv_misc_horn_01" },
}

local function settings()
    local prefs = MultiBot.Store.EnsureUIChildStore("gathering")
    for _, option in ipairs(options) do
        local key = option[1]
        if prefs[key] == nil then prefs[key] = key ~= "enabled" end
    end
    return prefs
end

local function hasTomTom()
    return TomTom and type(TomTom.AddZWaypoint) == "function"
end

local function capable()
    local state = MultiBot.bridge
    return state and state.connected and state.capabilitiesResolved and state.gatheringCapable
end

local function show(key)
    MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. MultiBot.L("gathering." .. key))
end

-- V1 acknowledges the latest mask, not individual clicks. A new request
-- supersedes all earlier timers, including a retry for the same mask.
local pending
local function current(request)
    return request and request == pending and capable()
        and request.generation == MultiBot.bridge.connectionGeneration
end

local function sendPreferences(request)
    if not MultiBot.Comm.Send("GATHERING_PREFS_SET", request.mask) then
        pending = nil
        return show("unavailable")
    end
    MultiBot.TimerAfter(2, function()
        if not current(request) then return end
        if not request.retried then
            request.retried = true
            return sendPreferences(request)
        end
        pending = nil
        MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. MultiBot.L("gathering.menu")
            .. " - " .. MultiBot.L("invSnapshot.timeout"))
    end)
end

function Gathering.Sync()
    pending = nil
    if not capable() then return end
    local prefs = settings()
    local mask = prefs.enabled and ((prefs.mining and 1 or 0) + (prefs.herbs and 2 or 0)) or 0
    pending = { mask = tostring(mask), generation = MultiBot.bridge.connectionGeneration }
    sendPreferences(pending)
end

function Gathering.Acknowledge(payload)
    if not current(pending) then return end
    if payload ~= "OFF" and payload ~= pending.mask then return end
    pending = nil
    if payload == "OFF" and settings().enabled then show("off") end
end

local function playAlertSound()
    PlaySoundFile("Sound\\Interface\\MapPing.wav", "Master")
end

function Gathering.Build(parent)
    local root = parent.addButton("Gathering", 0, 180, "trade_mining", MultiBot.L("gathering.menu"))
    local menu = parent.addFrame("GatheringOptions", 30, 180, 28, 180, 30)
    menu:Hide()
    local buttons = {}
    local function refresh()
        local prefs = settings()
        for key, button in pairs(buttons) do
            if prefs[key] and (key ~= "waypoints" or hasTomTom()) then
                button.setEnable()
            else
                button.setDisable()
            end
        end
    end
    for index, option in ipairs(options) do
        local key = option[1]
        local button = menu.addButton(key, (index - 1) * 30, 0, option[2], MultiBot.L("gathering." .. key))
        buttons[key] = button
        button.doLeft = function()
            if not capable() then return show("unavailable") end
            if key == "waypoints" and not hasTomTom() then return show("missing") end
            local prefs = settings()
            prefs[key] = not prefs[key]
            refresh()
            if key == "sound" and prefs.sound then playAlertSound() end
            if index <= 3 then Gathering.Sync() end
        end
    end
    root.doLeft = function()
        if not capable() then return show("unavailable") end
        refresh()
        MultiBot.ShowHideSwitch(menu)
    end
end

-- Field 6 is an AreaTable ID, not a TomTom zone index. The bridge
-- may fall back to enUS to stay within the addon packet budget.
local zoneColumn = { enUS = 1, enGB = 1, frFR = 2, deDE = 3, esES = 4, ruRU = 5, koKR = 6, zhCN = 7 }
local zoneNames = {
    [1] = { "Dun Morogh", "Dun Morogh", "Dun Morogh", "Dun Morogh", "Дун Морог", "던 모로", "丹莫罗" },
    [3] = { "Badlands", "Terres ingrates", "Ödland", "Tierras Inhóspitas", "Бесплодные земли", "황야의 땅", "荒芜之地" },
    [4] = { "Blasted Lands", "Terres foudroyées", "Verwüstete Lande", "Las Tierras Devastadas", "Выжженные земли", "저주받은 땅", "诅咒之地" },
    [8] = { "Swamp of Sorrows", "Marais des Chagrins", "Sümpfe des Elends", "Pantano de las Penas", "Болото Печали", "슬픔의 늪", "悲伤沼泽" },
    [10] = { "Duskwood", "Bois de la Pénombre", "Dämmerwald", "Bosque del Ocaso", "Сумеречный лес", "그늘숲", "暮色森林" },
    [11] = { "Wetlands", "Les Paluns", "Sumpfland", "Los Humedales", "Болотина", "저습지", "湿地" },
    [12] = { "Elwynn Forest", "Forêt d'Elwynn", "Wald von Elwynn", "Bosque de Elwynn", "Элвиннский лес", "엘윈 숲", "艾尔文森林" },
    [14] = { "Durotar", "Durotar", "Durotar", "Durotar", "Дуротар", "듀로타", "杜隆塔尔" },
    [15] = { "Dustwallow Marsh", "Marécage d'Âprefange", "Düstermarschen", "Marjal Revolcafango", "Пылевые топи", "먼지진흙 슾지대", "尘泥沼泽" },
    [16] = { "Azshara", "Azshara", "Azshara", "Azshara", "Азшара", "아즈샤라", "艾萨拉" },
    [17] = { "The Barrens", "Les Tarides", "Das Brachland", "Los Baldíos", "Степи", "불모의 땅", "贫瘠之地" },
    [28] = { "Western Plaguelands", "Maleterres de l'ouest", "Westliche Pestländer", "Tierras de la Peste del Oeste", "Западные Чумные земли", "서부 역병지대", "西瘟疫之地" },
    [33] = { "Stranglethorn Vale", "Vallée de Strangleronce", "Schlingendorntal", "Vega de Tuercespina", "Тернистая долина", "가시덤불 골짜기", "荆棘谷" },
    [36] = { "Alterac Mountains", "Montagnes d'Alterac", "Alteracgebirge", "Montañas de Alterac", "Альтеракские горы", "알터랙 산맥", "奥特兰克山脉" },
    [38] = { "Loch Modan", "Loch Modan", "Loch Modan", "Loch Modan", "Лок Модан", "모단 호수", "洛克莫丹" },
    [40] = { "Westfall", "Marche de l'Ouest", "Westfall", "Páramos de Poniente", "Западный Край", "서부 몰락지대", "西部荒野" },
    [41] = { "Deadwind Pass", "Défilé de Deuillevent", "Gebirgspass der Totenwinde", "Paso de la Muerte", "Перевал Мертвого Ветра", "죽음의 고개", "逆风小径" },
    [44] = { "Redridge Mountains", "Les Carmines", "Rotkammgebirge", "Montañas Crestagrana", "Красногорье", "붉은마루 산맥", "赤脊山" },
    [45] = { "Arathi Highlands", "Hautes-terres d'Arathi", "Arathihochland", "Tierras Altas de Arathi", "Нагорье Арати", "아라시 고원", "阿拉希高地" },
    [46] = { "Burning Steppes", "Steppes ardentes", "Brennende Steppe", "Las Estepas Ardientes", "Пылающие степи", "불타는 평원", "燃烧平原" },
    [47] = { "The Hinterlands", "Les Hinterlands", "Hinterland", "Tierras del Interior", "Внутренние земли", "동부 내륙지", "辛特兰" },
    [51] = { "Searing Gorge", "Gorge des Vents brûlants", "Sengende Schlucht", "La Garganta de Fuego", "Тлеющее ущелье", "이글거리는 협곡", "灼热峡谷" },
    [65] = { "Dragonblight", "Désolation des dragons", "Die Drachenöde", "Cementerio de Dragones", "Драконий Погост", "용의 안식처", "龙骨荒野" },
    [66] = { "Zul'Drak", "Zul'Drak", "Zul'Drak", "Zul'Drak", "Зул'Драк", "줄드락", "祖达克" },
    [67] = { "The Storm Peaks", "Pics Foudroyés", "Die Sturmgipfel", "Cumbres Tormentosas", "Грозовая Гряда", "폭풍우 봉우리", "风暴峭壁" },
    [85] = { "Tirisfal Glades", "Clairières de Tirisfal", "Tirisfal", "Claros de Tirisfal", "Тирисфальские леса", "티리스팔 숲", "提瑞斯法林地" },
    [130] = { "Silverpine Forest", "Forêt des Pins argentés", "Silberwald", "Bosque de Argénteos", "Серебряный бор", "은빛소나무 숲", "银松森林" },
    [139] = { "Eastern Plaguelands", "Maleterres de l'est", "Östliche Pestländer", "Tierras de la Peste del Este", "Восточные Чумные земли", "동부 역병지대", "东瘟疫之地" },
    [141] = { "Teldrassil", "Teldrassil", "Teldrassil", "Teldrassil", "Тельдрассил", "텔드랏실", "泰达希尔" },
    [148] = { "Darkshore", "Sombrivage", "Dunkelküste", "Costa Oscura", "Темные берега", "어둠의 해안", "黑海岸" },
    [210] = { "Icecrown", "Couronne de glace", "Eiskrone", "Corona de Hielo", "Ледяная Корона", "얼음왕관", "冰冠冰川" },
    [215] = { "Mulgore", "Mulgore", "Mulgore", "Mulgore", "Мулгор", "멀고어", "莫高雷" },
    [267] = { "Hillsbrad Foothills", "Contreforts d'Hillsbrad", "Vorgebirge von Hillsbrad", "Laderas de Trabalomas", "Предгорья Хилсбрада", "힐스브래드 구릉지", "希尔斯布莱德丘陵" },
    [331] = { "Ashenvale", "Orneval", "Eschental", "Vallefresno", "Ясеневый лес", "잿빛 골짜기", "灰谷" },
    [357] = { "Feralas", "Féralas", "Feralas", "Feralas", "Фералас", "페랄라스", "菲拉斯" },
    [361] = { "Felwood", "Gangrebois", "Teufelswald", "Frondavil", "Оскверненный лес", "악령의 숲", "费伍德森林" },
    [394] = { "Grizzly Hills", "Les Grisonnes", "Grizzlyhügel", "Colinas Pardas", "Седые холмы", "회색 구릉지", "灰熊丘陵" },
    [400] = { "Thousand Needles", "Mille pointes", "Tausend Nadeln", "Las Mil Agujas", "Тысяча Игл", "버섯구름 봉우리", "千针石林" },
    [405] = { "Desolace", "Désolace", "Desolace", "Desolace", "Пустоши", "잊혀진 땅", "凄凉之地" },
    [406] = { "Stonetalon Mountains", "Les Serres-Rocheuses", "Steinkrallengebirge", "Sierra Espolón", "Когтистые горы", "돌발톱 산맥", "石爪山脉" },
    [440] = { "Tanaris", "Tanaris", "Tanaris", "Tanaris", "Танарис", "타나리스", "塔纳利斯" },
    [490] = { "Un'Goro Crater", "Cratère d'Un'Goro", "Krater von Un'Goro", "Cráter de Un'Goro", "Кратер Ун'Горо", "운고로 분화구", "安戈洛环形山" },
    [493] = { "Moonglade", "Reflet-de-Lune", "Mondlichtung", "Claro de la Luna", "Лунная поляна", "달의 숲", "月光林地" },
    [495] = { "Howling Fjord", "Fjord Hurlant", "Der heulende Fjord", "Fiordo Aquilonal", "Ревущий фьорд", "울부짖는 협만", "嚎风峡湾" },
    [616] = { "Hyjal", "Hyjal", "Hyjal", "Hyjal", "Хиджал", "하이잘", "海加尔山" },
    [618] = { "Winterspring", "Berceau-de-l'Hiver", "Winterquell", "Cuna del Invierno", "Зимние Ключи", "여명의 설원", "冬泉谷" },
    [1377] = { "Silithus", "Silithus", "Silithus", "Silithus", "Силитус", "실리더스", "希利苏斯" },
    [1497] = { "Undercity", "Undercity", "Unterstadt", "Entrañas", "Подгород", "언더시티", "幽暗城" },
    [1519] = { "Stormwind City", "Cité de Stormwind", "Sturmwind", "Ciudad de Ventormenta", "Штормград", "스톰윈드", "暴风城" },
    [1537] = { "Ironforge", "Ironforge", "Eisenschmiede", "Forjaz", "Стальгорн", "아이언포지", "铁炉堡" },
    [1637] = { "Orgrimmar", "Orgrimmar", "Orgrimmar", "Orgrimmar", "Оргриммар", "오그리마", "奥格瑞玛" },
    [1638] = { "Thunder Bluff", "Thunder Bluff", "Donnerfels", "Cima del Trueno", "Громовой Утес", "썬더 블러프", "雷霆崖" },
    [1657] = { "Darnassus", "Darnassus", "Darnassus", "Darnassus", "Дарнасс", "다르나서스", "达纳苏斯" },
    [2817] = { "Crystalsong Forest", "Forêt du Chant de cristal", "Kristallsangwald", "Bosque Canto de Cristal", "Лес Хрустальной Песни", "수정노래 숲", "晶歌森林" },
    [3430] = { "Eversong Woods", "Bois des Chants éternels", "Immersangwald", "Bosque Canción Eterna", "Леса Вечной Песни", "영원노래 숲", "永歌森林" },
    [3433] = { "Ghostlands", "Les Terres fantômes", "Geisterlande", "Tierras Fantasma", "Призрачные земли", "유령의 땅", "幽魂之地" },
    [3483] = { "Hellfire Peninsula", "Péninsule des Flammes infernales", "Höllenfeuerhalbinsel", "Península del Fuego Infernal", "Полуостров Адского Пламени", "지옥불 반도", "地狱火半岛" },
    [3487] = { "Silvermoon City", "Lune-d'argent", "Silbermond", "Ciudad de Lunargenta", "Луносвет", "실버문", "银月城" },
    [3518] = { "Nagrand", "Nagrand", "Nagrand", "Nagrand", "Награнд", "나그란드", "纳格兰" },
    [3519] = { "Terokkar Forest", "Forêt de Terokkar", "Wälder von Terokkar", "Bosque de Terokkar", "Лес Тероккар", "테로카르 숲", "泰罗卡森林" },
    [3520] = { "Shadowmoon Valley", "Vallée d'Ombrelune", "Schattenmondtal", "Valle Sombraluna", "Долина Призрачной Луны", "어둠달 골짜기", "影月谷" },
    [3521] = { "Zangarmarsh", "Marécage de Zangar", "Zangarmarschen", "Marisma de Zangar", "Зангартопь", "장가르 습지대", "赞加沼泽" },
    [3522] = { "Blade's Edge Mountains", "Les Tranchantes", "Schergrat", "Montañas Filospada", "Острогорье", "칼날 산맥", "刀锋山" },
    [3523] = { "Netherstorm", "Raz-de-Néant", "Nethersturm", "Tormenta Abisal", "Пустоверть", "황천의 폭풍", "虚空风暴" },
    [3524] = { "Azuremyst Isle", "Ile de Brume-azur", "Azurmythosinsel", "Isla Bruma Azur", "Остров Лазурной Дымки", "하늘안개 섬", "秘蓝岛" },
    [3525] = { "Bloodmyst Isle", "Ile de Brume-sang", "Blutmythosinsel", "Isla Bruma de Sangre", "Остров Кровавой Дымки", "핏빛안개 섬", "秘血岛" },
    [3537] = { "Borean Tundra", "Toundra Boréenne", "Die Boreanische Tundra", "Tundra Boreal", "Борейская тундра", "북풍의 땅", "北风苔原" },
    [3557] = { "The Exodar", "L'Exodar", "Die Exodar", "El Exodar", "Экзодар", "엑소다르", "埃索达" },
    [3703] = { "Shattrath City", "Shattrath", "Shattrath", "Ciudad de Shattrath", "Шаттрат", "샤트라스", "沙塔斯城" },
    [3711] = { "Sholazar Basin", "Bassin de Sholazar", "Das Sholazarbecken", "Cuenca de Sholazar", "Низина Шолазар", "숄라자르 분지", "索拉查盆地" },
    [3979] = { "The Frozen Sea", "La mer Gelée", "Die gefrorene See", "El Mar Gélido", "Ледяное море", "얼어붙은 바다", "冰冻之海" },
    [4080] = { "Isle of Quel'Danas", "Île de Quel'Danas", "Insel von Quel'Danas", "Isla de Quel'Danas", "Остров Кель'Данас", "쿠엘다나스 섬", "奎尔丹纳斯岛" },
    [4197] = { "Wintergrasp", "Joug-d'hiver", "Tausendwintersee", "Conquista del Invierno", "Озеро Ледяных Оков", "겨울손아귀 호수", "冬拥湖" },
    [4298] = { "Plaguelands: The Scarlet Enclave", "Maleterres : l'enclave Écarlate", "Pestländer: Die Scharlachrote Enklave", "Tierras de la Peste: El Enclave Escarlata", "Чумные земли: Анклав Алого ордена", "동부 역병지대: 붉은십자군 초소", "东瘟疫之地：血色领地" },
    [4395] = { "Dalaran", "Dalaran", "Dalaran", "Dalaran", "Даларан", "달라란", "达拉然" },
    [4742] = { "Hrothgar's Landing", "Accostage de Hrothgar", "Hrothgars Landestelle", "Desembarco de Hrothgar", "Лагерь Хротгара", "흐로스가르 상륙지", "洛斯加尔登陆点" },
}

-- Prefer the AreaTable ID. TomTom needs a unique index from this client,
-- not the map ID or the position in another locale's zone list.
local function localizedZone(area, zone)
    local names = zoneNames[area]
    if names then return names[zoneColumn[GetLocale()]] end
    -- Optional translations for additional zones on customized clients.
    local stub = _G.LibStub
    if stub and type(stub.GetLibrary) == "function" then
        local lib = stub:GetLibrary("LibBabble-Zone-3.0", true)
        if lib and type(lib.GetUnstrictLookupTable) == "function" then
            return lib:GetUnstrictLookupTable()[zone]
        end
    end
end

local function waypoint(area, zone, x, y, label)
    local translated = localizedZone(area, zone)
    local continent, zoneIndex
    for c in ipairs({GetMapContinents()}) do
        for z, name in ipairs({GetMapZones(c)}) do
            if name == translated or name == zone then
                if continent then return end
                continent, zoneIndex = c, z
            end
        end
    end
    if continent then
        pcall(TomTom.AddZWaypoint, TomTom, continent, zoneIndex, x, y, label, false, true, true, nil, true)
    end
end

function Gathering.Alert(fields, decode)
    if not capable() or #fields ~= 10 then return end
    local prefs = settings()
    local skill = fields[3]
    if not prefs.enabled or not ((skill == "186" and prefs.mining) or (skill == "182" and prefs.herbs)) then
        return
    end
    for i = 2, 8 do
        if not fields[i]:match("^%d+$") or #fields[i] > 10 then return end
    end
    local bot, node, zone = decode(fields[1], 64, false), decode(fields[9], 160, false), decode(fields[10], 128, false)
    local distance, direction = tonumber(fields[4]), tonumber(fields[5])
    local x, y = tonumber(fields[7]) / 10, tonumber(fields[8]) / 10
    if not bot or not node or not zone or tonumber(fields[6]) == 0 or direction > 7 or x > 100 or y > 100 or distance > 100 then return end
    local message = string.format(MultiBot.L("gathering.alert"), bot, node, distance,
        MultiBot.L("gathering.dir" .. direction), zone)
    if prefs.coords then message = message .. string.format(" (%.1f, %.1f)", x, y) end
    MultiBot.Comm.ShowSystemMessage("[MultiBot] " .. message)
    if prefs.sound then playAlertSound() end
    if prefs.waypoints and hasTomTom() then waypoint(tonumber(fields[6]), zone, x, y, node .. " - " .. bot) end
end
