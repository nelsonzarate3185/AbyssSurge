-- Abyss Surge :: DungeonService
-- Mazmorras: 3 pisos + 1 jefe. IA de enemigos, recompensas, muerte y revivir.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("AbyssShared")
local Config = require(Shared:WaitForChild("Config"))
local Story = require(Shared:WaitForChild("Story"))

local WorldBuilder = require(script.Parent:WaitForChild("WorldBuilder"))
local EnemyFactory = require(script.Parent:WaitForChild("EnemyFactory"))

local DungeonService = {}
DungeonService.Net = nil
DungeonService.Data = nil
DungeonService.Combat = nil
DungeonService.Monetization = nil
DungeonService.Badges = nil

local runs = {}     -- player -> run
local enemyAI = {}  -- model -> ai data
local slotCounter = 0

local RANK_BADGE_KEYS = { C = "RangoC", B = "RangoB", A = "RangoA", S = "RangoS" }

local function getDiff(diffId)
	for _, d in ipairs(Config.Difficulties) do
		if d.Id == diffId then return d end
	end
	return Config.Difficulties[1]
end

local function notify(player, text, kind)
	DungeonService.Net:FireClient(player, "Notify", text, kind or "info")
end

function DungeonService.GetRun(player)
	return runs[player]
end

function DungeonService.GetEnemies(player)
	local run = runs[player]
	if not run then return {} end
	return run.Enemies
end

local function teleport(player, cf)
	local char = player.Character
	if char and char.PrimaryPart then
		char:PivotTo(cf)
	end
end

local function removeEnemy(run, model)
	for i, m in ipairs(run.Enemies) do
		if m == model then
			table.remove(run.Enemies, i)
			break
		end
	end
	enemyAI[model] = nil
end

local function spawnEnemy(player, run, typeId, pos)
	local model, hum, def = EnemyFactory.Create(typeId, run.Diff.Mult, pos, run.Arena.Model)
	table.insert(run.Enemies, model)
	enemyAI[model] = {
		Def = def, Hum = hum, Player = player, Run = run,
		NextAtk = os.clock() + 1, NextSlam = os.clock() + 4,
		DiffMult = run.Diff.Mult,
	}
	hum.Died:Connect(function()
		if not run.Active then return end
		run.Exp = run.Exp + def.Exp * run.Diff.Reward
		run.Gold = run.Gold + def.Gold * run.Diff.Reward
		local r = model:FindFirstChild("HumanoidRootPart")
		if r then
			DungeonService.Net:FireClient(player, "Popup", r.Position + Vector3.new(0, 5, 0), math.floor(def.Exp * run.Diff.Reward), "exp")
		end
		removeEnemy(run, model)
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Material = Enum.Material.Neon
				p.Color = Color3.fromRGB(30, 0, 50)
			end
		end
		task.delay(0.8, function()
			if model then model:Destroy() end
		end)
	end)
	if def.Boss then
		hum.HealthChanged:Connect(function(h)
			DungeonService.Net:FireClient(player, "BossBar", def.Name, math.max(0, h), hum.MaxHealth)
		end)
		DungeonService.Net:FireClient(player, "BossBar", def.Name, hum.MaxHealth, hum.MaxHealth)
	end
	return model
end

local function randomArenaPos(run, minFromSpawn)
	local o = run.Arena.Origin
	local h = run.Arena.Half
	for _ = 1, 10 do
		local p = o + Vector3.new(math.random(-h, h), 0, math.random(-h, h * 0.3))
		if (p - run.Arena.SpawnCFrame.Position).Magnitude > (minFromSpawn or 25) then
			return p
		end
	end
	return o
end

local function waitClear(run)
	while run.Active and #run.Enemies > 0 do
		task.wait(0.3)
	end
	return run.Active
end

