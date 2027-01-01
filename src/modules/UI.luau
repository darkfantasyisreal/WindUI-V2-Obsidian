local Scope = require(script.Parent.Scope)
local T = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local Glass = require(script.Parent.Glass)
local icons = script.Parent.Icons
local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local UI = {}
UI.__index = UI
local U = UDim2.new
function UI.new(p, creator)
	local ctx = {
		palette = T.resolve(p.Theme),
		creator = creator,
		theme = p.Theme or "Obsidian",
		bindings = {},
		finishes = {},
		fields = {},
		reduceListeners = {},
		lenses = {},
		glass = table.clone(T.Glass),
		reduced = p.ReducedMotion,
	}
	Glass.configure(ctx.glass, p.Glass or {})
	local ui =
		setmetatable({ s = Scope.new(), ctx = ctx, hit = UIS.TouchEnabled and T.Size.Touch or T.Size.Button }, UI)
	ui.s:on(Gui:GetPropertyChangedSignal("PreferredTransparency"), function()
		ui:material({})
	end)
	return ui
end
function UI:child()
	return setmetatable({ ctx = self.ctx, s = Scope.new(self.s), hit = self.hit }, UI)
end
function UI:reduced()
	return self.ctx.reduced or Gui.ReducedMotionEnabled
end
function UI:spring(key, from, target, apply, style, finish, delay)
	if self.s.dead then
		return
	end
	if self:reduced() then
		Motion.cancel(self.s, key)
		apply(target)
		if finish then
			finish()
		end
		return
	end
	local p = table.clone(T.Motion[style or "Control"])
	p.Delay = delay
	Motion.to(self.s, key, from, target, apply, p, finish)
end
function UI:paint(o, prop, token)
	local map = self.ctx.bindings
	if not map[o] then
		map[o] = {}
		self.s:own(function()
			map[o] = nil
		end)
	end
	map[o][prop] = token
	o[prop] = self.ctx.palette[token]
end
function UI:theme(name)
	local start = self.ctx.palette
	local target = T.resolve(name)
	self.ctx.theme = name
	for _, update in pairs(self.ctx.finishes) do
		update(name)
	end
	Motion.cancel(self.s, "theme")
	self:spring("theme", 0, 1, function(v)
		local colors = {}
		for k, c in pairs(start) do
			colors[k] = c:Lerp(target[k], math.clamp(v, 0, 1))
		end
		self.ctx.palette = colors
		for obj, keys in pairs(self.ctx.bindings) do
			for prop, key in pairs(keys) do
				obj[prop] = colors[key]
			end
		end
	end, "Quick")
	self:material({})
end
function UI:material(options, only)
	local ctx = self.ctx
	Glass.configure(ctx.glass, options)
	if not only then
		local transmit = self:glassAllowed() and not ctx.flat
		if transmit ~= ctx.transmit then
			ctx.transmit = transmit
			for gradient, fade in pairs(ctx.fields) do
				gradient.Transparency = transmit and fade or NumberSequence.new(0)
			end
		end
	end
	local config = table.clone(ctx.glass)
	config.Enabled = config.Enabled and ctx.theme ~= "HighContrast" and Gui.PreferredTransparency > 0.1
	for lens, opts in pairs(ctx.lenses) do
		if only and lens ~= only then
			continue
		end
		local patch = table.clone(config)
		for k, v in pairs(opts) do
			patch[k] = v
		end
		patch.BackgroundOpacity = 1 - (1 - patch.BackgroundOpacity) * math.clamp(Gui.PreferredTransparency, 0, 1)
		if opts.WindowSurface then
			local spec = T.WindowGlass
			patch.BackgroundOpacity = 1 - (1 - patch.BackgroundOpacity) * spec.Transmission
			patch.FrostIntensity += (1 - patch.FrostIntensity) * spec.Frost
			patch.EdgeHighlight *= spec.Reflection
		end
		if not (ctx.creator.EditableSupported or lens.sprite) or opts.Flat or (opts.HeldOnly and not lens.held) then
			patch.Enabled = false
		end
		lens:SetOptions(patch)
		if lens.refresh then
			lens.refresh()
		end
	end
