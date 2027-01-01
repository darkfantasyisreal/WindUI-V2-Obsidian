local UIS = game:GetService("UserInputService")
local Gui = game:GetService("GuiService")
local T = require(script.Parent.Tokens)
local U, F = UDim2.new, UDim2.fromOffset
local Fields = {}
function Fields.snap(value: number, lo: number, hi: number, step: number)
	if hi <= lo then
		return lo
	end
	if value >= hi then
		return hi
	end
	local v = math.clamp(value, lo, hi)
	if step > 0 then
		v = lo + math.round((v - lo) / step) * step
	end
	return math.clamp(v, lo, hi)
end
function Fields.limit(text: string, max: number?)
	if max and max <= 0 then
		return ""
	end
	if not max or (utf8.len(text) or 0) <= max then
		return text
	end
	return text:sub(1, utf8.offset(text, max + 1) - 1)
end
-- Radio and segmented selection use a moving inset. All track sliders live in ui.Slider.
function Fields.segmented(el, p)
	local ui = el.UI
	local choices = p.Labels or p.Options or { "Low", "Medium", "High", "Ultra" }
	assert(#choices >= 2, "At least two options are required")
	local lo, hi, step = 1, #choices, 1
	el.Min, el.Max, el.Step = lo, hi, step
	local desc = p.Descriptions
	local f = el:wide(ui.hit + (desc and 36 or 6))
	el.TitleFrame.Size = U(1, -16, 0, 24)
	local help = desc and ui:text(f, "", U(1, 0, 0, 29), U(0, 0, 1, -29), "Caption", "Muted")
	local spec = T.Segment
	if p.InlineOnShort and not desc then
		local function layout()
			local w = p.Window
			local short = w.Size.Y <= 340 and w.Size.X - w.SidebarWidth - 32 >= spec.InlineThreshold
			if short then
				el.Frame.Size = U(1, 0, 0, ui.hit + 6)
				el.TitleFrame.Size = F(spec.InlineTitle - 8, 24)
				el.TitleFrame.Position = U(0, 8, 0.5, -12)
				f.Position = F(spec.InlineTitle, 0)
				f.Size = U(1, -spec.InlineTitle - 8, 0, ui.hit + 6)
			else
				el.TitleFrame.Size = U(1, -16, 0, 24)
				el.TitleFrame.Position = F(8, 6)
				f.Position = F(8, 34)
				el:height(ui.hit + 6)
			end
		end
		ui.s:on(el.Frame:GetPropertyChangedSignal("AbsoluteSize"), layout)
		ui.s:on(p.Window.Holder:GetPropertyChangedSignal("AbsoluteSize"), layout)
		layout()
	end
	local pad = spec.Inset
	local area = ui:button(f, "Adjust", U(1, 0, 0, ui.hit), F(0, 3), nil, "Base", nil, true)
	area.UICorner.CornerRadius = UDim.new(0, spec.Radius + pad)
	area.Feedback.UICorner.CornerRadius = area.UICorner.CornerRadius
	local track = ui:frame(area, "Track", U(1, -2 * pad, 1, -2 * pad), F(pad, pad))
	track.ZIndex = 2
	local thumb = ui:frame(track, "Selection", U(1 / hi, -2, 1, 0), nil, "Selected", spec.Radius)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.ZIndex = 2
	local blur = ui:backdrop(thumb)
	ui.ctx.creator:New("UIGradient", {
		Parent = thumb,
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("ccccd2")),
	})
	local layers = { area }
	for i = 1, hi - 1 do
		local divider = ui:frame(track, "Divider", F(1, spec.Divider), U(i / hi, 0, 0.5, 0), "Ink", 1)
		divider.AnchorPoint = Vector2.new(0.5, 0.5)
		divider.BackgroundTransparency = 0.8
		table.insert(layers, divider)
	end
	local lens = ui:lens(thumb, layers, { Radius = spec.Radius, HeldOnly = true, Flat = p.Window.IsFlat })
	local labels = {}
	local function x(i)
		return (i - 0.5) / hi
	end
	-- Keep text above the moving optics. All labels share the track's inset.
	for i, label in ipairs(choices) do
		local text = ui:text(track, label, U(1 / hi, -4, 1, 0), U(x(i), 0, 0.5, 0), "Label", "Muted", true)
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.ZIndex = 5
		table.insert(labels, text)
	end
	local narrow, position, target, held, pressure = false, nil, nil, false, 0
	local function caption(index)
		for i, label in ipairs(labels) do
			local title = (narrow and p.ShortLabels and p.ShortLabels[i]) or choices[i]
			label.Text = (p.Mode == "Radio" and (i == index and "●  " or "○  ") or "") .. title
			ui:paint(label, "TextColor3", i == index and "Ink" or "Muted")
		end
	end
	if p.ShortLabels then
		el:responsive(function(small)
			narrow = small
			caption(el.Value)
		end)
	end

	local function draw()
		local active = ui:glassAllowed() and not p.Window.IsFlat
		local lift = (ui:reduced() or p.IsNoAnim or p.Window.IsFlat) and 0 or pressure
		local width = math.max(1, track.AbsoluteSize.X)
		local delta = (target - position) * width
		local pull = math.clamp(delta * 0.45, -spec.Stretch, spec.Stretch) * lift
		local expand = math.round(spec.Lift * lift + math.abs(pull))
		local edge = math.min(0.5, 0.5 / hi + math.abs(pull) / (2 * width))
		thumb.Size = U(1 / hi, -2 + expand, 1, math.round(spec.Lift * lift))
		thumb.Position = U(math.clamp(position + pull / (2 * width), edge, 1 - edge), 0, 0.5, 0)
		-- Hide separators touching the resting inset, keeping the far boundary visible.
		for i = 1, hi - 1 do
			layers[i + 1].Visible = pressure > 0.02 or math.abs(i - position * hi) > 0.55
		end
		thumb.BackgroundTransparency = active and 0.28 * pressure or 0
		blur(active and 0.76 * pressure or 0)
		lens.pressure = pressure
		lens:Invalidate()
	end
	local function show(v)
		position = math.clamp(v, x(lo), x(hi))
		draw()
	end
	local function moveTo(dest)
		target = dest
		if not position or p.IsNoAnim then
			show(dest)
		else
			ui:spring("thumb", position, dest, show, "Quick")
		end
	end
	local function lift(down)
		held, lens.held = down, down
		ui:material({}, lens)
		local function setPressure(v)
			pressure = math.clamp(v, 0, 1)
			draw()
		end
		if p.IsNoAnim then
			setPressure(down and 1 or 0)
		else
			ui:spring("hold", pressure, down and 1 or 0, setPressure, "Quick")
		end
	end
	function el:Set(value, silent)
		local n = tonumber(value) or table.find(choices, value)
		if not n or n ~= n then
			return self
		end
		local v = Fields.snap(n, lo, hi, step)
		if not held then
			moveTo(x(v))
		end
		caption(v)
		if help then
			help.Text = desc[v] or ""
		end
		self:commit(v, silent, choices[v], held)
		return self
	end

	el.Control = area
	el:Set(p.Value or lo, true)
	if not position then
		el:Set(lo, true)
	end
	lens.refresh = draw
	local scroll = p.ScrollFrame or p.Parent
	if scroll and not scroll:IsA("ScrollingFrame") then
		scroll = nil
	end
	local wasScrolling
	local function restoreScroll()
		if scroll and wasScrolling ~= nil then
			scroll.ScrollingEnabled = wasScrolling
			wasScrolling = nil
		end
	end
	ui.s:own(restoreScroll)
	local function drag(point, first)
		if el.Disabled then
			return
		end
		local t = math.clamp((point.X - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local index = math.min(hi, 1 + math.floor(t * hi))
		-- A stationary press stays centered. Sliding follows the pointer between detents.
		moveTo(first and x(index) or math.clamp(t, x(lo), x(hi)))
		if index ~= el.Value then
			el:Set(index)
		end
	end
	ui:drag(
		area,
		function(point)
			if el.Disabled then
				return false
			end
			if Gui.SelectedObject == area then
				Gui.SelectedObject = nil
			end
			if scroll then
				wasScrolling = scroll.ScrollingEnabled
				scroll.ScrollingEnabled = false
			end
			lift(true)
			drag(point, true)
		end,
		drag,
		function(cancelled)
			restoreScroll()
			lift(false)
			el:flush()
			moveTo(x(el.Value))
			if not cancelled and not el.Disabled and p.OnCommit then
				p.OnCommit(el.Value)
			end
		end
	)
	ui.s:on(UIS.InputBegan, function(i)
		if
			el.Disabled
			or el.Window.FocusRoot
			or not el.Window.Selected
			or not area:IsDescendantOf(el.Window.Selected.Page)
			or not el.Window.Selected.Page.Visible
			or Gui.SelectedObject ~= area
			or UIS:GetFocusedTextBox()
			or not el.Window.Opened
		then
			return
		end
		local key = i.KeyCode.Name
		local amount = step > 0 and step or (hi - lo) / (UIS:IsKeyDown(Enum.KeyCode.LeftShift) and 1000 or 100)
		if key == "Home" then
			el:Set(lo)
		elseif key == "End" then
			el:Set(hi)
		elseif key == "Left" or key == "Down" or key == "DPadLeft" then
			el:Set(el.Value - amount)
		elseif key == "Right" or key == "Up" or key == "DPadRight" then
			el:Set(el.Value + amount)
		end
	end)
end
-- The basic V2 field commits on blur. Its width is independent of text length.
function Fields.inlineInput(el, p)
	local ui = el.UI
	local bg = ui:frame(el.Frame.Right, "Field", F(120, 32), nil, "Base", T.Radius.Field)
	local box = ui:text(bg, tostring(p.Value or ""), U(1, -20, 1, 0), F(10, 0), "Body", "Ink", false, "TextBox")
	box.Name = "Input"
	box.ClipsDescendants = true
	box.PlaceholderText = p.Placeholder or "Enter..."
	local stroke = ui:line(bg, "Accent", 1)
	local function fit()
		local w = el.Frame.AbsoluteSize.X / math.max(0.1, p.Creator.UIScale)
		bg.Size = F(math.clamp(math.floor(w * 0.48), 98, 244), math.min(ui.hit, 34))
	end
	ui.s:on(el.Frame:GetPropertyChangedSignal("AbsoluteSize"), fit)
	fit()
	el.Control = box
	el.Placeholder = box.PlaceholderText
	el.OnChange = p.OnChange
	el.Value = box.Text
	function el:Set(value, noText, enter)
		local v = tostring(value or "")
		if not noText and box.Text ~= v then
			box.Text = v
		end
		local changed = self.Value ~= v
		self.Value = v
		if self.OnChange then
			self.OnChange(v, enter == true)
		end
		if changed and p.Config then
			p.Config:SaveChanges(p)
		end
		return self
	end
	ui.s:on(box.Focused, function()
		stroke.Transparency = 0.36
	end)
	ui.s:on(box.FocusLost, function(enter)
		stroke.Transparency = 1
		el:Set(box.Text, true, enter)
	end)
end

function Fields.input(el, p)
	local ui = el.UI
	local multi = p.Multiline or p.AutoResize
	local h = multi and (p.Height or 70) or ui.hit
	local extra = (p.Counter or p.Validate) and 22 or 0
	local f = el:wide(h + extra + 6)
	el.TitleFrame.Size = U(1, -16, 0, 24)
	local bg = ui:frame(f, "Field", U(1, 0, 0, h), F(0, 2), "Base", T.Radius.Field)
	local stroke = ui:line(bg, "Accent", 1)
	local left = p.LeadingIcon and 35 or 10
	local right = p.Clearable and ui.hit or 8
	if p.LeadingIcon then
		ui:icon(bg, p.LeadingIcon, 16, U(0, 10, 0.5, -8), "Muted")
	end
	if p.TrailingIcon then
		ui:icon(bg, p.TrailingIcon, 16, U(1, -right - 22, 0.5, -8), "Muted")
		right += 26
	end
	local box = ui:text(bg, "", U(1, -left - right, 1, -8), F(left, 4), "Body", "Ink", false, "TextBox")
	box.Name = "Input"
	box.ClipsDescendants = true
	box.ClearTextOnFocus = false
	box.PlaceholderText = p.Placeholder or ""
	box.MultiLine = multi or false
	box.TextWrapped = multi or false
	if multi then
		box.TextYAlignment = Enum.TextYAlignment.Top
	end
	local mask
	if p.Password then
		box.TextTransparency = 1
		mask = ui:text(bg, "", box.Size, box.Position, "Body")
	end
	local clear
	if p.Clearable then
		clear = ui:button(bg, "Clear", F(ui.hit, ui.hit), U(1, -ui.hit, 0.5, -ui.hit / 2), function()
			if not el.Disabled then
				el:Set("")
				box:CaptureFocus()
			end
		end, nil, "x")
	end
	local errorLabel = ui:text(f, "", U(1, p.Counter and -85 or 0, 0, 20), U(0, 0, 1, -21), "Caption", "Danger")
	local count = ui:text(f, "", F(82, 20), U(1, -82, 1, -21), "Caption", "Muted")
	count.TextXAlignment = Enum.TextXAlignment.Right
	local focused, invalid
	local function focus()
		local active = box:IsFocused()
		if focused == active and invalid == (el.Error ~= nil) then
			return
		end
		focused, invalid = active, el.Error ~= nil
		stroke.Transparency = (invalid or focused) and 0 or 1
		ui:paint(stroke, "Color", el.Error and "Danger" or "Accent")
		ui:spring("focus", stroke.Thickness, box:IsFocused() and 1.7 or 1, function(v)
			stroke.Thickness = v
		end, "Quick")
	end
	local writing = false
	function el:Set(v, silent, editing)
		v = Fields.limit(tostring(v or ""), p.MaxLength)
		if box.Text ~= v then
			writing = true
			box.Text = v
			writing = false
		end
		if clear then
			clear.Visible = v ~= "" and not el.Disabled
		end
		if mask then
			mask.Text = v == "" and box.PlaceholderText or string.rep("•", utf8.len(v) or 0)
		end
		self.Error = p.Validate and p.Validate(v) or nil
		errorLabel.Text = self.Error or ""
		if p.Counter then
			count.Text = tostring(utf8.len(v)) .. (p.MaxLength and " / " .. p.MaxLength or "")
		end
		focus()
		self:commit(v, silent, nil, editing)
		return self
	end
	ui.s:on(box:GetPropertyChangedSignal("Text"), function()
		if not writing and box.Text ~= el.Value then
			el:Set(box.Text, false, true)
		end
	end)
	ui.s:on(box.Focused, focus)
	ui.s:on(box.FocusLost, function(enter)
		if box.Text ~= el.Value then
			el:Set(box.Text, false, true)
		end
		el:flush()
		focus()
		if enter and not el.Error and p.OnSubmit then
			p.OnSubmit(el.Value)
		end
	end)
	if p.AutoResize then
		ui.s:on(box:GetPropertyChangedSignal("TextBounds"), function()
			local height = math.clamp(box.TextBounds.Y + 18, ui.hit, p.MaxHeight or 154)
			if height == bg.Size.Y.Offset then
				return
			end
			bg.Size = U(1, 0, 0, height)
			el:height(height + extra + 6)
		end)
	end
	el.Control = box
	el:Set(p.Value or "", true)
end
return Fields
