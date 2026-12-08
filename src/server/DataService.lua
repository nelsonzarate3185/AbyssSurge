-- Abyss Surge :: DataService
-- Carga/guarda el perfil del jugador en DataStore y calcula stats.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("AbyssShared"):WaitForChild("Config"))

local DataService = {}
DataService.Profiles = {}
DataService.Net = nil -- RemoteEvent, lo asigna Main

local STORE_NAME = "AbyssSurge_v1"
local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[AbyssSurge] DataStore no disponible (activá 'Enable Studio Access to API Services'). Se juega sin guardar.")
	end
end

local function defaultProfile()
	local abilityLevels = {}
	for _, classId in ipairs(Config.ClassOrder) do
		abilityLevels[classId] = { Q = 1, E = 1, R = 1, F = 1 }
	end
	return {
		Class = nil,
		Exp = 0,
		Gold = 0,
		Essence = 0,
		Crystals = Config.StartingCrystals,
		Energy = Config.EnergyMax,
		EnergyTs = os.time(),
		AbilityLevels = abilityLevels,
		Cleared = {},
		Ending = nil,
		SeenIntro = false,
		-- Monetización: entregas de Developer Products y su historial (dedupe de recibos)
		ReviveTokens = 0,
		DungeonKeys = 0,
		PowerRerolls = 0,
		XpBoostUntil = 0, -- os.time() hasta el que dura el boost de XP
		Purchases = {},
		Badges = {}, -- claves de BadgesConfig ya otorgadas (evita reintentos)
	}
end

-- Completa campos faltantes (para perfiles viejos)
local function reconcile(data)
	local base = defaultProfile()
	for k, v in pairs(base) do
		if data[k] == nil then
			data[k] = v
		end
	end
	for _, classId in ipairs(Config.ClassOrder) do
		if not data.AbilityLevels[classId] then
			data.AbilityLevels[classId] = { Q = 1, E = 1, R = 1, F = 1 }
		end
	end
	return data
end

function DataService.Load(player)
	local data = nil
	local isNew = true
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("p_" .. player.UserId)
		end)
		if ok and type(result) == "table" then
			data = result
			isNew = false
		elseif not ok then
			warn("[AbyssSurge] Error cargando datos: " .. tostring(result))
		end
	end
	data = reconcile(data or defaultProfile())
	DataService.Profiles[player] = data
	DataService.RegenEnergy(player)
	return data, isNew
end

function DataService.Save(player)
	local data = DataService.Profiles[player]
	if not data or not store then return end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, data)
	end)
	if not ok then
		warn("[AbyssSurge] Error guardando datos: " .. tostring(err))
	end
end

function DataService.Get(player)
	return DataService.Profiles[player]
end

function DataService.Release(player)
	DataService.Save(player)
	DataService.Profiles[player] = nil
end

-- Regeneración de energía basada en tiempo (también offline)
function DataService.RegenEnergy(player)
	local d = DataService.Profiles[player]
	if not d then return end
	local now = os.time()
	if d.Energy >= Config.EnergyMax then
		d.EnergyTs = now
		return
	end
	local gained = math.floor((now - d.EnergyTs) / Config.EnergyRegenSeconds)
	if gained > 0 then
		d.Energy = math.min(Config.EnergyMax, d.Energy + gained)
		d.EnergyTs = d.EnergyTs + gained * Config.EnergyRegenSeconds
	end
end

function DataService.GetRankIndex(player)
	local d = DataService.Profiles[player]
	if not d then return 1 end
	return Config.GetRankIndex(d.Exp)
end

-- Stats finales del jugador (clase + rango)
function DataService.GetStats(player)
	local d = DataService.Profiles[player]
	if not d or not d.Class then
		return { HP = 100, ATK = 5, DEF = 2, VEL = 8, RankIndex = 1 }
	end
	local c = Config.Classes[d.Class]
	local rankIndex = Config.GetRankIndex(d.Exp)
	local mult = 1 + (rankIndex - 1) * Config.RankStatBonus
	return {
		HP = math.floor(c.HP * mult),
		ATK = c.ATK * mult,
		DEF = c.DEF * mult,
		VEL = c.VEL,
		RankIndex = rankIndex,
	}
end

-- Devuelve true si subió de rango (nuevo índice)
function DataService.AddRewards(player, exp, gold, essence)
	local d = DataService.Profiles[player]
	if not d then return false, 1 end
	local before = Config.GetRankIndex(d.Exp)
	d.Exp = d.Exp + math.floor(exp)
	d.Gold = d.Gold + math.floor(gold)
	d.Essence = d.Essence + math.floor(essence)
	local after = Config.GetRankIndex(d.Exp)
	return after > before, after
end

-- Envía el estado completo al cliente (para la UI)
function DataService.Push(player)
	local d = DataService.Profiles[player]
	if not d or not DataService.Net then return end
	DataService.RegenEnergy(player)
	local stats = DataService.GetStats(player)
	local rank = Config.Ranks[stats.RankIndex]
	local nextRank = Config.Ranks[stats.RankIndex + 1]
	DataService.Net:FireClient(player, "State", {
		Class = d.Class,
		Exp = d.Exp,
		RankIndex = stats.RankIndex,
		RankName = rank.Name,
		NextExp = nextRank and nextRank.Exp or nil,
		Gold = d.Gold,
		Essence = d.Essence,
		Crystals = d.Crystals,
		ReviveTokens = d.ReviveTokens,
		DungeonKeys = d.DungeonKeys,
		PowerRerolls = d.PowerRerolls,
		Energy = d.Energy,
		EnergyMax = Config.EnergyMax,
		AbilityLevels = d.Class and d.AbilityLevels[d.Class] or nil,
		Cleared = d.Cleared,
		Ending = d.Ending,
		Stats = stats,
	})
	-- leaderstats
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Rango.Value = rank.Name
		ls.Oro.Value = d.Gold
	end
end

function DataService.Init()
	task.spawn(function()
		while true do
			task.wait(120)
			for _, p in ipairs(Players:GetPlayers()) do
				DataService.Save(p)
			end
		end
	end)
	game:BindToClose(function()
		for _, p in ipairs(Players:GetPlayers()) do
			DataService.Save(p)
		end
	end)
end

return DataService