end
function UI:lens(host, layers, opts)
	local initial = table.clone(opts or {})
	initial.Enabled = false
	local lens = Glass.bind(host, layers, initial)
	self.ctx.lenses[lens] = opts or {}
	self.s:own(function()
		self.ctx.lenses[lens] = nil
		lens:Destroy()
	end)
	self:material({}, lens)
	return lens
end
-- Native backdrop blur is optional. Creator supplies a disabled stroke on
-- older clients, which must never be turned on as a substitute for blur.
function UI:backdrop(host)
	local effect = self.ctx.creator:New("UIBlur", {
		Parent = host,
		Strength = "Light",
		Color = Color3.new(1, 1, 1),
		Enabled = false,
		Transparency = 1,
	})
	local supported = effect:IsA("UIBlur")
	return function(amount)
		if supported then
			effect.Enabled = amount > 0.01
			effect.Transparency = 1 - math.clamp(amount, 0, 1)
		end
	end
end
function UI:glassAllowed()
	return self.ctx.glass.Enabled and self.ctx.theme ~= "HighContrast" and Gui.PreferredTransparency > 0.1
end
function UI:thumb(bar, layers, flat, slider, enclosed)
	local mount = bar.Refraction
	mount.ZIndex = 1001
	if slider then
		-- Use the actual theme tint for the optical pass, including custom BarColor.
		local function tint()
			mount.BackgroundColor3 = bar.Background.BackgroundColor3
		end
		tint()
		self.s:on(bar.Background:GetPropertyChangedSignal("BackgroundColor3"), tint)
	else
		mount.BackgroundColor3 = Color3.fromRGB(225, 237, 245)
	end
	mount.Visible = true
	local heldOpacity = enclosed and T.Slider.InsetOpacity or T.Slider.Opacity
	local lens = self:lens(mount, layers, {
		Capsule = true,
		Flat = flat,
		HeldOnly = true,
		HeldOpacity = heldOpacity,
	})
	local backing = bar:FindFirstChild("GlassSSBackground")
	local rest = bar.Size
	local blur = self:backdrop(bar)
	local creator = self.ctx.creator
	creator:New("UICorner", { Parent = mount, CornerRadius = UDim.new(0.5, 0) })
	local pressure, tension = 0, 0
	local reflection = slider and bar.Background.UIGradient
	local function draw(v)
		pressure = math.clamp(v, 0, 1)
		local active = not flat and self:glassAllowed()
		local stretch = (flat or self:reduced()) and 0 or pressure
		bar.UIScale.Scale = enclosed and 1 or 1 + (slider and T.Slider.Lift or T.Switch.Lift) * stretch
		blur(active and 0.68 * pressure or 0)
		if slider then
			-- Deform the lens around its center. Travel and hit testing use the resting size.
			local strain = stretch * (T.Slider.Stretch + T.Slider.Pull * math.abs(tension))
			local growth = math.round(rest.Y.Offset * strain)
			if enclosed then
				growth = math.min(growth, math.max(0, math.floor(bar.Parent.AbsoluteSize.X / creator.UIScale)))
			end
			bar.Size = rest + UDim2.fromOffset(growth, 0)
			reflection.Rotation = 90 + 28 * tension * stretch
			lens.light = tension * 0.45 * stretch
			if lens.sprite and lens.held then
				lens:Invalidate()
			end
			local transmission = enclosed and 0.18 or (lens.options.Enabled and 0.64 or 0.34)
			bar.Background.BackgroundTransparency = active and pressure * transmission or 0
		end
		lens.pressure = pressure
		if lens.image.Visible then
			lens.image.ImageTransparency = slider and (1 - heldOpacity * pressure) or (1 - pressure)
		end
		if backing then
			backing.Visible = active and pressure > 0.01 and not lens.sprite
		end
	end
	lens.refresh = function()
		draw(pressure)
	end
	draw(0)
	local function pull(speed, ratio)
		if flat or self:reduced() or not slider then
			return
		end
		-- A signed impulse bends the reflection toward the pointer and decays
		-- even if no more input arrives. Taper near either end of the track.
		local edge = math.clamp(6 * math.min(ratio, 1 - ratio), 0, 1)
		local impulse = math.clamp(speed / T.Slider.DragSpeed, -1, 1) * edge
		local spring = table.clone(T.Motion.Pull)
		spring.Velocity = impulse * math.sqrt(spring.Stiffness) * 2
		Motion.to(self.s, "pull", tension, 0, function(x)
			tension = math.clamp(x, -1, 1)
			draw(pressure)
		end, spring)
	end
	local function press(down)
		-- At rest the rail must not show as a bright stripe inside the thumb.
		if down then
			lens.held = true
			self:material({}, lens)
		end
		self:spring("lift", pressure, down and 1 or 0, draw, slider and "Lift" or "Quick", function()
			if not down then
				Motion.cancel(self.s, "pull")
				tension = 0
				lens.held = false
				self:material({}, lens)
			else
				lens:Invalidate()
			end
		end)
	end
	return lens, press, pull
