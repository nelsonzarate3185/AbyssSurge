-- Abyss Surge :: Effects — efectos visuales locales (no afectan la lógica)

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Effects = {}

local folder = workspace:FindFirstChild("FX_Local")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "FX_Local"
	folder.Parent = workspace
end

local function fxPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = folder
	return p
end

local function fade(p, t, goal)
	goal = goal or {}
	goal.Transparency = 1
	TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
	Debris:AddItem(p, t + 0.05)
end

local function ground(pos)
	return Vector3.new(pos.X, pos.Y - 2.6, pos.Z)
end

function Effects.Popup(pos, amount, kind)
	local anchor = fxPart({ Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1, Position = pos })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 120, 0, 44)
	bb.AlwaysOnTop = true
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, 0, 1, 0)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextStrokeTransparency = 0.2
	if kind == "crit" then
		t.Text = tostring(amount) .. "!"
		t.TextColor3 = Color3.fromRGB(255, 220, 40)
		bb.Size = UDim2.new(0, 160, 0, 58)
	elseif kind == "taken" then
		t.Text = "-" .. tostring(amount)
		t.TextColor3 = Color3.fromRGB(255, 60, 70)
	elseif kind == "dodge" then
		t.Text = "ESQUIVADO"
		t.TextColor3 = Color3.fromRGB(120, 255, 255)
	elseif kind == "exp" then
		t.Text = "+" .. tostring(amount) .. " EXP"
		t.TextColor3 = Color3.fromRGB(190, 120, 255)
	else
		t.Text = tostring(amount)
		t.TextColor3 = Color3.new(1, 1, 1)
	end
	t.Parent = bb
	local rnd = Vector3.new(math.random(-10, 10) / 10, 0, math.random(-10, 10) / 10)
	TweenService:Create(anchor, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos + Vector3.new(0, 4, 0) + rnd }):Play()
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anchor, 1)
end

function Effects.Slash(data)
	local look = data.Look
	local r = data.Range or 8
	local base = CFrame.lookAt(data.Pos, data.Pos + look)
	for i = -2, 2 do
		local ang = math.rad(i * 22)
		local cf = base * CFrame.Angles(0, ang, 0) * CFrame.new(0, 0, -r * 0.55)
		local p = fxPart({ Size = Vector3.new(0.4, 0.4, r * 0.9), CFrame = cf, Color = data.Color, Transparency = 0.15 })
		fade(p, 0.25, { Size = Vector3.new(0.1, 0.1, r) })
	end
end

function Effects.Nova(data)
	local r = data.Range or 10
	local p = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 2, 2), Color = data.Color, Transparency = 0.2,
		CFrame = CFrame.new(ground(data.Pos)) * CFrame.Angles(0, 0, math.rad(90)) })
	fade(p, 0.45, { Size = Vector3.new(0.4, r * 2, r * 2) })
	local s = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Color = data.Color, Transparency = 0.4, Position = data.Pos })
	fade(s, 0.35, { Size = Vector3.new(r, r, r) })
end

function Effects.Beam(data)
	local len = data.Range or 30
	local cf = CFrame.lookAt(data.Pos, data.Pos + data.Look) * CFrame.new(0, 0, -len / 2)
	local p = fxPart({ Size = Vector3.new(1.4, 1.4, len), CFrame = cf, Color = data.Color, Transparency = 0.1 })
	fade(p, 0.35, { Size = Vector3.new(0.2, 0.2, len) })
	local tip = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(3, 3, 3), Color = data.Color, Transparency = 0.2,
		Position = data.Pos + data.Look * len })
	fade(tip, 0.4, { Size = Vector3.new(8, 8, 8) })
end

function Effects.Dash(data)
	local len = data.Range or 20
	local cf = CFrame.lookAt(data.Pos, data.Pos + data.Look) * CFrame.new(0, 0, -len / 2)
	local p = fxPart({ Size = Vector3.new(4, 4, len), CFrame = cf, Color = data.Color, Transparency = 0.6 })
	fade(p, 0.4, { Size = Vector3.new(0.5, 0.5, len) })
end

function Effects.Sphere(data)
	local s = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(4, 4, 4), Color = data.Color, Transparency = 0.5,
		Material = Enum.Material.ForceField, Position = data.Pos })
	fade(s, 0.8, { Size = Vector3.new(12, 12, 12) })
end

function Effects.Telegraph(data)
	local r = data.Range
	local t = data.Time or 1.2
	local cf = CFrame.new(ground(data.Pos) + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local outer = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, r * 2, r * 2), CFrame = cf,
		Color = Color3.fromRGB(255, 30, 30), Transparency = 0.7 })
	local inner = fxPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, 0.5, 0.5), CFrame = cf,
		Color = Color3.fromRGB(255, 60, 30), Transparency = 0.45 })
	TweenService:Create(inner, TweenInfo.new(t, Enum.EasingStyle.Linear), { Size = Vector3.new(0.25, r * 2, r * 2) }):Play()
	Debris:AddItem(outer, t)
	Debris:AddItem(inner, t)
end

function Effects.Windup(data)
	local s = fxPart({ Shape = Enum.PartType.Ball, Size = Vector3.new(1.5, 1.5, 1.5), Color = data.Color or Color3.new(1, 0, 0),
		Transparency = 0.3, Position = data.Pos + Vector3.new(0, 2, 0) })
	fade(s, 0.35, { Size = Vector3.new(4, 4, 4) })
end

function Effects.Play(kind, data)
	if kind == "slash" then
		Effects.Slash(data)
	elseif kind == "nova" then
		Effects.Nova(data)
	elseif kind == "beam" then
		Effects.Beam(data)
	elseif kind == "dash" then
		Effects.Dash(data)
	elseif kind == "shield" or kind == "heal" or kind == "buff" then
		Effects.Sphere(data)
	elseif kind == "telegraph" then
		Effects.Telegraph(data)
	elseif kind == "enemyWindup" then
		Effects.Windup(data)
	end
end

return Effects
