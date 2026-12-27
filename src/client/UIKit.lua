-- Abyss Surge :: UIKit — helpers para construir la interfaz por código

local TweenService = game:GetService("TweenService")

local UIKit = {}

UIKit.Colors = {
	Bg = Color3.fromRGB(14, 10, 24),
	Panel = Color3.fromRGB(26, 18, 42),
	Panel2 = Color3.fromRGB(38, 26, 62),
	Accent = Color3.fromRGB(160, 70, 255),
	Accent2 = Color3.fromRGB(0, 220, 255),
	Text = Color3.fromRGB(240, 235, 255),
	Muted = Color3.fromRGB(160, 150, 185),
	Good = Color3.fromRGB(90, 230, 120),
	Bad = Color3.fromRGB(255, 70, 90),
	Gold = Color3.fromRGB(255, 205, 70),
	Essence = Color3.fromRGB(220, 90, 255),
	Gem = Color3.fromRGB(0, 220, 255),
	Energy = Color3.fromRGB(120, 255, 140),
}

function UIKit.new(className, props, children)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, c in ipairs(children or {}) do
		c.Parent = inst
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UIKit.corner(parent, r)
	return UIKit.new("UICorner", { CornerRadius = UDim.new(0, r or 10), Parent = parent })
end

function UIKit.stroke(parent, color, thickness, transparency)
	return UIKit.new("UIStroke", {
		Color = color or UIKit.Colors.Accent, Thickness = thickness or 2,
		Transparency = transparency or 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = parent,
	})
end

function UIKit.padding(parent, px)
	return UIKit.new("UIPadding", {
		PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px), Parent = parent,
	})
end

function UIKit.gradient(parent, c1, c2, rot)
	return UIKit.new("UIGradient", { Color = ColorSequence.new(c1, c2), Rotation = rot or 90, Parent = parent })
end

function UIKit.panel(props)
	local f = UIKit.new("Frame", {
		BackgroundColor3 = UIKit.Colors.Panel, BorderSizePixel = 0,
		Size = props.Size, Position = props.Position, AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		BackgroundTransparency = props.Transparency or 0.08, Name = props.Name or "Panel",
		Visible = props.Visible ~= false, Parent = props.Parent, ZIndex = props.ZIndex or 1,
	})
	UIKit.corner(f, props.Radius or 12)
	UIKit.stroke(f, props.Stroke or UIKit.Colors.Accent, 2, 0.35)
	return f
end

function UIKit.label(props)
	return UIKit.new("TextLabel", {
		BackgroundTransparency = 1, Text = props.Text or "", TextColor3 = props.Color or UIKit.Colors.Text,
		Font = props.Font or Enum.Font.GothamBold, TextSize = props.TextSize or 16, TextScaled = props.Scaled or false,
		TextXAlignment = props.XAlign or Enum.TextXAlignment.Left, TextYAlignment = props.YAlign or Enum.TextYAlignment.Center,
		TextWrapped = props.Wrapped or false, RichText = props.Rich or false,
		Size = props.Size or UDim2.new(1, 0, 0, 20), Position = props.Position or UDim2.new(0, 0, 0, 0),
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0), Name = props.Name or "Label",
		TextStrokeTransparency = props.Stroke and 0.5 or 1, ZIndex = props.ZIndex or 1, Parent = props.Parent,
	})
end

function UIKit.button(props)
	local b = UIKit.new("TextButton", {
		BackgroundColor3 = props.Color or UIKit.Colors.Accent, BackgroundTransparency = props.Transparency or 0,
		BorderSizePixel = 0, AutoButtonColor = true,
		Text = props.Text or "", TextColor3 = props.TextColor or Color3.new(1, 1, 1), Font = props.Font or Enum.Font.GothamBlack,
		TextSize = props.TextSize or 16, TextScaled = props.Scaled or false, TextWrapped = true,
		Size = props.Size, Position = props.Position or UDim2.new(), AnchorPoint = props.AnchorPoint or Vector2.new(0, 0),
		Name = props.Name or "Button", ZIndex = props.ZIndex or 1, Parent = props.Parent,
	})
	UIKit.corner(b, props.Radius or 10)
	if props.Stroke ~= false then
		UIKit.stroke(b, Color3.new(1, 1, 1), 1.5, 0.75)
	end
	return b
end

function UIKit.bar(props)
	local back = UIKit.new("Frame", {
		BackgroundColor3 = Color3.fromRGB(10, 5, 18), BorderSizePixel = 0, Size = props.Size, Position = props.Position,
		AnchorPoint = props.AnchorPoint or Vector2.new(0, 0), Name = props.Name or "Bar", Parent = props.Parent,
	})
	UIKit.corner(back, 6)
	local fill = UIKit.new("Frame", {
		BackgroundColor3 = props.Color or UIKit.Colors.Accent, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), Name = "Fill", Parent = back,
	})
	UIKit.corner(fill, 6)
	local txt = UIKit.label({ Parent = back, Size = UDim2.new(1, 0, 1, 0), Text = "", TextSize = props.TextSize or 13,
		XAlign = Enum.TextXAlignment.Center, Stroke = true, ZIndex = 2, Name = "Text" })
	return back, fill, txt
end

function UIKit.setBar(fill, pct)
	pct = math.clamp(pct, 0, 1)
	TweenService:Create(fill, TweenInfo.new(0.25), { Size = UDim2.new(pct, 0, 1, 0) }):Play()
end

function UIKit.modal(screen, title, w, h)
	local shade = UIKit.new("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.new(1, 0, 1, 0),
		Visible = false, ZIndex = 20, Name = "Modal_" .. title, Parent = screen, Active = true,
	})
	local box = UIKit.panel({ Parent = shade, Size = UDim2.new(0, w, 0, h), Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 21, Name = "Box" })
	UIKit.new("UISizeConstraint", { MaxSize = Vector2.new(w, h), Parent = box })
	box.Size = UDim2.new(0.92, 0, 0.88, 0)
	UIKit.gradient(box, Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 170, 220), 90)
	local titleL = UIKit.label({ Parent = box, Text = title, TextSize = 24, Font = Enum.Font.GothamBlack,
		Size = UDim2.new(1, -60, 0, 40), Position = UDim2.new(0, 18, 0, 8), Color = UIKit.Colors.Text, ZIndex = 22, Name = "Title" })
	local close = UIKit.button({ Parent = box, Text = "X", Size = UDim2.new(0, 36, 0, 36), Position = UDim2.new(1, -46, 0, 10),
		Color = UIKit.Colors.Bad, ZIndex = 22, Name = "Close" })
	local content = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -32, 1, -64), Position = UDim2.new(0, 16, 0, 56),
		ZIndex = 22, Name = "Content", Parent = box })
	close.MouseButton1Click:Connect(function()
		shade.Visible = false
	end)
	return shade, content, titleL, close
end

function UIKit.clear(frame)
	for _, c in ipairs(frame:GetChildren()) do
		if not c:IsA("UIListLayout") and not c:IsA("UIGridLayout") and not c:IsA("UIPadding") then
			c:Destroy()
		end
	end
end

return UIKit
