-- Abyss Surge :: Main (servidor)
-- Punto de entrada: arma el mundo, conecta jugadores y procesa la red.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("AbyssShared")
local Config = require(Shared:WaitForChild("Config"))
local Story = require(Shared:WaitForChild("Story"))

local Server = script.Parent
local DataService = require(Server:WaitForChild("DataService"))
local WorldBuilder = require(Server:WaitForChild("WorldBuilder"))
local CombatService = require(Server:WaitForChild("CombatService"))
local DungeonService = require(Server:WaitForChild("DungeonService"))

-- Red: un solo RemoteEvent con acciones
local Net = Shared:FindFirstChild("Net")
if not Net then
	Net = Instance.new("RemoteEvent")
	Net.Name = "Net"
	Net.Parent = Shared
end

DataService.Net = Net
CombatService.Net = Net
CombatService.Data = DataService
CombatService.GetEnemies = DungeonService.GetEnemies
DungeonService.Net = Net
DungeonService.Data = DataService
DungeonService.Combat = CombatService

Players.RespawnTime = 6
-- Shift se usa para esquivar: desactivamos el Shift Lock
game:GetService("StarterPlayer").EnableMouseLockOption = false

-- Mundo
WorldBuilder.SetupLighting()
WorldBuilder.BuildHub()
DataService.Init()
DungeonService.Init()

---------------------------------------------------------------------
-- Interacciones del mundo (ProximityPrompts)
---------------------------------------------------------------------
for dungeonId, prompt in pairs(WorldBuilder.Portals) do
	prompt.Triggered:Connect(function(player)
		Net:FireClient(player, "OpenDungeon", dungeonId)
	end)
end

WorldBuilder.AltarPrompt.Triggered:Connect(function(player)
	Net:FireClient(player, "OpenAltar")
end)

WorldBuilder.ShopPrompt.Triggered:Connect(function(player)
	Net:FireClient(player, "OpenShop")
end)

WorldBuilder.LyraPrompt.Triggered:Connect(function(player)
	local r = DataService.GetRankIndex(player)
	Net:FireClient(player, "Dialogue", "Lyra", Story.Lyra[r] or Story.Lyra[1])
end)

WorldBuilder.KaelPrompt.Triggered:Connect(function(player)
	local d = DataService.Get(player)
	if not d then return end
	local lines
	if d.Cleared.Ciudadela then
		lines = Story.Kael[d.Ending and 8 or 7]
	else
		lines = Story.Kael[math.min(Config.GetRankIndex(d.Exp), 6)]
	end
	Net:FireClient(player, "Dialogue", "Kael", lines)
end)

---------------------------------------------------------------------
-- Jugadores
---------------------------------------------------------------------
local function onCharacter(player, char)
	local hum = char:WaitForChild("Humanoid")
	char:WaitForChild("HumanoidRootPart")
	local backInDungeon = DungeonService.OnCharacterAdded(player, char)
	if not backInDungeon then
		CombatService.ApplyCharacter(player)
	end
	hum.Died:Connect(function()
		DungeonService.OnPlayerDied(player)
	end)
end