end

function UI:make(class, parent, name, size, pos, color, radius)
	local obj = self.ctx.creator:New(class, {})._Instance
	obj.Name = name
	if size then
		obj.Size = size
	end
	if pos then
		obj.Position = pos
	end
	obj.BackgroundTransparency = color and 0 or 1
	obj.BorderSizePixel = 0
	if color then
		self:paint(obj, "BackgroundColor3", color)
	end
	if radius then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = obj
	end
	obj.Parent = typeof(parent) == "table" and parent._Instance or parent
	return obj
end
function UI:frame(parent, name, size, pos, color, radius)
	return self:make("Frame", parent, name, size, pos, color, radius)
end
function UI:line(parent, key, alpha)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = T.Border
	stroke.Transparency = alpha or 0
	self:paint(stroke, "Color", key or "Line")
	stroke.Parent = parent
	return stroke
end
-- Use a native gradient for the base, independent of sampled light. This
-- keeps the edge sharp even when the optical pass drops to half resolution.
function UI:finish(surface, radius, kind)
	local top = kind == "Window"
	local bottom = top and 64 or 191
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 87
	if not top then
		local amount = T.WindowGlass.FieldTransparency
		local fade = NumberSequence.new(amount * 0.82, amount)
		self.ctx.fields[gradient] = fade
		if self:glassAllowed() and not self.ctx.flat then
			gradient.Transparency = fade
		end
		self.s:own(function()
			self.ctx.fields[gradient] = nil
		end)
	end
	gradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(bottom, bottom, bottom))
	gradient.Parent = surface
	if
		not surface:FindFirstChildOfClass("UICorner")
		and not (
			(surface:IsA("ImageLabel") or surface:IsA("ImageButton")) and surface.ScaleType == Enum.ScaleType.Slice
		)
	then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = surface
	end
	local function update(name)
		gradient.Enabled = name == "Obsidian" or name == "LiquidGlass"
	end
	update(self.ctx.theme)
	self.ctx.finishes[surface] = update
	self.s:own(function()
		self.ctx.finishes[surface] = nil
	end)
	return gradient
end

function UI:text(parent, text, size, pos, style, key, center, class)
	local obj = self:make(class or "TextLabel", parent, style or "Body", size, pos)
	obj.RichText = false
	obj.Text = text or ""
	obj.TextSize = T.Type[style or "Body"]
	obj.Font = if style == "Title" or style == "Heading"
		then Enum.Font.BuilderSansBold
		elseif style == "Label" then Enum.Font.BuilderSansMedium
		else Enum.Font.BuilderSans
	obj.TextXAlignment = if center then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	self:paint(obj, "TextColor3", key or "Ink")
	if class == "TextBox" then
		obj.ClearTextOnFocus = false
		self:paint(obj, "PlaceholderColor3", "Muted")
	else
		obj.TextTruncate = Enum.TextTruncate.AtEnd
	end
	return obj
end
function UI.asset(name)
	if not name or name:match("^rbx") then
		return name or ""
	end
	local pack, id = name:match("^([%w]+):(.+)$")
	local folder = icons:FindFirstChild(pack or "lucide")
	return folder and require(folder.dist.Icons)[id or name] or ""
end
function UI:icon(parent, id, size, pos, key)
	local img = self:make("ImageLabel", parent, id, UDim2.fromOffset(size, size), pos)
	img.Image = UI.asset(id)
	self:paint(img, "ImageColor3", key or "Ink")
	return img
