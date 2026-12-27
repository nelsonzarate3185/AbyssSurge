-- Abyss Surge :: WorldBuilder
-- Construye la Aldea (hub) y las arenas de mazmorra 100% por código.

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("AbyssShared"):WaitForChild("Config"))

local WorldBuilder = {}
WorldBuilder.Portals = {}  -- dungeonId -> ProximityPrompt
WorldBuilder.HubSpawn = CFrame.new(0, 4, 25)

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		if k ~= "Parent" then
			p[k] = v
		end
	end
	p.Parent = props.Parent
	return p
end

local function addLight(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 16
	l.Brightness = brightness or 2
	l.Parent = p
	return l
end

local function label(adornee, text, color, height, size)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, size or 220, 0, 50)
	bb.StudsOffset = Vector3.new(0, height or 4, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 120
	bb.Parent = adornee
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 1, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Parent = bb
	return bb
end

function WorldBuilder.SetupLighting()
	Lighting.ClockTime = 12
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(150, 145, 170)
	Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 210)
	Lighting.FogColor = Color3.fromRGB(200, 200, 220)
	Lighting.FogStart = 400
	Lighting.FogEnd = 1400
	Lighting.GlobalShadows = true
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("BloomEffect") or c:IsA("ColorCorrectionEffect") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.12
	atm.Offset = 0.1
	atm.Color = Color3.fromRGB(210, 200, 230)
	atm.Decay = Color3.fromRGB(150, 140, 180)
	atm.Glare = 0.15
	atm.Haze = 0.4
	atm.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 24
	bloom.Threshold = 1.1
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Contrast = 0.06
	cc.Saturation = 0.08
	cc.TintColor = Color3.fromRGB(245, 242, 250)
	cc.Parent = Lighting
end

local function buildTorch(parent, pos, color)
	part({ Parent = parent, Name = "TorchPole", Size = Vector3.new(0.8, 8, 0.8), Position = pos + Vector3.new(0, 4, 0),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(70, 45, 30) })
	local flame = part({ Parent = parent, Name = "Flame", Size = Vector3.new(1.4, 1.4, 1.4), Position = pos + Vector3.new(0, 8.6, 0),
		Material = Enum.Material.Neon, Color = color, CanCollide = false })
	addLight(flame, color, 22, 2.5)
	local fire = Instance.new("Fire")
	fire.Color = color
	fire.SecondaryColor = Color3.new(0, 0, 0)
	fire.Size = 3
	fire.Heat = 6
	fire.Parent = flame
end

local function buildHouse(parent, cf, wallColor, roofColor)
	local m = Instance.new("Model")
	m.Name = "Casa"
	m.Parent = parent
	part({ Parent = m, Size = Vector3.new(16, 11, 14), CFrame = cf * CFrame.new(0, 5.5, 0),
		Material = Enum.Material.WoodPlanks, Color = wallColor })
	part({ Parent = m, Size = Vector3.new(4, 7, 0.4), CFrame = cf * CFrame.new(0, 3.5, 7.1),
		Material = Enum.Material.Wood, Color = Color3.fromRGB(40, 25, 15) })
	local win = part({ Parent = m, Size = Vector3.new(3, 3, 0.3), CFrame = cf * CFrame.new(5, 7, 7.1),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 190, 90) })
	addLight(win, Color3.fromRGB(255, 180, 80), 12, 1)
	-- techo con dos cuñas
	local w1 = Instance.new("WedgePart")
	w1.Anchored = true
	w1.Size = Vector3.new(17, 6, 8)
	w1.CFrame = cf * CFrame.new(0, 14, 4)
	w1.Material = Enum.Material.Slate
	w1.Color = roofColor
	w1.Parent = m
	local w2 = w1:Clone()
	w2.CFrame = cf * CFrame.new(0, 14, -4) * CFrame.Angles(0, math.pi, 0)
	w2.Parent = m
end

