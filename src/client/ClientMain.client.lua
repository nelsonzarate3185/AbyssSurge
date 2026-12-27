-- Abyss Surge :: Cliente
-- HUD, menús, controles (PC + móvil), cámara isométrica y efectos.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera

local Shared = ReplicatedStorage:WaitForChild("AbyssShared")
local Config = require(Shared:WaitForChild("Config"))
local MonetizationConfig = require(Shared:WaitForChild("MonetizationConfig"))
local Net = Shared:WaitForChild("Net")

local UIKit = require(script.Parent:WaitForChild("UIKit"))
local Effects = require(script.Parent:WaitForChild("Effects"))
local C = UIKit.Colors

local State = nil
local inDungeon = false
local cooldownEnds = {}
local cooldownDur = {}
local isoCamera = true
local isoZoom = 1
local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local SPEAKER_COLORS = {
	Lyra = Color3.fromRGB(90, 180, 255),
	Kael = Color3.fromRGB(255, 70, 90),
	Vex = Color3.fromRGB(190, 110, 255),
	Vor = Color3.fromRGB(255, 30, 50),
}

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

---------------------------------------------------------------------
-- ScreenGui raíz
---------------------------------------------------------------------
local screen = UIKit.new("ScreenGui", {
	Name = "AbyssUI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

local function fmt(n)
	n = math.floor(n or 0)
	if n >= 1000000 then return string.format("%.1fM", n / 1000000) end
	if n >= 10000 then return string.format("%.1fk", n / 1000) end
	return tostring(n)
end

---------------------------------------------------------------------
-- HUD: rango, clase, EXP, vida
---------------------------------------------------------------------
local statusPanel = UIKit.panel({ Parent = screen, Size = UDim2.new(0, 310, 0, 104), Position = UDim2.new(0, 12, 0, 12), Name = "Status" })
UIKit.gradient(statusPanel, Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 150, 210), 90)
local rankBox = UIKit.new("Frame", { Parent = statusPanel, Size = UDim2.new(0, 78, 0, 78), Position = UDim2.new(0, 12, 0, 13),
	BackgroundColor3 = C.Panel2, BorderSizePixel = 0 })
UIKit.corner(rankBox, 12)
local rankStroke = UIKit.stroke(rankBox, C.Muted, 3, 0)
local rankLabel = UIKit.label({ Parent = rankBox, Text = "E", Size = UDim2.new(1, 0, 0.75, 0), Font = Enum.Font.GothamBlack,
	Scaled = true, XAlign = Enum.TextXAlignment.Center, Stroke = true })
UIKit.label({ Parent = rankBox, Text = "RANGO", Size = UDim2.new(1, 0, 0.25, 0), Position = UDim2.new(0, 0, 0.75, 0),
	TextSize = 11, XAlign = Enum.TextXAlignment.Center, Color = C.Muted })
local classLabel = UIKit.label({ Parent = statusPanel, Text = "Sin clase", Size = UDim2.new(1, -110, 0, 22), Position = UDim2.new(0, 100, 0, 10),
	TextSize = 18, Font = Enum.Font.GothamBlack })
local _, hpFill, hpText = UIKit.bar({ Parent = statusPanel, Size = UDim2.new(1, -112, 0, 20), Position = UDim2.new(0, 100, 0, 40), Color = Color3.fromRGB(230, 50, 80) })
local _, expFill, expText = UIKit.bar({ Parent = statusPanel, Size = UDim2.new(1, -112, 0, 16), Position = UDim2.new(0, 100, 0, 68), Color = C.Accent, TextSize = 11 })

---------------------------------------------------------------------
-- HUD: monedas
---------------------------------------------------------------------
local currencyPanel = UIKit.panel({ Parent = screen, Size = UDim2.new(0, 470, 0, 44), Position = UDim2.new(1, -12, 0, 12),
	AnchorPoint = Vector2.new(1, 0), Name = "Currencies" })
UIKit.new("UIListLayout", { Parent = currencyPanel, FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Center, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
local function currency(order, icon, color)
	local f = UIKit.new("Frame", { Parent = currencyPanel, Size = UDim2.new(0, 104, 0, 32), BackgroundColor3 = C.Bg, BorderSizePixel = 0, LayoutOrder = order })
	UIKit.corner(f, 8)
	UIKit.label({ Parent = f, Text = icon, Size = UDim2.new(0, 30, 1, 0), Position = UDim2.new(0, 4, 0, 0), Color = color,
		TextSize = 18, Font = Enum.Font.GothamBlack, XAlign = Enum.TextXAlignment.Center })
	return UIKit.label({ Parent = f, Text = "0", Size = UDim2.new(1, -36, 1, 0), Position = UDim2.new(0, 34, 0, 0), Color = color, TextSize = 16 })
end
local goldLabel = currency(1, "●", C.Gold)
local essenceLabel = currency(2, "◆", C.Essence)
local crystalLabel = currency(3, "♦", C.Gem)
local energyLabel = currency(4, "⚡", C.Energy)
energyLabel.Size = UDim2.new(1, -60, 1, 0)
local energyPlus = UIKit.button({ Parent = energyLabel.Parent, Text = "+", Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(1, -28, 0.5, 0),
	AnchorPoint = Vector2.new(0, 0.5), Color = C.Good, TextSize = 18, Stroke = false })

---------------------------------------------------------------------
-- HUD: info de mazmorra + barra de jefe
---------------------------------------------------------------------
local dungeonBar = UIKit.panel({ Parent = screen, Size = UDim2.new(0, 380, 0, 40), Position = UDim2.new(0.5, 0, 0, 12),
	AnchorPoint = Vector2.new(0.5, 0), Visible = false, Name = "DungeonInfo" })
local dungeonLabel = UIKit.label({ Parent = dungeonBar, Text = "", Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 10, 0, 0),
	TextSize = 17, XAlign = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBlack })

local bossFrame = UIKit.new("Frame", { Parent = screen, Size = UDim2.new(0.5, 0, 0, 52), Position = UDim2.new(0.5, 0, 0, 60),
	AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, Visible = false })
local bossName = UIKit.label({ Parent = bossFrame, Text = "", Size = UDim2.new(1, 0, 0, 22), TextSize = 20, Font = Enum.Font.GothamBlack,
	XAlign = Enum.TextXAlignment.Center, Color = Color3.fromRGB(255, 90, 110), Stroke = true })
local _, bossFill, bossText = UIKit.bar({ Parent = bossFrame, Size = UDim2.new(1, 0, 0, 22), Position = UDim2.new(0, 0, 0, 26), Color = Color3.fromRGB(200, 20, 60) })

---------------------------------------------------------------------
-- Notificaciones y susurros de Vex
---------------------------------------------------------------------
local toast = UIKit.label({ Parent = screen, Text = "", Size = UDim2.new(0.6, 0, 0, 40), Position = UDim2.new(0.5, 0, 0.2, 0),
	AnchorPoint = Vector2.new(0.5, 0.5), TextSize = 26, Font = Enum.Font.GothamBlack, XAlign = Enum.TextXAlignment.Center, Stroke = true })
toast.TextTransparency = 1
toast.TextStrokeTransparency = 1
local toastToken = 0
local KIND_COLORS = { good = C.Good, bad = C.Bad, info = C.Text, floor = C.Accent2, boss = Color3.fromRGB(255, 60, 60) }

local function notify(text, kind)
	toastToken = toastToken + 1
	local my = toastToken
	toast.Text = text
	toast.TextColor3 = KIND_COLORS[kind] or C.Text
	toast.TextTransparency = 0
	toast.TextStrokeTransparency = 0.4
	toast.TextSize = (kind == "boss" or kind == "floor") and 38 or 26
	task.delay(2.6, function()
		if my == toastToken then
			TweenService:Create(toast, TweenInfo.new(0.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local vexLabel = UIKit.label({ Parent = screen, Text = "", Size = UDim2.new(0.7, 0, 0, 60), Position = UDim2.new(0.5, 0, 0.36, 0),
	AnchorPoint = Vector2.new(0.5, 0.5), TextSize = 26, Font = Enum.Font.Fantasy, XAlign = Enum.TextXAlignment.Center,
	Color = SPEAKER_COLORS.Vex, Stroke = true, Wrapped = true })
vexLabel.TextTransparency = 1
vexLabel.TextStrokeTransparency = 1

local function vexWhisper(text)
	vexLabel.Text = "Vex: «" .. text .. "»"
	vexLabel.TextTransparency = 1
	TweenService:Create(vexLabel, TweenInfo.new(1), { TextTransparency = 0, TextStrokeTransparency = 0.5 }):Play()
	task.delay(5, function()
		TweenService:Create(vexLabel, TweenInfo.new(1.5), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
end

---------------------------------------------------------------------
-- Diálogos
---------------------------------------------------------------------
local dialogueQueue = {}
local onDialogueDone = nil
local dialogueBox = UIKit.panel({ Parent = screen, Size = UDim2.new(0.56, 0, 0, 120), Position = UDim2.new(0.5, 0, 1, -24),
	AnchorPoint = Vector2.new(0.5, 1), Visible = false, Name = "Dialogue", ZIndex = 15 })
UIKit.new("UISizeConstraint", { Parent = dialogueBox, MinSize = Vector2.new(320, 120), MaxSize = Vector2.new(820, 160) })
local speakerLabel = UIKit.label({ Parent = dialogueBox, Text = "", Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0, 14, 0, 8),
	TextSize = 20, Font = Enum.Font.GothamBlack })
local lineLabel = UIKit.label({ Parent = dialogueBox, Text = "", Size = UDim2.new(1, -28, 1, -60), Position = UDim2.new(0, 14, 0, 36),
	TextSize = 18, Font = Enum.Font.Gotham, Wrapped = true, YAlign = Enum.TextYAlignment.Top })
UIKit.label({ Parent = dialogueBox, Text = "Tocá para continuar ▶", Size = UDim2.new(1, -20, 0, 18), Position = UDim2.new(0, 10, 1, -22),
	TextSize = 13, Color = C.Muted, XAlign = Enum.TextXAlignment.Right })
local dialogueClick = UIKit.new("TextButton", { Parent = dialogueBox, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "", ZIndex = 16 })

local function showNextLine()
	local entry = table.remove(dialogueQueue, 1)
	if not entry then
		dialogueBox.Visible = false
		if onDialogueDone then
			local cb = onDialogueDone
			onDialogueDone = nil
			cb()
		end
		return
	end
	dialogueBox.Visible = true
	speakerLabel.Text = entry.Speaker
	speakerLabel.TextColor3 = SPEAKER_COLORS[entry.Speaker] or C.Text
	-- efecto máquina de escribir
	lineLabel.Text = entry.Text
	lineLabel.MaxVisibleGraphemes = 0
	local total = utf8.len(entry.Text) or #entry.Text
	task.spawn(function()
		for i = 1, total do
			if lineLabel.Text ~= entry.Text then return end
			lineLabel.MaxVisibleGraphemes = i
			task.wait(0.018)
		end
		lineLabel.MaxVisibleGraphemes = -1
	end)
end

dialogueClick.MouseButton1Click:Connect(function()
	if lineLabel.MaxVisibleGraphemes ~= -1 then
		lineLabel.MaxVisibleGraphemes = -1
		return
	end
	showNextLine()
end)

local function queueDialogue(entries, done)
	for _, e in ipairs(entries) do
		table.insert(dialogueQueue, e)
	end
	if done then
		onDialogueDone = done
	end
	if not dialogueBox.Visible then
		showNextLine()
	end
end

---------------------------------------------------------------------
-- Botones de combate (PC y móvil)
---------------------------------------------------------------------
-- Tamaños del clúster de combate: compactos en móvil para no tapar la pantalla,
-- más grandes en PC donde el mouse necesita menos precisión de espacio.
local attackSize, dodgeSize, abilitySize, clusterGap
local btnTransparency = 0
if isTouch then
	attackSize, dodgeSize, abilitySize, clusterGap = 62, 40, 40, 4
	btnTransparency = 0.45
else
	attackSize, dodgeSize, abilitySize, clusterGap = 104, 74, 80, 10
end
local clusterW = attackSize + clusterGap + abilitySize * 2
local clusterH = math.max(attackSize + clusterGap + dodgeSize, abilitySize * 2 + clusterGap)

local combatFrame = UIKit.new("Frame", { Parent = screen, Size = UDim2.new(0, clusterW, 0, clusterH), Position = UDim2.new(1, -12, 1, isTouch and -120 or -12),
	AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, Name = "Combat" })

local function cooldownOverlay(btn)
	local ov = UIKit.new("Frame", { Parent = btn, Size = UDim2.new(1, 0, 0, 0), Position = UDim2.new(0, 0, 1, 0), AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 3, Name = "CD" })
	UIKit.corner(ov, 10)
	local t = UIKit.label({ Parent = btn, Text = "", Size = UDim2.new(1, 0, 1, 0), TextSize = 22, Font = Enum.Font.GothamBlack,
		XAlign = Enum.TextXAlignment.Center, Stroke = true, ZIndex = 4, Name = "CDText" })
	return ov, t
end

-- Ataque: esquina inferior derecha del clúster.
local attackBtn = UIKit.button({ Parent = combatFrame, Text = isTouch and "⚔" or "ATACAR", Size = UDim2.new(0, attackSize, 0, attackSize),
	Position = UDim2.new(1, 0, 1, 0), AnchorPoint = Vector2.new(1, 1), Color = Color3.fromRGB(120, 30, 200),
	Transparency = btnTransparency, TextSize = 18, Scaled = isTouch, Radius = attackSize / 2 })
local attackOv, attackCdText = cooldownOverlay(attackBtn)

-- Esquivar: justo arriba del ataque, centrado sobre él (en vez de al costado).
local dodgeX = -(attackSize - dodgeSize) / 2
local dodgeY = -(attackSize + clusterGap)
local dodgeBtn = UIKit.button({ Parent = combatFrame, Text = isTouch and "↺" or "ESQUIVAR\n[Shift]", Size = UDim2.new(0, dodgeSize, 0, dodgeSize),
	Position = UDim2.new(1, dodgeX, 1, dodgeY), AnchorPoint = Vector2.new(1, 1), Color = Color3.fromRGB(0, 150, 170),
	Transparency = btnTransparency, TextSize = 12, Scaled = isTouch, Radius = dodgeSize / 2 })
local dodgeOv, dodgeCdText = cooldownOverlay(dodgeBtn)

-- Habilidades Q/E/R/F: grilla 2x2 pegada a la izquierda del ataque, no una tira
-- horizontal larga — agrupa todo en un bloque cuadrado en vez de una franja ancha.
local abilityButtons = {}
local SLOTS = { "Q", "E", "R", "F" }
local abilityCol = { 0, 1, 0, 1 } -- 0 = pegado al ataque, 1 = una celda más a la izquierda
local abilityRow = { 0, 0, 1, 1 } -- 0 = fila de abajo, 1 = fila de arriba
for i, slot in ipairs(SLOTS) do
	local col, row = abilityCol[i], abilityRow[i]
	local x = -(attackSize + clusterGap) - col * (abilitySize + clusterGap)
	local y = -row * (abilitySize + clusterGap)
	local btn = UIKit.button({ Parent = combatFrame, Text = "", Size = UDim2.new(0, abilitySize, 0, abilitySize),
		Position = UDim2.new(1, x, 1, y), AnchorPoint = Vector2.new(1, 1), Color = C.Panel2, Transparency = btnTransparency })
	local key = UIKit.label({ Parent = btn, Text = slot, Size = UDim2.new(0, isTouch and 14 or 20, 0, isTouch and 14 or 20),
		Position = UDim2.new(0, 2, 0, 1), TextSize = isTouch and 11 or 14,
		Font = Enum.Font.GothamBlack, Color = C.Gold, Stroke = true, ZIndex = 2 })
	-- En touch el nombre de la habilidad se oculta: el círculo es muy chico para
	-- texto largo legible; alcanza con la letra (Q/E/R/F) y el ícono del tier.
	local nameL = UIKit.label({ Parent = btn, Text = "", Size = UDim2.new(1, -6, 0, abilitySize * 0.42), Position = UDim2.new(0, 3, 0.5, -abilitySize * 0.12),
		TextSize = 11, Wrapped = true, XAlign = Enum.TextXAlignment.Center, Stroke = true, ZIndex = 2, Visible = not isTouch })
	local tierL = UIKit.label({ Parent = btn, Text = "", Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -16), TextSize = isTouch and 10 or 12,
		XAlign = Enum.TextXAlignment.Center, Color = C.Gold, ZIndex = 2 })
	local ov, cdt = cooldownOverlay(btn)
	abilityButtons[slot] = { Button = btn, Key = key, Name = nameL, Tier = tierL, Overlay = ov, CDText = cdt }
end

---------------------------------------------------------------------
-- Menú lateral
---------------------------------------------------------------------
local sideMenu = UIKit.new("Frame", { Parent = screen, Size = UDim2.new(0, 120, 0, 190), Position = UDim2.new(0, 12, 0.32, 0),
	BackgroundTransparency = 1, Name = "SideMenu" })
UIKit.new("UIListLayout", { Parent = sideMenu, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
local classBtn = UIKit.button({ Parent = sideMenu, Text = "Clase", Size = UDim2.new(1, 0, 0, 40), Color = C.Panel2 })
classBtn.LayoutOrder = 1
local camBtn = UIKit.button({ Parent = sideMenu, Text = "Cámara: Iso", Size = UDim2.new(1, 0, 0, 40), Color = C.Panel2, TextSize = 14 })
camBtn.LayoutOrder = 2
local helpBtn = UIKit.button({ Parent = sideMenu, Text = "Controles", Size = UDim2.new(1, 0, 0, 40), Color = C.Panel2, TextSize = 14 })
helpBtn.LayoutOrder = 3
local leaveBtn = UIKit.button({ Parent = sideMenu, Text = "Abandonar", Size = UDim2.new(1, 0, 0, 40), Color = C.Bad, TextSize = 14 })
leaveBtn.LayoutOrder = 4
leaveBtn.Visible = false

---------------------------------------------------------------------
-- MODAL: selección de clase
---------------------------------------------------------------------
local classModal, classContent = UIKit.modal(screen, "Elegí tu clase de Cazador", 860, 470)
local classGrid = UIKit.new("Frame", { Parent = classContent, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 })
UIKit.new("UIGridLayout", { Parent = classGrid, CellSize = UDim2.new(0.25, -9, 1, 0), CellPadding = UDim2.new(0, 12, 0, 0),
	SortOrder = Enum.SortOrder.LayoutOrder })
for i, classId in ipairs(Config.ClassOrder) do
	local cls = Config.Classes[classId]
	local card = UIKit.new("Frame", { Parent = classGrid, BackgroundColor3 = C.Bg, BorderSizePixel = 0, LayoutOrder = i })
	UIKit.corner(card, 12)
	UIKit.stroke(card, cls.Color, 2.5, 0.1)
	UIKit.gradient(card, Color3.fromRGB(255, 255, 255), cls.Color:Lerp(Color3.new(1, 1, 1), 0.3), 0)
	UIKit.padding(card, 10)
	UIKit.label({ Parent = card, Text = cls.Name, Size = UDim2.new(1, 0, 0, 28), TextSize = 20, Font = Enum.Font.GothamBlack,
		Color = cls.Color:Lerp(Color3.new(1, 1, 1), 0.35), Scaled = true })
	UIKit.label({ Parent = card, Text = cls.Desc, Size = UDim2.new(1, 0, 0, 40), Position = UDim2.new(0, 0, 0, 32), TextSize = 13,
		Wrapped = true, Font = Enum.Font.Gotham, Color = C.Muted, YAlign = Enum.TextYAlignment.Top })
	local statsText = string.format("HP  %d\nATK %d\nDEF %d\nVEL %d", cls.HP, cls.ATK, cls.DEF, cls.VEL)
	UIKit.label({ Parent = card, Text = statsText, Size = UDim2.new(1, 0, 0, 84), Position = UDim2.new(0, 0, 0, 78), TextSize = 16,
		Font = Enum.Font.Code, YAlign = Enum.TextYAlignment.Top })
	local abil = {}
	for _, slot in ipairs(SLOTS) do
		table.insert(abil, slot .. ": " .. Config.GetAbilityName(cls.Abilities[slot], 1))
	end
	UIKit.label({ Parent = card, Text = table.concat(abil, "\n"), Size = UDim2.new(1, 0, 0, 96), Position = UDim2.new(0, 0, 0, 166),
		TextSize = 13, Wrapped = true, Font = Enum.Font.GothamMedium, YAlign = Enum.TextYAlignment.Top })
	local choose = UIKit.button({ Parent = card, Text = "ELEGIR", Size = UDim2.new(1, 0, 0, 42), Position = UDim2.new(0, 0, 1, -42),
		Color = cls.Color, TextSize = 18 })
	choose.MouseButton1Click:Connect(function()
		Net:FireServer("ChooseClass", classId)
		classModal.Visible = false
	end)
end

---------------------------------------------------------------------
-- MODAL: mazmorra
---------------------------------------------------------------------
local dungeonModal, dungeonContent, dungeonTitle = UIKit.modal(screen, "Mazmorra", 560, 420)
local selectedDiff = "Normal"
local currentDungeon = nil

local function renderDungeon()
	UIKit.clear(dungeonContent)
	local id = currentDungeon
	local d = Config.Dungeons[id]
	if not d or not State then return end
	dungeonTitle.Text = d.Name
	local req = Config.Ranks[d.MinRank]
	local ok = State.RankIndex >= d.MinRank
	UIKit.label({ Parent = dungeonContent, Text = d.Act .. "  •  3 pisos + 1 jefe  •  Jefe: " .. Config.Enemies[d.Boss].Name,
		Size = UDim2.new(1, 0, 0, 22), TextSize = 15, Color = d.Accent })
	UIKit.label({ Parent = dungeonContent, Text = "Requisito: Rango " .. req.Name .. (ok and "  ✓" or "  ✗ (bloqueado)"),
		Position = UDim2.new(0, 0, 0, 28), Size = UDim2.new(1, 0, 0, 22), TextSize = 15, Color = ok and C.Good or C.Bad })
	local first = State.Cleared and State.Cleared[id]
	UIKit.label({ Parent = dungeonContent, Text = string.format("Recompensa base: %d EXP  •  %d oro  •  %d esencia%s",
		d.Exp, d.Gold, d.Essence, first and "" or "  (+50% primera vez)"), Position = UDim2.new(0, 0, 0, 54),
		Size = UDim2.new(1, 0, 0, 22), TextSize = 14, Color = C.Muted, Wrapped = true })

	UIKit.label({ Parent = dungeonContent, Text = "Dificultad", Position = UDim2.new(0, 0, 0, 92), Size = UDim2.new(1, 0, 0, 22), TextSize = 16 })
	for i, diff in ipairs(Config.Difficulties) do
		local sel = selectedDiff == diff.Id
		local b = UIKit.button({ Parent = dungeonContent, Text = diff.Name .. "\nx" .. diff.Reward .. " premios",
			Size = UDim2.new(0.31, 0, 0, 58), Position = UDim2.new((i - 1) * 0.345, 0, 0, 120),
			Color = sel and diff.Color or C.Panel2, TextSize = 15 })
		b.MouseButton1Click:Connect(function()
			selectedDiff = diff.Id
			renderDungeon()
		end)
	end
	UIKit.label({ Parent = dungeonContent, Text = "Costo: " .. Config.EnergyCost .. " ⚡   (tenés " .. State.Energy .. ")",
		Position = UDim2.new(0, 0, 0, 196), Size = UDim2.new(1, 0, 0, 22), TextSize = 16, Color = C.Energy })
	UIKit.label({ Parent = dungeonContent, Text = "Tip: los jefes marcan un círculo rojo antes de golpear. ¡Esquivá con Shift!",
		Position = UDim2.new(0, 0, 0, 222), Size = UDim2.new(1, 0, 0, 40), TextSize = 13, Color = C.Muted, Wrapped = true })
	local enter = UIKit.button({ Parent = dungeonContent, Text = ok and "ENTRAR" or "BLOQUEADO", Size = UDim2.new(1, 0, 0, 54),
		Position = UDim2.new(0, 0, 1, -56), Color = ok and C.Accent or Color3.fromRGB(70, 60, 80), TextSize = 22 })
	enter.MouseButton1Click:Connect(function()
		if not ok then return end
		Net:FireServer("EnterDungeon", id, selectedDiff)
		dungeonModal.Visible = false
	end)
end

---------------------------------------------------------------------
-- MODAL: altar de evolución
---------------------------------------------------------------------
local altarModal, altarContent = UIKit.modal(screen, "Altar de Evolución", 640, 460)

local function renderAltar()
	UIKit.clear(altarContent)
	if not State or not State.Class then
		UIKit.label({ Parent = altarContent, Text = "Elegí una clase primero.", TextSize = 18 })
		return
	end
	local cls = Config.Classes[State.Class]
	UIKit.label({ Parent = altarContent, Text = string.format("Tenés  ● %s oro   ◆ %s esencia", fmt(State.Gold), fmt(State.Essence)),
		Size = UDim2.new(1, 0, 0, 22), TextSize = 16, Color = C.Gold })
	for i, slot in ipairs(SLOTS) do
		local abilityId = cls.Abilities[slot]
		local a = Config.Abilities[abilityId]
		local tier = State.AbilityLevels[slot] or 1
		local row = UIKit.new("Frame", { Parent = altarContent, Size = UDim2.new(1, 0, 0, 80), Position = UDim2.new(0, 0, 0, 30 + (i - 1) * 88),
			BackgroundColor3 = C.Bg, BorderSizePixel = 0 })
		UIKit.corner(row, 10)
		UIKit.stroke(row, a.Color, 1.5, 0.3)
		UIKit.label({ Parent = row, Text = "[" .. slot .. "] " .. Config.GetAbilityName(abilityId, tier) .. "  " .. string.rep("★", tier) .. string.rep("☆", Config.MaxTier - tier),
			Size = UDim2.new(0.68, 0, 0, 26), Position = UDim2.new(0, 10, 0, 6), TextSize = 17, Font = Enum.Font.GothamBlack, Color = a.Color:Lerp(Color3.new(1, 1, 1), 0.4) })
		local info
		if tier >= Config.MaxTier then
			info = "Evolución máxima alcanzada."
		else
			local nt = tier + 1
			local cost = Config.UpgradeCost[nt]
			info = string.format("→ %s  |  ● %d  ◆ %d  |  Rango %s+", Config.GetAbilityName(abilityId, nt), cost.Gold, cost.Essence,
				Config.Ranks[Config.TierRankReq[nt]].Name)
		end
		UIKit.label({ Parent = row, Text = info, Size = UDim2.new(0.68, 0, 0, 40), Position = UDim2.new(0, 10, 0, 34), TextSize = 13,
			Wrapped = true, Color = C.Muted, YAlign = Enum.TextYAlignment.Top })
		if tier < Config.MaxTier then
			local b = UIKit.button({ Parent = row, Text = "EVOLUCIONAR", Size = UDim2.new(0.28, 0, 0, 50), Position = UDim2.new(1, -10, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5), Color = a.Color, TextSize = 14 })
			b.MouseButton1Click:Connect(function()
				Net:FireServer("Upgrade", slot)
			end)
		end
	end
end

---------------------------------------------------------------------
-- MODAL: tienda
---------------------------------------------------------------------
local shopModal, shopContent = UIKit.modal(screen, "Tienda", 680, 560)

local shopScroll = UIKit.new("ScrollingFrame", {
	Parent = shopContent, Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 6, ScrollBarImageColor3 = C.Accent, CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticCanvasSize.Y, Name = "Scroll",
})
UIKit.new("UIListLayout", { Parent = shopScroll, FillDirection = Enum.FillDirection.Vertical,
	Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder })

local function shopSection(order, text)
	UIKit.label({ Parent = shopScroll, Text = text, Size = UDim2.new(1, 0, 0, 22), TextSize = 15,
		Font = Enum.Font.GothamBlack, Color = C.Accent2, LayoutOrder = order })
end

-- Fila horizontal de N botones iguales, devuelve la fila (Frame) para conectar clicks
local function shopRow(order, height, items, buttonColor, onClick)
	local row = UIKit.new("Frame", { Parent = shopScroll, Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1, LayoutOrder = order })
	local n = #items
	for i, item in ipairs(items) do
		local b = UIKit.button({ Parent = row, Text = item.Name .. "\n" .. item.Price .. (item.Owned and "\n(ya lo tenés)" or ""),
			Size = UDim2.new(1 / n, -6, 1, 0), Position = UDim2.new((i - 1) / n, 3, 0, 0),
			Color = item.Owned and Color3.fromRGB(60, 55, 70) or buttonColor, TextSize = 13 })
		if not item.Owned then
			b.MouseButton1Click:Connect(function()
				onClick(item.Id)
			end)
		end
	end
	return row
end

local function renderShop()
	UIKit.clear(shopContent)
	shopSection(1, "Cristales de Mana")
	UIKit.label({ Parent = shopScroll, Text = "Sin pay-to-win: los cristales solo sirven para energía, revivir y cosméticos.",
		Size = UDim2.new(1, 0, 0, 30), TextSize = 13, Color = C.Muted, Wrapped = true, LayoutOrder = 2 })
	local crystalItems = {}
	for _, p in ipairs(MonetizationConfig.Products) do
		if p.Grant.Type == "Crystals" then
			table.insert(crystalItems, p)
		end
	end
	shopRow(3, 64, crystalItems, Color3.fromRGB(0, 120, 160), function(id)
		Net:FireServer("ComprarProducto", id)
	end)

	local crystals = State and State.Crystals or 0
	UIKit.label({ Parent = shopScroll, Text = "Tus cristales: ♦ " .. fmt(crystals), Size = UDim2.new(1, 0, 0, 24),
		TextSize = 17, Color = C.Gem, LayoutOrder = 4 })
	local refill = UIKit.button({ Parent = shopScroll, Text = "Recargar energía completa  —  ♦ " .. Config.CrystalCosts.EnergyRefill,
		Size = UDim2.new(1, 0, 0, 46), Color = C.Good, TextColor = Color3.fromRGB(10, 30, 10), TextSize = 16, LayoutOrder = 5 })
	refill.MouseButton1Click:Connect(function()
		Net:FireServer("BuyEnergy")
	end)
	UIKit.label({ Parent = shopScroll, Text = "Revivir en mazmorra: ♦ " .. Config.CrystalCosts.Revive .. " (o comprá un Revivir abajo, es gratis en tu próxima muerte).",
		Size = UDim2.new(1, 0, 0, 30), TextSize = 13, Color = C.Muted, Wrapped = true, LayoutOrder = 6 })

	shopSection(7, "Pases de Cazador")
	local passItems = {}
	for _, pass in ipairs(MonetizationConfig.GamePasses) do
		table.insert(passItems, {
			Id = pass.Id, Name = pass.Name, Price = pass.Price,
			Owned = player:GetAttribute("Pass_" .. pass.Id) == true,
		})
	end
	for i = 1, #passItems, 3 do
		local slice = {}
		for j = i, math.min(i + 2, #passItems) do
			table.insert(slice, passItems[j])
		end
		shopRow(7 + i, 58, slice, Color3.fromRGB(130, 50, 200), function(id)
			Net:FireServer("ComprarPase", id)
		end)
	end
	local passDescLines = {}
	for _, pass in ipairs(MonetizationConfig.GamePasses) do
		table.insert(passDescLines, pass.Name .. ": " .. pass.Desc)
	end
	UIKit.label({ Parent = shopScroll, Text = table.concat(passDescLines, "\n"), Size = UDim2.new(1, 0, 0, 90),
		TextSize = 12, Color = C.Muted, Wrapped = true, LayoutOrder = 20 })

	shopSection(21, "Objetos")
	local miscItems = {}
	for _, p in ipairs(MonetizationConfig.Products) do
		if p.Grant.Type ~= "Crystals" then
			table.insert(miscItems, p)
		end
	end
	shopRow(22, 64, miscItems, Color3.fromRGB(0, 120, 160), function(id)
		Net:FireServer("ComprarProducto", id)
	end)
	local miscDescLines = {}
	for _, p in ipairs(miscItems) do
		if p.Desc then
			table.insert(miscDescLines, p.Name .. ": " .. p.Desc)
		end
	end
	UIKit.label({ Parent = shopScroll, Text = table.concat(miscDescLines, "\n"), Size = UDim2.new(1, 0, 0, 70),
		TextSize = 12, Color = C.Muted, Wrapped = true, LayoutOrder = 23 })
end

---------------------------------------------------------------------
-- MODAL: muerte, resultado, final, controles
---------------------------------------------------------------------
local deathModal, deathContent = UIKit.modal(screen, "Caíste en la mazmorra", 460, 280)
local resultModal, resultContent, resultTitle = UIKit.modal(screen, "Resultado", 480, 340)
local endingModal, endingContent = UIKit.modal(screen, "Acto VI — Nuevo Orden", 760, 380)
local helpModal, helpContent = UIKit.modal(screen, "Controles", 520, 380)
UIKit.label({ Parent = helpContent, Size = UDim2.new(1, 0, 1, 0), TextSize = 17, Wrapped = true, YAlign = Enum.TextYAlignment.Top,
	Font = Enum.Font.GothamMedium, Text = "PC\n• WASD: moverte   • Click: atacar (apunta al mouse)\n• Q / E / R / F: poderes\n• Shift o C: esquivar (invulnerable un instante)\n• T: interactuar (portales, NPCs, altar)\n• Rueda del mouse: zoom de cámara\n\nMÓVIL\n• Joystick para moverte y botones en pantalla.\n• Los ataques apuntan solos al enemigo más cercano." })

local endingShown = false
local function openEnding()
	if endingShown then return end
	endingShown = true
	UIKit.clear(endingContent)
	UIKit.label({ Parent = endingContent, Text = "Vor cayó. Kael está libre. El Abismo espera tu decisión...", Size = UDim2.new(1, 0, 0, 26),
		TextSize = 17, Color = C.Muted })
	for i, e in ipairs(Config.Endings) do
		local card = UIKit.button({ Parent = endingContent, Text = e.Name .. "\n\n" .. e.Desc .. "\n\nTítulo: " .. e.Title,
			Size = UDim2.new(0.31, 0, 1, -50), Position = UDim2.new((i - 1) * 0.345, 0, 0, 40), Color = C.Panel2, TextSize = 15 })
		card.MouseButton1Click:Connect(function()
			Net:FireServer("ChooseEnding", e.Id)
			endingModal.Visible = false
		end)
	end
	endingModal.Visible = true
end

---------------------------------------------------------------------
-- Actualización del HUD
---------------------------------------------------------------------
local function refreshHUD()
	if not State then return end
	local rank = Config.Ranks[State.RankIndex]
	rankLabel.Text = rank.Name
	rankLabel.TextColor3 = rank.Color:Lerp(Color3.new(1, 1, 1), 0.2)
	rankStroke.Color = rank.Color
	if State.Class then
		local cls = Config.Classes[State.Class]
		classLabel.Text = cls.Name
		classLabel.TextColor3 = cls.Color:Lerp(Color3.new(1, 1, 1), 0.35)
	else
		classLabel.Text = "Sin clase"
	end
	if State.NextExp then
		local prev = rank.Exp
		UIKit.setBar(expFill, (State.Exp - prev) / (State.NextExp - prev))
		expText.Text = string.format("EXP %s / %s", fmt(State.Exp), fmt(State.NextExp))
	else
		UIKit.setBar(expFill, 1)
		expText.Text = "EXP " .. fmt(State.Exp) .. " (MÁX)"
	end
	goldLabel.Text = fmt(State.Gold)
	essenceLabel.Text = fmt(State.Essence)
	crystalLabel.Text = fmt(State.Crystals)
	energyLabel.Text = State.Energy .. "/" .. State.EnergyMax

	for _, slot in ipairs(SLOTS) do
		local ui = abilityButtons[slot]
		if State.Class then
			local cls = Config.Classes[State.Class]
			local abilityId = cls.Abilities[slot]
			local tier = State.AbilityLevels and State.AbilityLevels[slot] or 1
			local a = Config.Abilities[abilityId]
			ui.Name.Text = Config.GetAbilityName(abilityId, tier)
			ui.Tier.Text = string.rep("★", tier)
			ui.Button.BackgroundColor3 = a.Color:Lerp(Color3.new(0, 0, 0), 0.45)
		else
			ui.Name.Text = "-"
			ui.Tier.Text = ""
		end
	end
	if altarModal.Visible then renderAltar() end
	if shopModal.Visible then renderShop() end
	if dungeonModal.Visible then renderDungeon() end
end

local function bindHumanoid(char)
	local hum = char:WaitForChild("Humanoid")
	local function upd()
		UIKit.setBar(hpFill, hum.Health / math.max(1, hum.MaxHealth))
		hpText.Text = string.format("HP %d / %d", math.max(0, math.floor(hum.Health)), math.floor(hum.MaxHealth))
	end
	hum.HealthChanged:Connect(upd)
	hum:GetPropertyChangedSignal("MaxHealth"):Connect(upd)
	upd()
end
if player.Character then task.spawn(bindHumanoid, player.Character) end
player.CharacterAdded:Connect(bindHumanoid)

---------------------------------------------------------------------
-- Combate: apuntado y movimiento
---------------------------------------------------------------------
local function getRoot()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		return root, hum
	end
	return nil, nil
end

local function nearestEnemy(root, maxDist)
	local best, bestD = nil, maxDist or 45
	for _, arena in ipairs(workspace:GetChildren()) do
		if string.sub(arena.Name, 1, 9) == "Mazmorra_" then
			for _, m in ipairs(arena:GetChildren()) do
				if m:GetAttribute("Enemy") then
					local r = m:FindFirstChild("HumanoidRootPart")
					local h = m:FindFirstChildOfClass("Humanoid")
					if r and h and h.Health > 0 then
						local dd = (r.Position - root.Position).Magnitude
						if dd < bestD then
							best, bestD = r, dd
						end
					end
				end
			end
		end
	end
	return best
end

local function aimDirection(fromButton)
	local root = getRoot()
	if not root then return nil end
	local dir = nil
	if not isTouch and not fromButton then
		local hit = mouse.Hit.Position
		local d = Vector3.new(hit.X - root.Position.X, 0, hit.Z - root.Position.Z)
		if d.Magnitude > 1 then dir = d.Unit end
	end
	if not dir then
		local target = nearestEnemy(root)
		if target then
			local d = Vector3.new(target.Position.X - root.Position.X, 0, target.Position.Z - root.Position.Z)
			if d.Magnitude > 0.5 then dir = d.Unit end
		end
	end
	if not dir then
		local lv = root.CFrame.LookVector
		dir = Vector3.new(lv.X, 0, lv.Z).Unit
	end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	return dir
end

local function push(dir, speed, duration)
	local root = getRoot()
	if not root then return end
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e7
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VectorVelocity = dir * speed
	lv.Parent = root
	task.delay(duration, function()
		lv:Destroy()
		att:Destroy()
	end)
end

local function ready(key)
	return (cooldownEnds[key] or 0) <= os.clock()
end

local function startCooldown(key, dur)
	cooldownEnds[key] = os.clock() + dur
	cooldownDur[key] = dur
end

local function basicAttack(fromButton)
	if not State or not State.Class or not ready("Basic") then return end
	local dir = aimDirection(fromButton)
	if not dir then return end
	startCooldown("Basic", Config.BasicCooldown(Config.Classes[State.Class].VEL))
	Net:FireServer("Basic", dir)
end

local function useAbility(slot, fromButton)
	if not State or not State.Class or not ready(slot) then return end
	local dir = aimDirection(fromButton)
	if not dir then return end
	local abilityId = Config.Classes[State.Class].Abilities[slot]
	startCooldown(slot, Config.Abilities[abilityId].Cooldown)
	Net:FireServer("Ability", slot, dir)
end

local function dodge()
	if not ready("Dodge") then return end
	local root, hum = getRoot()
	if not root then return end
	startCooldown("Dodge", Config.DodgeCooldown)
	Net:FireServer("Dodge")
	local md = hum.MoveDirection
	local dir
	if md.Magnitude > 0.1 then
		dir = Vector3.new(md.X, 0, md.Z).Unit
	else
		local lv = root.CFrame.LookVector
		dir = -Vector3.new(lv.X, 0, lv.Z).Unit
	end
	push(dir, 75, 0.2)
	Effects.Play("dash", { Pos = root.Position, Look = dir, Range = 14, Color = Color3.fromRGB(120, 255, 255) })
end

attackBtn.MouseButton1Click:Connect(function() basicAttack(true) end)
dodgeBtn.MouseButton1Click:Connect(dodge)
for _, slot in ipairs(SLOTS) do
	abilityButtons[slot].Button.MouseButton1Click:Connect(function()
		useAbility(slot, true)
	end)
end

local KEYMAP = { [Enum.KeyCode.Q] = "Q", [Enum.KeyCode.E] = "E", [Enum.KeyCode.R] = "R", [Enum.KeyCode.F] = "F" }

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		basicAttack(false)
	elseif input.KeyCode == Enum.KeyCode.LeftShift or input.KeyCode == Enum.KeyCode.C then
		dodge()
	elseif KEYMAP[input.KeyCode] then
		useAbility(KEYMAP[input.KeyCode], false)
	end
end)

UserInputService.InputChanged:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel and isoCamera then
		isoZoom = math.clamp(isoZoom - input.Position.Z * 0.1, 0.55, 1.8)
	end
end)

---------------------------------------------------------------------
-- Cámara isométrica (estilo Clash of Clans)
---------------------------------------------------------------------
local ISO_OFFSET = Vector3.new(26, 38, 26)
RunService:BindToRenderStep("AbyssCamera", Enum.RenderPriority.Camera.Value + 1, function()
	if not isoCamera then return end
	local root = getRoot()
	if not root then return end
	camera.CameraType = Enum.CameraType.Scriptable
	local focus = root.Position
	local goal = CFrame.lookAt(focus + ISO_OFFSET * isoZoom, focus)
	camera.CFrame = camera.CFrame:Lerp(goal, 0.25)
end)

camBtn.MouseButton1Click:Connect(function()
	isoCamera = not isoCamera
	camBtn.Text = isoCamera and "Cámara: Iso" or "Cámara: Libre"
	if not isoCamera then
		camera.CameraType = Enum.CameraType.Custom
		local _, hum = getRoot()
		if hum then camera.CameraSubject = hum end
	end
end)

---------------------------------------------------------------------
-- Interactuar (respaldo táctil): en algunos clientes móviles el botón
-- nativo del ProximityPrompt no llega a mostrarse. Este botón propio
-- aparece solo cuando estás cerca de un portal/NPC/altar/tienda.
---------------------------------------------------------------------
if isTouch then
	local interactables = {}
	task.spawn(function()
		local aldea = workspace:WaitForChild("Aldea", 10)
		if not aldea then return end
		for _, d in ipairs(aldea:GetDescendants()) do
			if d:IsA("ProximityPrompt") and d:GetAttribute("Kind") then
				table.insert(interactables, {
					Prompt = d, Part = d.Parent,
					Kind = d:GetAttribute("Kind"), Id = d:GetAttribute("Id"),
				})
			end
		end
	end)

	local interactBtn = UIKit.button({ Parent = screen, Text = "INTERACTUAR", Size = UDim2.new(0, 170, 0, 50),
		Position = UDim2.new(0.5, 0, 1, -16), AnchorPoint = Vector2.new(0.5, 1), Color = C.Accent2, TextSize = 16 })
	interactBtn.Visible = false
	local currentTarget = nil

	interactBtn.MouseButton1Click:Connect(function()
		if not currentTarget then return end
		Net:FireServer("Interact", currentTarget.Kind, currentTarget.Id)
	end)

	local function uiBlocking()
		return dialogueBox.Visible or classModal.Visible or dungeonModal.Visible or altarModal.Visible
			or shopModal.Visible or deathModal.Visible or resultModal.Visible or endingModal.Visible or helpModal.Visible
	end

	RunService.Heartbeat:Connect(function()
		local root = getRoot()
		if not root or uiBlocking() then
			interactBtn.Visible = false
			currentTarget = nil
			return
		end
		local best, bestD = nil, nil
		for _, e in ipairs(interactables) do
			if e.Part and e.Part.Parent then
				local dist = (root.Position - e.Part.Position).Magnitude
				if dist <= e.Prompt.MaxActivationDistance and (not bestD or dist < bestD) then
					best, bestD = e, dist
				end
			end
		end
		currentTarget = best
		interactBtn.Visible = best ~= nil
		if best then
			interactBtn.Text = (best.Prompt.ActionText ~= "" and best.Prompt.ActionText or "Interactuar"):upper()
		end
	end)
end

-- Cooldowns en pantalla
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local function upd(key, ov, txt)
		local endT = cooldownEnds[key] or 0
		local dur = cooldownDur[key] or 1
		if endT > t then
			local left = endT - t
			ov.Size = UDim2.new(1, 0, math.clamp(left / dur, 0, 1), 0)
			txt.Text = left >= 1 and tostring(math.ceil(left)) or ""
		else
			ov.Size = UDim2.new(1, 0, 0, 0)
			txt.Text = ""
		end
	end
	upd("Basic", attackOv, attackCdText)
	upd("Dodge", dodgeOv, dodgeCdText)
	for _, slot in ipairs(SLOTS) do
		local ui = abilityButtons[slot]
		upd(slot, ui.Overlay, ui.CDText)
	end
end)

---------------------------------------------------------------------
-- Botones del menú
---------------------------------------------------------------------
classBtn.MouseButton1Click:Connect(function()
	if inDungeon then
		notify("No podés cambiar de clase en una mazmorra.", "bad")
		return
	end
	classModal.Visible = true
end)
helpBtn.MouseButton1Click:Connect(function()
	helpModal.Visible = true
end)
leaveBtn.MouseButton1Click:Connect(function()
	Net:FireServer("LeaveDungeon")
end)
energyPlus.MouseButton1Click:Connect(function()
	renderShop()
	shopModal.Visible = true
end)

---------------------------------------------------------------------
-- Eventos del servidor
---------------------------------------------------------------------
local handlers = {}

handlers.State = function(s)
	State = s
	refreshHUD()
end

handlers.Notify = function(text, kind)
	notify(text, kind)
end

handlers.Popup = function(pos, amount, kind)
	Effects.Popup(pos, amount, kind)
end

handlers.FX = function(kind, data)
	Effects.Play(kind, data)
end

handlers.Cooldown = function(slot, cd)
	startCooldown(slot, cd)
end

handlers.DashMove = function(look, range)
	push(look, range / 0.25, 0.25)
end

handlers.Intro = function(entries)
	queueDialogue(entries, function()
		if not State or not State.Class then
			classModal.Visible = true
		end
	end)
end

handlers.Dialogue = function(speaker, lines)
	local entries = {}
	for _, l in ipairs(lines) do
		table.insert(entries, { Speaker = speaker, Text = l })
	end
	queueDialogue(entries)
end

handlers.Vex = function(text)
	vexWhisper(text)
end

handlers.OpenDungeon = function(id)
	currentDungeon = id
	selectedDiff = "Normal"
	renderDungeon()
	dungeonModal.Visible = true
end

handlers.OpenAltar = function()
	renderAltar()
	altarModal.Visible = true
end

handlers.OpenShop = function()
	renderShop()
	shopModal.Visible = true
end

handlers.DungeonStart = function(name, diffName, act)
	inDungeon = true
	leaveBtn.Visible = true
	dungeonBar.Visible = true
	dungeonLabel.Text = name .. "  •  " .. diffName
	notify(act .. ": " .. name, "floor")
end

handlers.Floor = function(n, total)
	if n > total then
		dungeonLabel.Text = string.gsub(dungeonLabel.Text, "  —.*$", "") .. "  —  JEFE"
	else
		dungeonLabel.Text = string.gsub(dungeonLabel.Text, "  —.*$", "") .. "  —  Piso " .. n .. "/" .. total
	end
end

handlers.BossBar = function(name, hp, maxHp)
	if not name then
		bossFrame.Visible = false
		return
	end
	bossFrame.Visible = true
	bossName.Text = name
	UIKit.setBar(bossFill, hp / math.max(1, maxHp))
	bossText.Text = string.format("%d / %d", math.floor(hp), math.floor(maxHp))
end

handlers.DungeonDeath = function(canRevive, cost)
	UIKit.clear(deathContent)
	UIKit.label({ Parent = deathContent, Text = "El Abismo te reclama... ¿Volvés a la pelea?", Size = UDim2.new(1, 0, 0, 40),
		TextSize = 17, Wrapped = true, Color = C.Muted })
	local reviveText = "Cristales insuficientes"
	if canRevive then
		reviveText = cost > 0 and ("REVIVIR  —  ♦ " .. cost) or "REVIVIR GRATIS (ya comprado)"
	end
	local revive = UIKit.button({ Parent = deathContent, Text = reviveText,
		Size = UDim2.new(1, 0, 0, 52), Position = UDim2.new(0, 0, 0, 56), Color = canRevive and C.Good or Color3.fromRGB(70, 60, 80),
		TextColor = Color3.fromRGB(10, 30, 10), TextSize = 18 })
	revive.MouseButton1Click:Connect(function()
		if canRevive then
			Net:FireServer("Revive")
			deathModal.Visible = false
		end
	end)
	local give = UIKit.button({ Parent = deathContent, Text = "Volver a la Aldea", Size = UDim2.new(1, 0, 0, 44), Position = UDim2.new(0, 0, 0, 118),
		Color = C.Panel2, TextSize = 16 })
	give.MouseButton1Click:Connect(function()
		deathModal.Visible = false
	end)
	deathModal.Visible = true
end

handlers.DungeonEnd = function(result)
	inDungeon = false
	leaveBtn.Visible = false
	dungeonBar.Visible = false
	bossFrame.Visible = false
	deathModal.Visible = false
	UIKit.clear(resultContent)
	if result.Success then
		resultTitle.Text = "¡Mazmorra completada!"
		local lines = {
			result.Dungeon,
			"",
			"+" .. fmt(result.Exp) .. " EXP",
			"+" .. fmt(result.Gold) .. " oro",
			"+" .. fmt(result.Essence) .. " esencia",
		}
		if result.FirstClear then table.insert(lines, "¡Bonus de primera vez x1.5!") end
		if result.RankUp then table.insert(lines, "¡SUBISTE A RANGO " .. result.RankName .. "!") end
		UIKit.label({ Parent = resultContent, Text = table.concat(lines, "\n"), Size = UDim2.new(1, 0, 1, -60), TextSize = 19,
			Wrapped = true, YAlign = Enum.TextYAlignment.Top, XAlign = Enum.TextXAlignment.Center, Color = C.Text })
	else
		resultTitle.Text = "Derrota"
		UIKit.label({ Parent = resultContent, Text = result.Dungeon .. "\n\nVolvé más fuerte. Evolucioná tus poderes en el Altar.",
			Size = UDim2.new(1, 0, 1, -60), TextSize = 18, Wrapped = true, YAlign = Enum.TextYAlignment.Top,
			XAlign = Enum.TextXAlignment.Center, Color = C.Muted })
	end
	local ok = UIKit.button({ Parent = resultContent, Text = "Continuar", Size = UDim2.new(1, 0, 0, 48), Position = UDim2.new(0, 0, 1, -50),
		Color = C.Accent, TextSize = 18 })
	ok.MouseButton1Click:Connect(function()
		resultModal.Visible = false
		if result.ChooseEnding then
			openEnding()
		end
	end)
	resultModal.Visible = true
end

Net.OnClientEvent:Connect(function(action, ...)
	local h = handlers[action]
	if h then
		local ok, err = pcall(h, ...)
		if not ok then
			warn("[AbyssSurge] Cliente " .. tostring(action) .. ": " .. tostring(err))
		end
	end
end)

Net:FireServer("RequestState")
