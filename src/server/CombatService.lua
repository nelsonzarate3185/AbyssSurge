-- Abyss Surge :: CombatService
-- Valida y ejecuta ataques/poderes en el servidor (anti-trampas básico).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("AbyssShared"):WaitForChild("Config"))

local CombatService = {}
CombatService.Net = nil
CombatService.Data = nil         -- DataService
CombatService.GetEnemies = nil   -- function(player) -> { model, ... }  (lo asigna DungeonService)

local state = {} -- player -> runtime combat state

local function now()
	return os.clock()
end

function CombatService.GetState(player)
	local s = state[player]
	if not s then
		s = { Cooldowns = {}, IFrameUntil = 0, ShieldUntil = 0, ShieldRed = 0, BuffUntil = 0, BuffAmt = 0 }
		state[player] = s
	end
	return s
end

function CombatService.ClearState(player)
	state[player] = nil
end

local function getRoot(player)
	local char = player.Character
	if not char then return nil, nil end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then return nil, nil end
	return root, hum
end

local function flatUnit(v, fallback)
	if typeof(v) ~= "Vector3" then return fallback end
	local f = Vector3.new(v.X, 0, v.Z)
	if f.Magnitude < 0.01 then return fallback end
	return f.Unit
end

local function enemyRoot(m)
	return m and m.Parent and m:FindFirstChild("HumanoidRootPart")
end

local function enemyAlive(m)
	local h = m and m:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0
end