end
function UI:button(parent, name, size, pos, fn, key, icon, inset)
	local b = self:make("TextButton", parent, name, size, pos, key, T.Radius.Button)
	b.Text = ""
	b.AutoButtonColor = false
	b.Selectable = true
	local focus = self:line(b, "Accent", 1)
	local hover = self:frame(b, "Feedback", U(1, 0, 1, 0), nil, "Ink", T.Radius.Button)
	hover.BackgroundTransparency = 1
	local glyph
	local function state(a)
		self:spring(hover, hover.BackgroundTransparency, a, function(v)
			hover.BackgroundTransparency = math.clamp(v, 0, 1)
			if glyph then
				local down = math.clamp((0.93 - v) / 0.11, 0, 1)
				local side = self:reduced() and 17 or math.round(17 - 3 * down)
				glyph.Size = UDim2.fromOffset(side, side)
			end
		end, "Quick")
	end
	if inset then
		self.s:on(UIS.WindowFocusReleased, function()
			if hover.BackgroundTransparency < 1 then
				state(1)
			end
		end)
	end
	self.s:on(b.SelectionGained, function()
		focus.Transparency = inset and 0.62 or 0
	end)
	self.s:on(b.SelectionLost, function()
		focus.Transparency = 1
	end)
	self.s:on(b.MouseEnter, function()
		state(0.93)
	end)
	self.s:on(b.MouseLeave, function()
		state(1)
	end)
	self.s:on(b.InputBegan, function(i)
		if UI.pointer(i) then
			state(inset and 0.96 or 0.82)
		end
	end)
	self.s:on(b.InputEnded, function(i)
		if UI.pointer(i) then
			state(1)
		end
	end)
	if fn then
		self.s:on(b.Activated, fn)
	end
	if icon then
		glyph = self:icon(b, icon, 17, U(0.5, 0, 0.5, 0), key == "Accent" and "OnAccent" or "Ink")
		glyph.AnchorPoint = Vector2.new(0.5, 0.5)
	end
	return b
end
function UI:scroll(parent, name, size, pos, gap, pad)
	local body = self:make("ScrollingFrame", parent, name, size, pos)
	body.CanvasSize = U(0, 0, 0, 0)
	body.AutomaticCanvasSize = Enum.AutomaticSize.Y
	body.ScrollingDirection = Enum.ScrollingDirection.Y
	body.ScrollBarThickness = T.Size.Scrollbar
	body.ScrollBarImageTransparency = 0.35
	self:paint(body, "ScrollBarImageColor3", "Muted")
	self:list(body, gap, pad)
	return body
end
function UI:list(parent, gap, pad)
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, gap or 0)
	list.Parent = parent
	if pad then
		local padding = Instance.new("UIPadding")
		for _, edge in ipairs({ "Left", "Right", "Top", "Bottom" }) do
			padding["Padding" .. edge] = UDim.new(0, pad)
		end
		padding.Parent = parent
	end
	return list
end
function UI.pointer(i)
	return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
function UI:drag(obj, start, update, finish)
	local drag
	self.s:on(obj.InputBegan, function(i)
		if drag or not UI.pointer(i) or start(i.Position) == false then
			return
		end
		drag = i
		local listeners = Scope.new(self.s)
		listeners:on(UIS.InputChanged, function(evt)
			if
				evt == i
				or (
					i.UserInputType == Enum.UserInputType.MouseButton1
					and evt.UserInputType == Enum.UserInputType.MouseMovement
				)
			then
				update(evt.Position)
			end
		end)
		local function release(cancelled)
			drag = nil
			listeners:destroy()
			if finish then
				finish(cancelled)
			end
		end
		listeners:on(UIS.InputEnded, function(evt)
			if
				evt == i
				or (i.UserInputType == Enum.UserInputType.MouseButton1 and evt.UserInputType == i.UserInputType)
			then
				release(evt.UserInputState == Enum.UserInputState.Cancel)
			end
		end)
		listeners:on(UIS.WindowFocusReleased, function()
			release(true)
		end)
	end)
end
return UI
