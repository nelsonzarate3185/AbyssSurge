-- Abyss Surge :: Monetization
-- Game Passes y Developer Products. La entrega escribe directo en el mismo
-- perfil que maneja DataService (Crystals, ReviveTokens, etc.) — una sola
-- fuente de verdad, un solo DataStore, sin economía paralela.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MConfig = require(ReplicatedStorage:WaitForChild("AbyssShared"):WaitForChild("MonetizationConfig"))

local Monetization = {}
Monetization.Data = nil -- DataService, lo asigna Main
Monetization.Net = nil  -- RemoteEvent, lo asigna Main

local MAX_PURCHASE_HISTORY = 100
local processing: { [number]: boolean } = {}

-- Lookups construidos una sola vez a partir de MonetizationConfig
local passIdById = {}   -- Id (string) -> PassId (number)
local idByPassId = {}   -- PassId (number) -> Id (string)
for _, pass in ipairs(MConfig.GamePasses) do
	passIdById[pass.Id] = pass.PassId
	idByPassId[pass.PassId] = pass.Id
end

local productIdById = {} -- Id (string) -> ProductId (number)
local grantByProductId = {} -- ProductId (number) -> Grant
for _, product in ipairs(MConfig.Products) do
	productIdById[product.Id] = product.ProductId
	grantByProductId[product.ProductId] = product.Grant
end

local GRANT_HANDLERS = {
	Crystals = function(d, grant)
		d.Crystals += grant.Amount
	end,
	ReviveToken = function(d, grant)
		d.ReviveTokens += grant.Amount
	end,
	DungeonKey = function(d, grant)
		d.DungeonKeys += grant.Amount
	end,
	PowerReroll = function(d, grant)
		d.PowerRerolls += grant.Amount
	end,
	XPBoost = function(d, grant)
		-- Si ya tenía un boost activo, se suma el tiempo
		d.XpBoostUntil = math.max(d.XpBoostUntil, os.time()) + grant.Seconds
	end,
}

---------------------------------------------------------------------------
-- Pases de juego
---------------------------------------------------------------------------

function Monetization.VerifyPasses(player: Player)
	for _, pass in ipairs(MConfig.GamePasses) do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
		end)
		player:SetAttribute("Pass_" .. pass.Id, ok and owns or false)
	end
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
	if not wasPurchased then
		return
	end
	local id = idByPassId[passId]
	if id then
		player:SetAttribute("Pass_" .. id, true)
	end
end)

function Monetization.PromptGamePassPurchase(player: Player, id: string)
	local passId = passIdById[id]
	if not passId then
		warn("[Monetization] Pase desconocido:", id)
		return
	end
	if Monetization.HasPass(player, id) then
		if Monetization.Net then
			Monetization.Net:FireClient(player, "Notify", "Ya tenés ese pase.", "info")
		end
		return
	end
	MarketplaceService:PromptGamePassPurchase(player, passId)
end

---------------------------------------------------------------------------
-- Productos (ProcessReceipt)
---------------------------------------------------------------------------

function Monetization.PromptProductPurchase(player: Player, id: string)
	local productId = productIdById[id]
	if not productId then
		warn("[Monetization] Producto desconocido:", id)
		return
	end
	MarketplaceService:PromptProductPurchase(player, productId)
end

local function processReceipt(receipt)
	local grant = grantByProductId[receipt.ProductId]
	if not grant then
		warn("[Monetization] ProductId desconocido:", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	local d = player and Monetization.Data.Get(player)
	if not d then
		-- Roblox reintenta el recibo la próxima vez que el jugador entre
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	while processing[receipt.PlayerId] do
		task.wait()
	end
	processing[receipt.PlayerId] = true

	if table.find(d.Purchases, receipt.PurchaseId) then
		processing[receipt.PlayerId] = nil
		return Enum.ProductPurchaseDecision.PurchaseGranted -- ya entregado antes
	end

	GRANT_HANDLERS[grant.Type](d, grant)
	table.insert(d.Purchases, receipt.PurchaseId)
	while #d.Purchases > MAX_PURCHASE_HISTORY do
		table.remove(d.Purchases, 1)
	end

	Monetization.Data.Save(player)
	Monetization.Data.Push(player)
	if Monetization.Net then
		Monetization.Net:FireClient(player, "Notify", "¡Gracias por tu compra!", "good")
	end

	processing[receipt.PlayerId] = nil
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

---------------------------------------------------------------------------
-- Beneficios consultados por el resto del servidor
---------------------------------------------------------------------------

function Monetization.HasPass(player: Player, id: string): boolean
	return player:GetAttribute("Pass_" .. id) == true
end

-- 1 base, +1 con el pase Doble XP, +1 con el boost de 30 min (acumulables)
function Monetization.XpMultiplier(player: Player): number
	local mult = 1
	if Monetization.HasPass(player, "DoubleXP") then
		mult += 1
	end
	local d = Monetization.Data.Get(player)
	if d and d.XpBoostUntil > os.time() then
		mult += 1
	end
	return mult
end

function Monetization.LootMultiplier(player: Player): number
	if Monetization.HasPass(player, "HunterRankS") then
		return 1.5
	end
	return 1
end

function Monetization.HasReviveToken(player: Player): boolean
	local d = Monetization.Data.Get(player)
	return d ~= nil and d.ReviveTokens > 0
end

-- Devuelve true si tenía un revivir comprado y lo consumió
function Monetization.ConsumeReviveToken(player: Player): boolean
	local d = Monetization.Data.Get(player)
	if not d or d.ReviveTokens <= 0 then
		return false
	end
	d.ReviveTokens -= 1
	return true
end

---------------------------------------------------------------------------
-- Inicio
---------------------------------------------------------------------------

function Monetization.Init()
	MarketplaceService.ProcessReceipt = processReceipt
end

return Monetization
