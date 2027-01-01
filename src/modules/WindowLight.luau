local T = require(script.Parent.Tokens)
local Sprites = require(script.Parent.SpriteGlass)
local U, F = UDim2.new, UDim2.fromOffset

-- Shared between the traffic lights and compact window actions.
return function(ui, button, index, symbol, x, alwaysShow)
	local d = T.Chrome.LightSize
	local dot = ui:make("ImageLabel", button, "Light", F(d, d), U(x and 0 or 0.5, x or 0, 0.5, 0), nil, d / 2)
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local uri, origin, size = Sprites.light(index)
	if uri then
		dot.Image = uri
		dot.ImageRectOffset = origin
		dot.ImageRectSize = size
	else
		dot.BackgroundTransparency = 0
		dot.BackgroundColor3 = T.Chrome.Traffic[index]
		ui.ctx.creator:New("UIGradient", {
			Parent = dot,
			Rotation = 87,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("ffffff")),
				ColorSequenceKeypoint.new(0.58, Color3.fromHex("c7c2be")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("fffffc")),
			}),
		})
		local glint = ui:frame(dot, "Softbox", F(9, 3), U(0.5, -4, 0, 2), nil, 2)
		glint.BackgroundColor3 = Color3.new(1, 1, 1)
		glint.BackgroundTransparency = 0.52
	end
	local glyph = ui:make("ImageLabel", dot, symbol, F(10, 10), U(0.5, -5, 0.5, -5))
	glyph.Image = ui.asset(symbol)
	glyph.ImageColor3 = Color3.fromHex("241913")
	glyph.ImageTransparency = 0.12
	glyph.Visible = alwaysShow
	local function press(down)
		ui:spring(dot, dot.Size.X.Offset, down and d - 3 or d, function(v)
			dot.Size = F(math.round(v), math.round(v))
		end, "Quick")
	end
	ui.s:on(button.InputBegan, function(i)
		if ui.pointer(i) then
			press(true)
		end
	end)
	ui.s:on(button.InputEnded, function(i)
		if ui.pointer(i) then
			press(false)
		end
	end)
	ui.s:on(button.SelectionGained, function()
		glyph.Visible = true
	end)
	ui.s:on(button.SelectionLost, function()
		glyph.Visible = alwaysShow
	end)
	return glyph
end