local function buildPortal(parent, dungeonId, cf)
	local d = Config.Dungeons[dungeonId]
	local m = Instance.new("Model")
	m.Name = "Portal_" .. dungeonId
	m.Parent = parent
	local stone = Color3.fromRGB(45, 40, 55)
	part({ Parent = m, Name = "Base", Size = Vector3.new(16, 1, 8), CFrame = cf * CFrame.new(0, 0.5, 0), Material = Enum.Material.Slate, Color = stone })
	part({ Parent = m, Size = Vector3.new(2, 16, 2), CFrame = cf * CFrame.new(-6, 8, 0), Material = Enum.Material.Slate, Color = stone })
	part({ Parent = m, Size = Vector3.new(2, 16, 2), CFrame = cf * CFrame.new(6, 8, 0), Material = Enum.Material.Slate, Color = stone })
	part({ Parent = m, Size = Vector3.new(15, 2, 2.4), CFrame = cf * CFrame.new(0, 16, 0), Material = Enum.Material.Slate, Color = stone })
	local rune = part({ Parent = m, Size = Vector3.new(15.2, 0.4, 2.6), CFrame = cf * CFrame.new(0, 15, 0), Material = Enum.Material.Neon, Color = d.Accent, CanCollide = false })
	local veil = part({ Parent = m, Name = "Veil", Size = Vector3.new(10, 14, 0.4), CFrame = cf * CFrame.new(0, 8, 0),
		Material = Enum.Material.Neon, Color = d.Accent, Transparency = 0.35, CanCollide = false })
	addLight(veil, d.Accent, 26, 3)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(d.Accent)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Rate = 25
	pe.Speed = NumberRange.new(1, 3)
	pe.Lifetime = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = veil
	TweenService:Create(veil, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.65 }):Play()
	TweenService:Create(rune, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.5 }):Play()

	local rankName = Config.Ranks[d.MinRank].Name
	label(rune, d.Name .. "\n[Rango " .. rankName .. "+]", d.Accent, 4, 260)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Entrar"
	prompt.ObjectText = d.Name
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", "Portal")
	prompt:SetAttribute("Id", dungeonId)
	prompt.Parent = veil
	WorldBuilder.Portals[dungeonId] = prompt
	return prompt
end

-- NPC con forma humana (usa el avatar por defecto; si falla, figura de bloques)
function WorldBuilder.BuildNPC(parent, name, cf, color, title)
	local model = nil
	local ok = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = Color3.fromRGB(234, 192, 160)
		desc.LeftArmColor = color
		desc.RightArmColor = color
		desc.TorsoColor = color
		desc.LeftLegColor = Color3.fromRGB(30, 30, 40)
		desc.RightLegColor = Color3.fromRGB(30, 30, 40)
		model = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		model = Instance.new("Model")
		local root = part({ Parent = model, Name = "HumanoidRootPart", Size = Vector3.new(2, 2, 1), Transparency = 1 })
		part({ Parent = model, Name = "Torso", Size = Vector3.new(2, 3, 1), CFrame = root.CFrame, Color = color })
		part({ Parent = model, Name = "Head", Size = Vector3.new(1.4, 1.4, 1.4), CFrame = root.CFrame * CFrame.new(0, 2.2, 0), Color = Color3.fromRGB(234, 192, 160) })
		local h = Instance.new("Humanoid")
		h.Parent = model
		model.PrimaryPart = root
	end
	model.Name = name
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	model.Parent = parent
	model:PivotTo(cf * CFrame.new(0, 3, 0))
	local head = model:FindFirstChild("Head") or model.PrimaryPart
	label(head, name .. "\n" .. title, color, 2.5, 200)
	local aura = part({ Parent = model, Name = "Aura", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 7, 7),
		CFrame = cf * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = color,
		Transparency = 0.4, CanCollide = false })
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Hablar"
	prompt.ObjectText = name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Kind", "Talk")
	prompt:SetAttribute("Id", name)
	prompt.Parent = aura
	return model, prompt
end