local function runSequence(player, run)
	local dungeon = Config.Dungeons[run.DungeonId]
	task.wait(1.5)
	for floorIdx, wave in ipairs(dungeon.Floors) do
		if not run.Active then return end
		run.Floor = floorIdx
		DungeonService.Net:FireClient(player, "Floor", floorIdx, #dungeon.Floors)
		notify(player, "Piso " .. floorIdx .. " / " .. #dungeon.Floors, "floor")
		task.wait(1.2)
		for _, group in ipairs(wave) do
			for _ = 1, group[2] do
				if not run.Active then return end
				spawnEnemy(player, run, group[1], randomArenaPos(run, 25))
				task.wait(0.25)
			end
		end
		if not waitClear(run) then return end
		notify(player, "¡Piso despejado!", "good")
		task.wait(2)
	end
	-- JEFE
	if not run.Active then return end
	run.Floor = 4
	local bossDef = Config.Enemies[dungeon.Boss]
	DungeonService.Net:FireClient(player, "Floor", 4, #dungeon.Floors)
	if bossDef.Final then
		DungeonService.Net:FireClient(player, "Dialogue", "Vor", Story.VorIntro)
		task.wait(5)
	else
		notify(player, "¡JEFE: " .. bossDef.Name .. "!", "boss")
		task.wait(1.5)
	end
	if not run.Active then return end
	spawnEnemy(player, run, dungeon.Boss, run.Arena.Origin + Vector3.new(0, 0, -20))
	if not waitClear(run) then return end
	if bossDef.Final then
		DungeonService.Net:FireClient(player, "Dialogue", "Vor", { Story.VorDefeat })
		task.wait(3)
	end
	DungeonService.EndRun(player, true)
end

---------------------------------------------------------------------
-- Entrar / salir
---------------------------------------------------------------------
function DungeonService.Enter(player, dungeonId, diffId)
	local Data = DungeonService.Data
	local d = Data.Get(player)
	local dungeon = Config.Dungeons[dungeonId]
	if not d or not dungeon then return end
	if runs[player] then
		notify(player, "Ya estás en una mazmorra.", "bad")
		return
	end
	if not d.Class then
		notify(player, "Primero elegí tu clase.", "bad")
		return
	end
	local rankIndex = Config.GetRankIndex(d.Exp)
	if rankIndex < dungeon.MinRank then
		notify(player, "Necesitás rango " .. Config.Ranks[dungeon.MinRank].Name .. " para entrar.", "bad")
		return
	end
	Data.RegenEnergy(player)
	if d.Energy < Config.EnergyCost then
		notify(player, "Sin energía. Esperá o recargá con gemas.", "bad")
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end

	if d.Energy >= Config.EnergyMax then
		d.EnergyTs = os.time()
	end
	d.Energy = d.Energy - Config.EnergyCost

	slotCounter = slotCounter + 1
	local diff = getDiff(diffId)
	local run = {
		DungeonId = dungeonId, Diff = diff, Active = true, Enemies = {}, Floor = 0,
		Exp = 0, Gold = 0, Dead = false, PendingRevive = false,
	}
	run.Arena = WorldBuilder.BuildArena(slotCounter, dungeonId)
	runs[player] = run

	player:SetAttribute("InDungeon", true)
	hum.Health = hum.MaxHealth
	teleport(player, run.Arena.SpawnCFrame)
	DungeonService.Net:FireClient(player, "DungeonStart", dungeon.Name, diff.Name, dungeon.Act)
	Data.Push(player)
	task.spawn(runSequence, player, run)
end

function DungeonService.EndRun(player, success)
	local run = runs[player]
	if not run or not run.Active then return end
	run.Active = false
	runs[player] = nil
	for _, m in ipairs(run.Enemies) do
		enemyAI[m] = nil
	end
	player:SetAttribute("InDungeon", false)
	DungeonService.Net:FireClient(player, "BossBar", nil)

	local Data = DungeonService.Data
	local d = Data.Get(player)
	local dungeon = Config.Dungeons[run.DungeonId]
	local result = { Success = success, Dungeon = dungeon.Name }
	if success and d then
		local firstClear = not d.Cleared[run.DungeonId]
		local anyClearedBefore = next(d.Cleared) ~= nil
		local mult = run.Diff.Reward * (firstClear and 1.5 or 1)
		local exp = dungeon.Exp * mult + run.Exp
		local gold = dungeon.Gold * mult + run.Gold
		local essence = dungeon.Essence * mult
		local Mon = DungeonService.Monetization
		if Mon then
			exp = exp * Mon.XpMultiplier(player)
			local lootMult = Mon.LootMultiplier(player)
			gold = gold * lootMult
			essence = essence * lootMult
		end
		d.Cleared[run.DungeonId] = true
		local rankUp, newRank = Data.AddRewards(player, exp, gold, essence)
		result.Exp = math.floor(exp)
		result.Gold = math.floor(gold)
		result.Essence = math.floor(essence)
		result.FirstClear = firstClear
		result.RankUp = rankUp
		result.RankName = Config.Ranks[newRank].Name
		if rankUp then
			DungeonService.Net:FireClient(player, "Vex", Story.VexRankUp[newRank] or "...")
		end
		if Config.Enemies[dungeon.Boss].Final and not d.Ending then
			result.ChooseEnding = true
		end

		local Badges = DungeonService.Badges
		if Badges then
			if not anyClearedBefore then
				Badges.Award(player, "PrimeraMazmorra")
			end
			if rankUp then
				local badgeKey = RANK_BADGE_KEYS[result.RankName]
				if badgeKey then
					Badges.Award(player, badgeKey)
				end
			end
			if Config.Enemies[dungeon.Boss].Final then
				Badges.Award(player, "Monarca")
			end
			local clearedCount = 0
			for _ in pairs(d.Cleared) do
				clearedCount += 1
			end
			if clearedCount >= #Config.DungeonOrder then
				Badges.Award(player, "ExploradorAbisal")
			end
		end
	end
	DungeonService.Net:FireClient(player, "DungeonEnd", result)
	Data.Push(player)

	task.delay(success and 4 or 0.5, function()
		if player.Parent then
			if success then
				teleport(player, WorldBuilder.HubSpawn)
			end
			DungeonService.Combat.ApplyCharacter(player)
		end
		if run.Arena and run.Arena.Model then
			run.Arena.Model:Destroy()
		end
	end)
end

function DungeonService.Leave(player)
	local run = runs[player]
	if not run then return end
	DungeonService.EndRun(player, false)
	teleport(player, WorldBuilder.HubSpawn)
end

---------------------------------------------------------------------
-- Muerte / revivir
---------------------------------------------------------------------
function DungeonService.OnPlayerDied(player)
	local run = runs[player]
	if not run or not run.Active then return end
	run.Dead = true
	local d = DungeonService.Data.Get(player)
	local Mon = DungeonService.Monetization
	local freeRevive = Mon and Mon.HasReviveToken(player)
	local canRevive = d and (freeRevive or d.Crystals >= Config.CrystalCosts.Revive)
	DungeonService.Net:FireClient(player, "DungeonDeath", canRevive, freeRevive and 0 or Config.CrystalCosts.Revive)
end

function DungeonService.Revive(player)
	local run = runs[player]
	if not run or not run.Active or not run.Dead then return end
	local d = DungeonService.Data.Get(player)
	if not d then return end
	local Mon = DungeonService.Monetization
	if Mon and Mon.ConsumeReviveToken(player) then
		-- revivir gratis, ya comprado
	elseif d.Crystals >= Config.CrystalCosts.Revive then
		d.Crystals -= Config.CrystalCosts.Revive
	else
		return
	end
	run.PendingRevive = true
	player:LoadCharacter()
end

-- Llamar desde CharacterAdded. Devuelve true si el jugador vuelve a la mazmorra.
function DungeonService.OnCharacterAdded(player, char)
	local run = runs[player]
	if not run or not run.Active then return false end
	if run.PendingRevive then
		run.PendingRevive = false
		run.Dead = false
		task.spawn(function()
			char:WaitForChild("HumanoidRootPart")
			task.wait(0.2)
			DungeonService.Combat.ApplyCharacter(player)
			char:PivotTo(run.Arena.SpawnCFrame)
			notify(player, "¡Reviviste!", "good")
			DungeonService.Data.Push(player)
		end)
		return true
	end
	-- murió y no revivió: falla la mazmorra
	DungeonService.EndRun(player, false)
	return false
end

---------------------------------------------------------------------
-- IA de enemigos
---------------------------------------------------------------------
local function tickEnemy(model, ai, t)
	local hum = ai.Hum
	if not model.Parent or hum.Health <= 0 then return end
	local root = model:FindFirstChild("HumanoidRootPart")
	local char = ai.Player.Character
	local proot = char and char:FindFirstChild("HumanoidRootPart")
	local phum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not proot or not phum or phum.Health <= 0 then
		hum:MoveTo(root and root.Position or Vector3.new())
		return
	end
	local def = ai.Def
	local offset = proot.Position - root.Position
	local flat = Vector3.new(offset.X, 0, offset.Z)
	local dist = flat.Magnitude
	if dist > def.Range then
		hum:MoveTo(proot.Position)
	else
		if dist > 0.1 then
			hum:MoveTo(root.Position + flat.Unit * 0.5)
		end
		if t >= ai.NextAtk then
			ai.NextAtk = t + def.AtkCd
			DungeonService.Net:FireClient(ai.Player, "FX", "enemyWindup", { Pos = root.Position, Color = def.Eye })
			task.delay(0.35, function()
				if hum.Health <= 0 or not model.Parent then return end
				local pr = ai.Player.Character and ai.Player.Character:FindFirstChild("HumanoidRootPart")
				if pr and (pr.Position - root.Position).Magnitude <= def.Range + 3 then
					DungeonService.Combat.DamagePlayer(ai.Player, (model:GetAttribute("ATK") or def.ATK))
				end
			end)
		end
	end
	-- golpe en área de los jefes (telegrafiado: ¡esquivá con Shift!)
	if def.Boss and t >= ai.NextSlam then
		local interval = 7 / math.sqrt(ai.DiffMult)
		ai.NextSlam = t + interval
		local center = Vector3.new(root.Position.X, ai.Run.Arena.Origin.Y + 3, root.Position.Z)
		DungeonService.Net:FireClient(ai.Player, "FX", "telegraph", { Pos = center, Range = def.SlamRadius, Time = 1.2 })
		task.delay(1.2, function()
			if hum.Health <= 0 or not model.Parent then return end
			local pr = ai.Player.Character and ai.Player.Character:FindFirstChild("HumanoidRootPart")
			if pr then
				local fd = Vector3.new(pr.Position.X - center.X, 0, pr.Position.Z - center.Z).Magnitude
				if fd <= def.SlamRadius then
					DungeonService.Combat.DamagePlayer(ai.Player, def.SlamDmg * ai.DiffMult)
				end
			end
			DungeonService.Net:FireClient(ai.Player, "FX", "nova", { Pos = center, Range = def.SlamRadius, Color = Color3.fromRGB(255, 30, 30), Look = Vector3.new(0, 0, -1) })
		end)
	end
end

function DungeonService.Init()
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc = acc + dt
		if acc < 0.15 then return end
		acc = 0
		local t = os.clock()
		for model, ai in pairs(enemyAI) do
			if ai.Run.Active then
				local ok, err = pcall(tickEnemy, model, ai, t)
				if not ok then
					warn("[AbyssSurge] IA: " .. tostring(err))
					enemyAI[model] = nil
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		local run = runs[p]
		if run then
			run.Active = false
			runs[p] = nil
			for _, m in ipairs(run.Enemies) do enemyAI[m] = nil end
			if run.Arena and run.Arena.Model then run.Arena.Model:Destroy() end
		end
	end)
end

return DungeonService