---------------------------------------------------------------------
-- Aplicar stats al personaje + aura según rango
---------------------------------------------------------------------
function CombatService.ApplyCharacter(player)
	local char = player.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root then return end
	local d = CombatService.Data.Get(player)
	local stats = CombatService.Data.GetStats(player)
	hum.MaxHealth = stats.HP
	hum.Health = stats.HP
	hum.WalkSpeed = 12 + stats.VEL * 0.9
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer

	local old = root:FindFirstChild("AbyssAura")
	if old then old:Destroy() end
	local oldLight = root:FindFirstChild("AbyssLight")
	if oldLight then oldLight:Destroy() end
	if d and d.Class then
		local cls = Config.Classes[d.Class]
		local r = stats.RankIndex
		local darken = (r - 1) / 10 -- el aura se oscurece al subir de rango
		local c1 = cls.Color:Lerp(Color3.new(0, 0, 0), darken)
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "AbyssAura"
		pe.Color = ColorSequence.new(c1, Color3.fromRGB(10, 0, 20))
		pe.LightEmission = 0.6
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6 + r * 0.25), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
		pe.Rate = 6 + r * 6
		pe.Lifetime = NumberRange.new(0.6, 1.2)
		pe.Speed = NumberRange.new(1, 2 + r * 0.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Acceleration = Vector3.new(0, 4, 0)
		pe.Parent = root
		local light = Instance.new("PointLight")
		light.Name = "AbyssLight"
		light.Color = cls.Color
		light.Range = 6 + r * 2
		light.Brightness = 1.2
		light.Parent = root
	end
end

---------------------------------------------------------------------
-- Daño
---------------------------------------------------------------------
function CombatService.DamageEnemy(player, enemy, mult)
	if not enemyAlive(enemy) then return 0 end
	local stats = CombatService.Data.GetStats(player)
	local s = CombatService.GetState(player)
	local atk = stats.ATK
	if s.BuffUntil > now() then
		atk = atk * (1 + s.BuffAmt)
	end
	local crit = math.random() < Config.CritChance
	local raw = atk * mult * (crit and Config.CritMult or 1)
	local dmg = math.max(1, math.floor(raw - (enemy:GetAttribute("DEF") or 0) * 0.5 + 0.5))
	local hum = enemy:FindFirstChildOfClass("Humanoid")
	enemy:SetAttribute("LastHitBy", player.UserId)
	hum:TakeDamage(dmg)
	local r = enemyRoot(enemy)
	if r then
		CombatService.Net:FireClient(player, "Popup", r.Position + Vector3.new(0, 3, 0), dmg, crit and "crit" or "hit")
	end
	return dmg
end

function CombatService.DamagePlayer(player, amount)
	local root, hum = getRoot(player)
	if not root then return 0 end
	local s = CombatService.GetState(player)
	local t = now()
	if s.IFrameUntil > t then
		CombatService.Net:FireClient(player, "Popup", root.Position + Vector3.new(0, 3, 0), 0, "dodge")
		return 0
	end
	local stats = CombatService.Data.GetStats(player)
	local dmg = math.max(1, amount - stats.DEF * 0.5)
	if s.ShieldUntil > t then
		dmg = dmg * (1 - s.ShieldRed)
	end
	dmg = math.floor(dmg + 0.5)
	hum:TakeDamage(dmg)
	CombatService.Net:FireClient(player, "Popup", root.Position + Vector3.new(0, 3, 0), dmg, "taken")
	return dmg
end

---------------------------------------------------------------------
-- Selección de objetivos
---------------------------------------------------------------------
local function enemiesFor(player)
	if CombatService.GetEnemies then
		return CombatService.GetEnemies(player)
	end
	return {}
end

local function hitCone(player, origin, look, range, mult)
	local hits = 0
	for _, e in ipairs(enemiesFor(player)) do
		local r = enemyRoot(e)
		if r and enemyAlive(e) then
			local to = Vector3.new(r.Position.X - origin.X, 0, r.Position.Z - origin.Z)
			local dist = to.Magnitude
			local size = r.Size.X / 2
			if dist <= range + size and (dist < 3 or to.Unit:Dot(look) > 0.25) then
				CombatService.DamageEnemy(player, e, mult)
				hits = hits + 1
			end
		end
	end
	return hits
end

local function hitCircle(player, center, radius, mult)
	local hits = 0
	for _, e in ipairs(enemiesFor(player)) do
		local r = enemyRoot(e)
		if r and enemyAlive(e) then
			local to = Vector3.new(r.Position.X - center.X, 0, r.Position.Z - center.Z)
			if to.Magnitude <= radius + r.Size.X / 2 then
				CombatService.DamageEnemy(player, e, mult)
				hits = hits + 1
			end
		end
	end
	return hits
end

local function hitLine(player, a, look, length, width, mult)
	local hits = 0
	for _, e in ipairs(enemiesFor(player)) do
		local r = enemyRoot(e)
		if r and enemyAlive(e) then
			local to = Vector3.new(r.Position.X - a.X, 0, r.Position.Z - a.Z)
			local along = to:Dot(look)
			if along >= -2 and along <= length then
				local perp = (to - look * along).Magnitude
				if perp <= width + r.Size.X / 2 then
					CombatService.DamageEnemy(player, e, mult)
					hits = hits + 1
				end
			end
		end
	end
	return hits
end

---------------------------------------------------------------------
-- Invocaciones aliadas (espectros / bestias)
---------------------------------------------------------------------
function CombatService.SpawnAllies(player, count, duration, mult, color)
	local root = getRoot(player)
	if not root then return end
	for i = 1, count do
		task.spawn(function()
			local ally = Instance.new("Part")
			ally.Name = "Invocacion"
			ally.Shape = Enum.PartType.Ball
			ally.Size = Vector3.new(2.5, 2.5, 2.5)
			ally.Material = Enum.Material.Neon
			ally.Color = color
			ally.Transparency = 0.2
			ally.Anchored = true
			ally.CanCollide = false
			local ang = (i / count) * math.pi * 2
			ally.Position = root.Position + Vector3.new(math.cos(ang) * 4, 2, math.sin(ang) * 4)
			local light = Instance.new("PointLight")
			light.Color = color
			light.Range = 10
			light.Parent = ally
			local trail = Instance.new("ParticleEmitter")
			trail.Color = ColorSequence.new(color)
			trail.LightEmission = 1
			trail.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
			trail.Rate = 30
			trail.Lifetime = NumberRange.new(0.3, 0.6)
			trail.Speed = NumberRange.new(0, 1)
			trail.Parent = ally
			ally.Parent = workspace
			local endAt = now() + duration
			local nextHit = 0
			while now() < endAt and ally.Parent and player.Parent do
				local best, bestDist = nil, math.huge
				for _, e in ipairs(enemiesFor(player)) do
					local r = enemyRoot(e)
					if r and enemyAlive(e) then
						local dd = (r.Position - ally.Position).Magnitude
						if dd < bestDist then
							best, bestDist = e, dd
						end
					end
				end
				if best then
					local target = enemyRoot(best).Position + Vector3.new(0, 1, 0)
					if bestDist > 4 then
						local step = math.min(bestDist - 3, 30 * 0.1)
						ally.Position = ally.Position + (target - ally.Position).Unit * step
					elseif now() >= nextHit then
						nextHit = now() + 0.7
						CombatService.DamageEnemy(player, best, mult)
					end
				else
					local pr = getRoot(player)
					if pr then
						local target = pr.Position + Vector3.new(math.cos(ang) * 4, 2, math.sin(ang) * 4)
						ally.Position = ally.Position:Lerp(target, 0.2)
					end
				end
				task.wait(0.1)
			end
			ally:Destroy()
		end)
	end
end

local function highlight(player, color, duration)
	local char = player.Character
	if not char then return end
	local h = Instance.new("Highlight")
	h.FillColor = color
	h.FillTransparency = 0.6
	h.OutlineColor = color
	h.Parent = char
	Debris:AddItem(h, duration)
end

---------------------------------------------------------------------
-- Entradas del jugador
---------------------------------------------------------------------
function CombatService.BasicAttack(player, look)
	local d = CombatService.Data.Get(player)
	if not d or not d.Class then return end
	local root = getRoot(player)
	if not root then return end
	local s = CombatService.GetState(player)
	local stats = CombatService.Data.GetStats(player)
	local cd = Config.BasicCooldown(stats.VEL)
	local t = now()
	if (s.Cooldowns.Basic or 0) > t + 0.1 then return end
	s.Cooldowns.Basic = t + cd
	look = flatUnit(look, root.CFrame.LookVector)
	local cls = Config.Classes[d.Class]
	hitCone(player, root.Position, look, Config.BasicAttack.Range, Config.BasicAttack.Mult)
	CombatService.Net:FireAllClients("FX", "slash", { Pos = root.Position, Look = look, Range = Config.BasicAttack.Range, Color = cls.Color })
end

function CombatService.Dodge(player)
	local s = CombatService.GetState(player)
	local t = now()
	if (s.Cooldowns.Dodge or 0) > t + 0.1 then return end
	s.Cooldowns.Dodge = t + Config.DodgeCooldown
	s.IFrameUntil = t + Config.DodgeIFrames
end

function CombatService.UseAbility(player, slot, look)
	if slot ~= "Q" and slot ~= "E" and slot ~= "R" and slot ~= "F" then return end
	local d = CombatService.Data.Get(player)
	if not d or not d.Class then return end
	local root, hum = getRoot(player)
	if not root then return end
	local cls = Config.Classes[d.Class]
	local abilityId = cls.Abilities[slot]
	local a = Config.Abilities[abilityId]
	local tier = d.AbilityLevels[d.Class][slot] or 1
	local s = CombatService.GetState(player)
	local t = now()
	if (s.Cooldowns[slot] or 0) > t + 0.15 then return end
	s.Cooldowns[slot] = t + a.Cooldown

	look = flatUnit(look, root.CFrame.LookVector)
	local kind = Config.GetAbilityKind(abilityId, tier)
	local mult = a.Mult * Config.TierMult[tier]
	local range = (a.Range or 10) * (1 + (tier - 1) * 0.1)
	local pos = root.Position
	local fxData = { Pos = pos, Look = look, Range = range, Color = a.Color, Tier = tier }

	if kind == "melee" then
		hitCone(player, pos, look, range, mult)
		CombatService.Net:FireAllClients("FX", "slash", fxData)
	elseif kind == "aoe" then
		if a.TierKind and a.TierKind[tier] then
			range = 14 -- evolución a área (ej: Tornado Oscuro)
			fxData.Range = range
		end
		hitCircle(player, pos, range, mult)
		CombatService.Net:FireAllClients("FX", "nova", fxData)
		if a.SummonAtTier and tier >= a.SummonAtTier then
			CombatService.SpawnAllies(player, 3, 8, 0.6 * Config.TierMult[tier], a.Color)
		end
	elseif kind == "projectile" then
		hitLine(player, pos, look, range, 3.5, mult)
		CombatService.Net:FireAllClients("FX", "beam", fxData)
	elseif kind == "dash" then
		hitLine(player, pos, look, range, 5, mult)
		s.IFrameUntil = t + 0.4
		CombatService.Net:FireClient(player, "DashMove", look, range)
		CombatService.Net:FireAllClients("FX", "dash", fxData)
	elseif kind == "shield" then
		s.ShieldUntil = t + a.Duration * (1 + (tier - 1) * 0.2)
		s.ShieldRed = math.min(0.85, a.Reduction + (tier - 1) * 0.07)
		highlight(player, a.Color, a.Duration)
		CombatService.Net:FireAllClients("FX", "shield", fxData)
	elseif kind == "heal" then
		hum.Health = math.min(hum.MaxHealth, hum.Health + hum.MaxHealth * a.HealPct * Config.TierMult[tier])
		s.ShieldUntil = t + a.Duration
		s.ShieldRed = a.Reduction
		highlight(player, a.Color, a.Duration)
		CombatService.Net:FireAllClients("FX", "heal", fxData)
	elseif kind == "buff" then
		s.BuffUntil = t + a.Duration
		s.BuffAmt = a.AtkBonus * Config.TierMult[tier]
		highlight(player, a.Color, a.Duration)
		CombatService.Net:FireAllClients("FX", "buff", fxData)
	elseif kind == "summon" then
		CombatService.SpawnAllies(player, (a.Count or 2) + (tier - 1), a.Duration, mult, a.Color)
		CombatService.Net:FireAllClients("FX", "nova", { Pos = pos, Look = look, Range = 6, Color = a.Color })
	end
	CombatService.Net:FireClient(player, "Cooldown", slot, a.Cooldown)
end

Players.PlayerRemoving:Connect(function(p)
	state[p] = nil
end)

return CombatService