function WorldBuilder.BuildHub()
	local old = workspace:FindFirstChild("Aldea")
	if old then old:Destroy() end
	local hub = Instance.new("Folder")
	hub.Name = "Aldea"
	hub.Parent = workspace

	-- suelo
	part({ Parent = hub, Name = "Suelo", Size = Vector3.new(520, 4, 520), Position = Vector3.new(0, -2, 0),
		Material = Enum.Material.Grass, Color = Color3.fromRGB(45, 60, 45) })
	-- plaza
	part({ Parent = hub, Name = "Plaza", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 84, 84),
		CFrame = CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(90, 85, 100) })
	-- camino a los portales
	part({ Parent = hub, Name = "Camino", Size = Vector3.new(14, 0.4, 70), Position = Vector3.new(0, 0.2, -70),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(80, 75, 90) })
	part({ Parent = hub, Name = "ExplanadaPortales", Size = Vector3.new(190, 0.4, 30), Position = Vector3.new(0, 0.2, -115),
		Material = Enum.Material.Cobblestone, Color = Color3.fromRGB(70, 65, 80) })

	-- fuente central
	part({ Parent = hub, Name = "FuenteBase", Shape = Enum.PartType.Cylinder, Size = Vector3.new(2, 16, 16),
		CFrame = CFrame.new(0, 1, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Marble, Color = Color3.fromRGB(180, 175, 190) })
	local water = part({ Parent = hub, Name = "FuenteAgua", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 13, 13),
		CFrame = CFrame.new(0, 2.1, 0) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = Color3.fromRGB(110, 40, 220), Transparency = 0.2 })
	addLight(water, Color3.fromRGB(140, 60, 255), 30, 3)
	local crystal = part({ Parent = hub, Name = "CristalAbismo", Size = Vector3.new(3, 6, 3), CFrame = CFrame.new(0, 7, 0) * CFrame.Angles(0, 0, math.rad(45)),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(170, 80, 255), CanCollide = false })
	TweenService:Create(crystal, TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { CFrame = crystal.CFrame * CFrame.Angles(0, math.pi, 0) }):Play()

	-- spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "SpawnAldea"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(0, 0.5, 25)
	spawn.Material = Enum.Material.Neon
	spawn.Color = Color3.fromRGB(90, 40, 160)
	spawn.Transparency = 0.5
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.Parent = hub

	-- antorchas alrededor de la plaza
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		buildTorch(hub, Vector3.new(math.cos(a) * 40, 0, math.sin(a) * 40), Color3.fromRGB(255, 140, 50))
	end

	-- casas (sur, este y oeste)
	local houseColors = { Color3.fromRGB(110, 80, 60), Color3.fromRGB(90, 70, 60), Color3.fromRGB(120, 95, 70) }
	local idx = 0
	for deg = 20, 340, 32 do
		local a = math.rad(deg + 90) -- arranca desde el sur
		local pos = Vector3.new(math.cos(a) * 95, 0, math.sin(a) * 95)
		if pos.Z > -40 then
			idx = idx + 1
			local cf = CFrame.lookAt(pos, Vector3.new(0, 0, 0))
			buildHouse(hub, cf * CFrame.Angles(0, math.pi, 0), houseColors[(idx % 3) + 1], Color3.fromRGB(60, 30, 50))
		end
	end

	-- árboles muertos alrededor
	local rng = Random.new(42)
	for _ = 1, 40 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(140, 240)
		local base = Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local h = rng:NextNumber(10, 22)
		part({ Parent = hub, Name = "Tronco", Size = Vector3.new(1.6, h, 1.6), Position = base + Vector3.new(0, h / 2, 0),
			Material = Enum.Material.Wood, Color = Color3.fromRGB(50, 40, 35) })
		part({ Parent = hub, Name = "Copa", Shape = Enum.PartType.Ball, Size = Vector3.new(9, 9, 9), Position = base + Vector3.new(0, h + 2, 0),
			Material = Enum.Material.Grass, Color = Color3.fromRGB(50, 35, 70) })
	end

	-- El Abismo en el horizonte (norte)
	local chasm = part({ Parent = hub, Name = "ElAbismo", Size = Vector3.new(260, 1, 60), Position = Vector3.new(0, 0.1, -205),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(15, 0, 30) })
	part({ Parent = hub, Name = "BordeAbismo", Size = Vector3.new(262, 0.6, 2), Position = Vector3.new(0, 0.4, -175),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(170, 40, 255), CanCollide = false })
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(Color3.fromRGB(150, 50, 255), Color3.fromRGB(20, 0, 40))
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 6) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	pe.Rate = 40
	pe.Lifetime = NumberRange.new(3, 6)
	pe.Speed = NumberRange.new(6, 14)
	pe.EmissionDirection = Enum.NormalId.Top
	pe.Parent = chasm
	-- barrera invisible antes del abismo
	part({ Parent = hub, Name = "Barrera", Size = Vector3.new(520, 40, 2), Position = Vector3.new(0, 20, -172), Transparency = 1 })
	part({ Parent = hub, Name = "BarreraS", Size = Vector3.new(520, 40, 2), Position = Vector3.new(0, 20, 258), Transparency = 1 })
	part({ Parent = hub, Name = "BarreraE", Size = Vector3.new(2, 40, 520), Position = Vector3.new(258, 20, 0), Transparency = 1 })
	part({ Parent = hub, Name = "BarreraO", Size = Vector3.new(2, 40, 520), Position = Vector3.new(-258, 20, 0), Transparency = 1 })

	-- portales (arco al norte)
	local xs = { -76, -38, 0, 38, 76 }
	for i, id in ipairs(Config.DungeonOrder) do
		local x = xs[i]
		local z = -118 - math.abs(x) * 0.12
		buildPortal(hub, id, CFrame.lookAt(Vector3.new(x, 0, z), Vector3.new(0, 0, 0)))
	end

	-- Altar de Evolución (este)
	local altar = Instance.new("Model")
	altar.Name = "AltarEvolucion"
	altar.Parent = hub
	part({ Parent = altar, Size = Vector3.new(10, 2, 10), Position = Vector3.new(55, 1, 5), Material = Enum.Material.Slate, Color = Color3.fromRGB(40, 35, 50) })
	part({ Parent = altar, Size = Vector3.new(6, 3, 6), Position = Vector3.new(55, 3.5, 5), Material = Enum.Material.Slate, Color = Color3.fromRGB(55, 45, 70) })
	local orb = part({ Parent = altar, Name = "Orbe", Shape = Enum.PartType.Ball, Size = Vector3.new(3.5, 3.5, 3.5), Position = Vector3.new(55, 8, 5),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(255, 80, 200), CanCollide = false })
	addLight(orb, Color3.fromRGB(255, 80, 200), 24, 3)
	TweenService:Create(orb, TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Position = Vector3.new(55, 9.5, 5) }):Play()
	label(orb, "Altar de Evolución", Color3.fromRGB(255, 120, 220), 3.5, 240)
	local altarPrompt = Instance.new("ProximityPrompt")
	altarPrompt.ActionText = "Evolucionar poderes"
	altarPrompt.ObjectText = "Altar"
	altarPrompt.MaxActivationDistance = 14
	altarPrompt.RequiresLineOfSight = false
	altarPrompt:SetAttribute("Kind", "Altar")
	altarPrompt.Parent = orb
	WorldBuilder.AltarPrompt = altarPrompt

	-- Tienda (oeste)
	local shop = Instance.new("Model")
	shop.Name = "Tienda"
	shop.Parent = hub
	part({ Parent = shop, Size = Vector3.new(12, 4, 6), Position = Vector3.new(-55, 2, 5), Material = Enum.Material.WoodPlanks, Color = Color3.fromRGB(100, 70, 50) })
	part({ Parent = shop, Size = Vector3.new(0.6, 10, 0.6), Position = Vector3.new(-60.5, 5, 7.5), Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 40, 30) })
	part({ Parent = shop, Size = Vector3.new(0.6, 10, 0.6), Position = Vector3.new(-49.5, 5, 7.5), Material = Enum.Material.Wood, Color = Color3.fromRGB(60, 40, 30) })
	local awning = part({ Parent = shop, Size = Vector3.new(14, 0.6, 8), Position = Vector3.new(-55, 10, 5), Material = Enum.Material.Fabric, Color = Color3.fromRGB(120, 40, 160) })
	local gem = part({ Parent = shop, Name = "Gema", Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = Vector3.new(-55, 5.5, 5),
		Material = Enum.Material.Neon, Color = Color3.fromRGB(0, 220, 255), CanCollide = false })
	addLight(gem, Color3.fromRGB(0, 220, 255), 16, 2)
	label(awning, "Tienda de Gemas", Color3.fromRGB(0, 220, 255), 3, 220)
	local shopPrompt = Instance.new("ProximityPrompt")
	shopPrompt.ActionText = "Abrir tienda"
	shopPrompt.ObjectText = "Tienda"
	shopPrompt.MaxActivationDistance = 12
	shopPrompt.RequiresLineOfSight = false
	shopPrompt:SetAttribute("Kind", "Shop")
	shopPrompt.Parent = gem
	WorldBuilder.ShopPrompt = shopPrompt

	-- NPCs
	local _, lyraPrompt = WorldBuilder.BuildNPC(hub, "Lyra", CFrame.lookAt(Vector3.new(-18, 0, 12), Vector3.new(0, 0, 25)), Color3.fromRGB(80, 170, 255), "La Mentora (Rango C)")
	local _, kaelPrompt = WorldBuilder.BuildNPC(hub, "Kael", CFrame.lookAt(Vector3.new(22, 0, -38), Vector3.new(0, 0, 0)), Color3.fromRGB(220, 40, 60), "Cazador Despierto")
	WorldBuilder.LyraPrompt = lyraPrompt
	WorldBuilder.KaelPrompt = kaelPrompt

	-- Interactuar con T (Q/E/R/F quedan libres para los poderes)
	for _, d in ipairs(hub:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			d.KeyboardKeyCode = Enum.KeyCode.T
		end
	end

	return hub
end

---------------------------------------------------------------------
-- ARENAS DE MAZMORRA
---------------------------------------------------------------------
local SIZE = 140

function WorldBuilder.BuildArena(slot, dungeonId)
	local d = Config.Dungeons[dungeonId]
	local origin = Vector3.new(4000 + slot * 600, 0, 0)
	local m = Instance.new("Model")
	m.Name = "Mazmorra_" .. dungeonId .. "_" .. slot

	part({ Parent = m, Name = "Piso", Size = Vector3.new(SIZE, 4, SIZE), Position = origin + Vector3.new(0, -2, 0),
		Material = Enum.Material.Slate, Color = d.Floor })
	-- muros
	local wallColor = d.Floor:Lerp(Color3.new(0, 0, 0), 0.4)
	local half = SIZE / 2
	part({ Parent = m, Size = Vector3.new(SIZE, 30, 4), Position = origin + Vector3.new(0, 15, -half), Material = Enum.Material.Rock, Color = wallColor })
	part({ Parent = m, Size = Vector3.new(SIZE, 30, 4), Position = origin + Vector3.new(0, 15, half), Material = Enum.Material.Rock, Color = wallColor })
	part({ Parent = m, Size = Vector3.new(4, 30, SIZE), Position = origin + Vector3.new(-half, 15, 0), Material = Enum.Material.Rock, Color = wallColor })
	part({ Parent = m, Size = Vector3.new(4, 30, SIZE), Position = origin + Vector3.new(half, 15, 0), Material = Enum.Material.Rock, Color = wallColor })
	part({ Parent = m, Name = "Techo", Size = Vector3.new(SIZE, 2, SIZE), Position = origin + Vector3.new(0, 31, 0), Material = Enum.Material.Rock, Color = wallColor, Transparency = 0.6 })

	-- runas en el piso
	local ring = part({ Parent = m, Name = "Runa", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 40, 40),
		CFrame = CFrame.new(origin + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Material = Enum.Material.Neon, Color = d.Accent, Transparency = 0.75, CanCollide = false })
	addLight(ring, d.Accent, 40, 1.5)

	-- pilares con braseros
	for _, off in ipairs({ Vector3.new(-40, 0, -40), Vector3.new(40, 0, -40), Vector3.new(-40, 0, 40), Vector3.new(40, 0, 40) }) do
		part({ Parent = m, Size = Vector3.new(5, 22, 5), Position = origin + off + Vector3.new(0, 11, 0), Material = Enum.Material.Rock, Color = wallColor })
		local flame = part({ Parent = m, Size = Vector3.new(3, 1.5, 3), Position = origin + off + Vector3.new(0, 22.8, 0), Material = Enum.Material.Neon, Color = d.Accent, CanCollide = false })
		addLight(flame, d.Accent, 40, 3)
		local f = Instance.new("Fire")
		f.Color = d.Accent
		f.SecondaryColor = Color3.new(0, 0, 0)
		f.Size = 5
		f.Parent = flame
	end

	m.Parent = workspace
	return {
		Model = m,
		Origin = origin,
		SpawnCFrame = CFrame.new(origin + Vector3.new(0, 4, half - 14), origin + Vector3.new(0, 4, 0)),
		Half = half - 10,
	}
end

return WorldBuilder
