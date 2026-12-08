-- Abyss Surge :: EnemyFactory
-- Crea enemigos y jefes hechos de partes (sin assets externos).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("AbyssShared"):WaitForChild("Config"))

local EnemyFactory = {}

local function weld(a, b)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

local function bodyPart(model, root, name, size, offset, color, material, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = root.CFrame * offset
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.CanCollide = false
	p.Massless = true
	p.Anchored = false
	p.Parent = model
	weld(root, p)
	return p
end

local function healthBar(model, head, def, isBoss)
	local bb = Instance.new("BillboardGui")
	bb.Name = "HPBar"
	bb.Size = UDim2.new(0, isBoss and 0 or 110, 0, isBoss and 0 or 26)
	bb.StudsOffset = Vector3.new(0, 2.2 * (def.Size or 1), 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 90
	bb.Enabled = not isBoss -- los jefes usan la barra grande en la UI
	bb.Parent = head
	local nameL = Instance.new("TextLabel")
	nameL.Size = UDim2.new(1, 0, 0.5, 0)
	nameL.BackgroundTransparency = 1
	nameL.Text = def.Name
	nameL.TextColor3 = Color3.new(1, 1, 1)
	nameL.TextStrokeTransparency = 0.4
	nameL.Font = Enum.Font.GothamBold
	nameL.TextScaled = true
	nameL.Parent = bb
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0.4, 0)
	back.Position = UDim2.new(0, 0, 0.55, 0)
	back.BackgroundColor3 = Color3.fromRGB(20, 0, 10)
	back.BorderSizePixel = 0
	back.Parent = bb
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(220, 40, 60)
	fill.BorderSizePixel = 0
	fill.Parent = back
	return fill
end

-- typeId: clave en Config.Enemies. level: multiplicador de dificultad.
function EnemyFactory.Create(typeId, diffMult, position, parent)
	local def = Config.Enemies[typeId]
	local s = def.Size or 1
	local model = Instance.new("Model")
	model.Name = typeId

	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * s
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = CFrame.new(position + Vector3.new(0, 3 * s, 0))
	root.Parent = model
	model.PrimaryPart = root

	local mat = def.Ghost and Enum.Material.Neon or Enum.Material.SmoothPlastic
	local transp = def.Ghost and 0.45 or 0
	local torso = bodyPart(model, root, "Torso", Vector3.new(2, 2, 1.2) * s, CFrame.new(0, 0, 0), def.Color, mat, transp)
	local head = bodyPart(model, root, "Head", Vector3.new(1.4, 1.4, 1.4) * s, CFrame.new(0, 1.8 * s, 0), def.Color:Lerp(Color3.new(0, 0, 0), 0.25), mat, transp)
	bodyPart(model, root, "EyeL", Vector3.new(0.3, 0.3, 0.1) * s, CFrame.new(-0.3 * s, 1.9 * s, -0.71 * s), def.Eye, Enum.Material.Neon)
	bodyPart(model, root, "EyeR", Vector3.new(0.3, 0.3, 0.1) * s, CFrame.new(0.3 * s, 1.9 * s, -0.71 * s), def.Eye, Enum.Material.Neon)
	bodyPart(model, root, "ArmL", Vector3.new(0.8, 2, 0.8) * s, CFrame.new(-1.45 * s, -0.1 * s, 0), def.Color, mat, transp)
	bodyPart(model, root, "ArmR", Vector3.new(0.8, 2, 0.8) * s, CFrame.new(1.45 * s, -0.1 * s, 0), def.Color, mat, transp)
	if not def.Ghost then
		bodyPart(model, root, "LegL", Vector3.new(0.8, 1.9, 0.8) * s, CFrame.new(-0.5 * s, -1.95 * s, 0), def.Color:Lerp(Color3.new(0, 0, 0), 0.4))
		bodyPart(model, root, "LegR", Vector3.new(0.8, 1.9, 0.8) * s, CFrame.new(0.5 * s, -1.95 * s, 0), def.Color:Lerp(Color3.new(0, 0, 0), 0.4))
	end
	if def.Boss then
		-- corona / cuernos y aura
		bodyPart(model, root, "HornL", Vector3.new(0.3, 1.2, 0.3) * s, CFrame.new(-0.5 * s, 2.9 * s, 0) * CFrame.Angles(0, 0, math.rad(20)), def.Eye, Enum.Material.Neon)
		bodyPart(model, root, "HornR", Vector3.new(0.3, 1.2, 0.3) * s, CFrame.new(0.5 * s, 2.9 * s, 0) * CFrame.Angles(0, 0, math.rad(-20)), def.Eye, Enum.Material.Neon)
		local light = Instance.new("PointLight")
		light.Color = def.Eye
		light.Range = 20
		light.Brightness = 3
		light.Parent = torso
		local pe = Instance.new("ParticleEmitter")
		pe.Color = ColorSequence.new(def.Eye, Color3.new(0, 0, 0))
		pe.LightEmission = 0.7
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0) })
		pe.Rate = 30
		pe.Lifetime = NumberRange.new(0.6, 1.2)
		pe.Speed = NumberRange.new(2, 5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Parent = torso
	end

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2 * s
	hum.MaxHealth = math.floor(def.HP * diffMult)
	hum.Health = hum.MaxHealth
	hum.WalkSpeed = def.Speed
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	hum.Parent = model

	model:SetAttribute("Enemy", true)
	model:SetAttribute("TypeId", typeId)
	model:SetAttribute("ATK", def.ATK * diffMult)
	model:SetAttribute("DEF", def.DEF * diffMult)
	model:SetAttribute("Boss", def.Boss == true)

	local fill = healthBar(model, head, def, def.Boss)
	hum.HealthChanged:Connect(function(h)
		fill.Size = UDim2.new(math.clamp(h / hum.MaxHealth, 0, 1), 0, 1, 0)
	end)

	model.Parent = parent
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	return model, hum, def
end

return EnemyFactory