local function onPlayerAdded(player)
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local rango = Instance.new("StringValue")
	rango.Name = "Rango"
	rango.Value = "E"
	rango.Parent = ls
	local oro = Instance.new("IntValue")
	oro.Name = "Oro"
	oro.Parent = ls
	ls.Parent = player

	player:SetAttribute("InDungeon", false)
	local d = DataService.Load(player)

	player.CharacterAdded:Connect(function(char)
		onCharacter(player, char)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end

	DataService.Push(player)
	if not d.SeenIntro or not d.Class then
		Net:FireClient(player, "Intro", Story.Intro)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

Players.PlayerRemoving:Connect(function(player)
	DataService.Release(player)
end)

-- Energía: refrescar UI cada 30 s
task.spawn(function()
	while true do
		task.wait(Config.EnergyRegenSeconds)
		for _, p in ipairs(Players:GetPlayers()) do
			DataService.Push(p)
		end
	end
end)

---------------------------------------------------------------------
-- Acciones del cliente
---------------------------------------------------------------------
local handlers = {}

handlers.RequestState = function(player)
	DataService.Push(player)
end

handlers.ChooseClass = function(player, classId)
	local d = DataService.Get(player)
	if not d or type(classId) ~= "string" or not Config.Classes[classId] then return end
	if player:GetAttribute("InDungeon") then
		Net:FireClient(player, "Notify", "No podés cambiar de clase en una mazmorra.", "bad")
		return
	end
	d.Class = classId
	d.SeenIntro = true
	CombatService.ApplyCharacter(player)
	DataService.Push(player)
	Net:FireClient(player, "Notify", "Ahora sos " .. Config.Classes[classId].Name, "good")
end

handlers.Basic = function(player, look)
	CombatService.BasicAttack(player, look)
end

handlers.Ability = function(player, slot, look)
	if type(slot) ~= "string" then return end
	CombatService.UseAbility(player, slot, look)
end

handlers.Dodge = function(player)
	CombatService.Dodge(player)
end

handlers.EnterDungeon = function(player, dungeonId, diffId)
	if type(dungeonId) ~= "string" or type(diffId) ~= "string" then return end
	DungeonService.Enter(player, dungeonId, diffId)
end

handlers.LeaveDungeon = function(player)
	DungeonService.Leave(player)
end

handlers.Revive = function(player)
	DungeonService.Revive(player)
	DataService.Push(player)
end

handlers.Upgrade = function(player, slot)
	local d = DataService.Get(player)
	if not d or not d.Class then return end
	if slot ~= "Q" and slot ~= "E" and slot ~= "R" and slot ~= "F" then return end
	local levels = d.AbilityLevels[d.Class]
	local tier = levels[slot] or 1
	if tier >= Config.MaxTier then
		Net:FireClient(player, "Notify", "Ese poder ya está al máximo.", "bad")
		return
	end
	local nextTier = tier + 1
	local rankReq = Config.TierRankReq[nextTier]
	if Config.GetRankIndex(d.Exp) < rankReq then
		Net:FireClient(player, "Notify", "Necesitás rango " .. Config.Ranks[rankReq].Name .. " para esta evolución.", "bad")
		return
	end
	local cost = Config.UpgradeCost[nextTier]
	if d.Gold < cost.Gold or d.Essence < cost.Essence then
		Net:FireClient(player, "Notify", "Te falta oro o esencia.", "bad")
		return
	end
	d.Gold = d.Gold - cost.Gold
	d.Essence = d.Essence - cost.Essence
	levels[slot] = nextTier
	local abilityId = Config.Classes[d.Class].Abilities[slot]
	Net:FireClient(player, "Notify", "¡Evolución! " .. Config.GetAbilityName(abilityId, nextTier), "good")
	DataService.Push(player)
end

handlers.BuyEnergy = function(player)
	local d = DataService.Get(player)
	if not d then return end
	DataService.RegenEnergy(player)
	if d.Energy >= Config.EnergyMax then
		Net:FireClient(player, "Notify", "Tu energía ya está llena.", "info")
		return
	end
	if d.Gems < Config.GemCosts.EnergyRefill then
		Net:FireClient(player, "Notify", "No tenés gemas suficientes.", "bad")
		return
	end
	d.Gems = d.Gems - Config.GemCosts.EnergyRefill
	d.Energy = Config.EnergyMax
	d.EnergyTs = os.time()
	Net:FireClient(player, "Notify", "Energía recargada.", "good")
	DataService.Push(player)
end

handlers.BuyGems = function(player, index)
	local product = type(index) == "number" and Config.GemProducts[index]
	if not product then return end
	if product.ProductId == 0 then
		Net:FireClient(player, "Notify", "Configurá el ProductId en Config.GemProducts.", "bad")
		return
	end
	MarketplaceService:PromptProductPurchase(player, product.ProductId)
end

handlers.ChooseEnding = function(player, endingId)
	local d = DataService.Get(player)
	if not d or d.Ending or not d.Cleared.Ciudadela then return end
	for _, e in ipairs(Config.Endings) do
		if e.Id == endingId then
			d.Ending = endingId
			Net:FireClient(player, "Notify", "Título obtenido: " .. e.Title, "good")
			DataService.Push(player)
			return
		end
	end
end

local lastCall = {}
Net.OnServerEvent:Connect(function(player, action, ...)
	if type(action) ~= "string" then return end
	local h = handlers[action]
	if not h then return end
	-- limitador simple: máx ~20 llamadas/seg por acción
	local t = os.clock()
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	if calls[action] and t - calls[action] < 0.05 then return end
	calls[action] = t
	local ok, err = pcall(h, player, ...)
	if not ok then
		warn("[AbyssSurge] Error en acción " .. action .. ": " .. tostring(err))
	end
end)

Players.PlayerRemoving:Connect(function(p)
	lastCall[p] = nil
end)

---------------------------------------------------------------------
-- Compras de gemas (Developer Products)
---------------------------------------------------------------------
MarketplaceService.ProcessReceipt = function(receipt)
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local d = player and DataService.Get(player)
	if not d then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	for _, p in ipairs(Config.GemProducts) do
		if p.ProductId == receipt.ProductId then
			d.Gems = d.Gems + p.Gems
			DataService.Save(player)
			DataService.Push(player)
			Net:FireClient(player, "Notify", "+" .. p.Gems .. " gemas. ¡Gracias!", "good")
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

print("[AbyssSurge] Servidor listo — v" .. Config.Version)
