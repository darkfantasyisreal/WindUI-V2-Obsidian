local Creator = require(script.Parent.Parent.Parent.modules.creator)
local Types = require(script.Parent.Parent.Parent.types)

type SliderModuleType = {
	New: (self: SliderModuleType, Properties: Types.SliderComponentPropertiesType) -> Types.SliderComponentType,
}

local SliderModule: SliderModuleType = {
	New = nil,
}

local Motion = require(script.Parent.Parent.Parent.modules.Motion)
local Tokens = require(script.Parent.Parent.Parent.modules.Tokens)
local spec = Tokens.Slider
local TooltipModule = require(script.Parent.Tooltip)

local function GetValuePos(Current, Min, Max)
	return Max > Min and (Current - Min) / (Max - Min) or 0
end

local function RoundToStep(Value, Min, Step, Max)
	if Value >= Max then
		return Max
	end
	if Step <= 0 then
		return Value
	end
	local Result = Min + math.round((Value - Min) / Step) * Step

	local Decimals = 0
	local ScaledStep = Step
	while math.abs(ScaledStep - math.round(ScaledStep)) > 1e-9 and Decimals < 10 do
		ScaledStep *= 10
		Decimals += 1
	end

	local Multiplier = 10 ^ Decimals

	return math.round(Result * Multiplier) / Multiplier
end

function SliderModule:New(Properties)
	local scopeUI = (Properties.ScopeUI or Properties.Window.UI):child()
	local labelled = Properties.IsLabelOnBar and Properties.IsBar ~= false
	local width = labelled and spec.LabelledWidth or spec.Width
	local barSize = Properties.BarSize
		or Vector2.new(math.round(width * Creator.GlobalScale), math.round(spec.Height * Creator.GlobalScale))
	local thickness = Properties.Thickness
		or (labelled and spec.LabelledThickness or math.round(3.5 * Creator.GlobalScale))
	-- A value label needs room for a legible number. Keep explicitly thin rails as conventional sliders.
	local enclosed = Properties.IsBar ~= false
		and thickness >= Tokens.Type.Caption + 2 * spec.Inset
		and (labelled or thickness >= barSize.Y)
	if enclosed then
		local gap = math.min(spec.Inset, math.floor(thickness / 8))
		barSize = Vector2.new(barSize.X, math.min(barSize.Y, thickness - 2 * gap))
	end
	local Slider: Types.SliderComponentType = {
		AccentColor = Properties.AccentColor or (enclosed and "SliderInsetFill" or "SliderAccent"),
		SecondaryColor = Properties.SecondaryColor or (enclosed and "SliderInsetTrack" or "SliderSecondary"),
		BarColor = Properties.BarColor or "SliderBar",
		LabelColor = Properties.LabelColor or "Placeholder",
		LabelOnBarColor = Properties.LabelOnBarColor or "SliderLabel",
		TooltipAccentColor = Properties.TooltipAccentColor or (Properties.AccentColor or "SliderAccent"),
		TooltipTitleColor = Properties.TooltipTitleColor or "PrimaryForeground",

		IsNoAnim = Properties.IsNoAnim or false,

		Width = Properties.Width or (Properties.FullWidth and UDim.new(1, 0) or UDim.new(0, spec.InlineWidth)),
		IsLabel = Properties.IsLabel or false,
		IsLabelOnBar = Properties.IsLabelOnBar or false,
		IsTooltip = Properties.IsTooltip or false,
		IsTooltipOnBottom = Properties.IsTooltipOnBottom or false,

		AutoSensitivity = Properties.AutoSensitivity ~= false,

		IsBar = Properties.IsBar ~= false,
		BarSize = barSize,

		Set = nil,
		SetMin = nil,
		SetMax = nil,

		Value = Properties.Value or 50,
		Min = Properties.Min or 0,
		Max = Properties.Max or 100,
		Step = Properties.Step or 1,

		Thickness = thickness,

		OnChange = Properties.OnChange,

		HolderFrame = nil,
		BarFrame = nil,
		LineFrame = nil,
	}

	local slot = Properties.TrackSlot
	local BarSize = UDim2.new(0, Slider.BarSize.X, 0, Slider.BarSize.Y)

	Slider.Step = math.max(0, Slider.Step)
	Slider.Value = math.clamp(RoundToStep(Slider.Value, Slider.Min, Slider.Step, Slider.Max), Slider.Min, Slider.Max)
	local BarXPos = GetValuePos(Slider.Value, Slider.Min, Slider.Max)

	local gutter = enclosed and math.floor((thickness - barSize.Y) / 2) or 0
	local inset = Slider.IsBar and barSize.X + 2 * gutter or 0
	local corner = UDim.new(Properties.Window.Radius == 0 and 0 or 0.5, 0)
	local function round()
		return Creator:New("UICorner", { CornerRadius = corner })
	end

	local TextBox = Creator:New(Slider.IsBar and (Slider.IsLabelOnBar and "TextLabel" or "TextBox") or "TextLabel", {
		Size = UDim2.new(0, 0, 1, 0),
		AutomaticSize = "X",
		Text = Slider.Value,
		TextSize = Slider.IsLabelOnBar and math.clamp(barSize.Y - 3, Tokens.Type.Caption, Tokens.Type.Label)
			or Tokens.Type.Body,
		FontFace = Slider.IsLabelOnBar and Creator:SetFont("SemiBold") or Creator:SetFont("Medium"),
		BackgroundTransparency = 1,
		TextXAlignment = "Right",
		TextYAlignment = "Center",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Visible = (Slider.IsLabelOnBar and true or Slider.IsLabel),
		ThemeTag = {
			TextColor3 = Slider.IsLabelOnBar and Slider.LabelOnBarColor or Slider.LabelColor,
		},
		ZIndex = 9999,
		Name = "Value",
	})
	local BarBackground = Creator:New("Frame", {
		Name = "Background",
		Size = UDim2.fromScale(1, 1),
		ThemeTag = { BackgroundColor3 = Slider.BarColor },
		ZIndex = 999,
	}, { round() })
	local shade = Creator:New("UIGradient", { Parent = BarBackground, Rotation = 90 })
	local function finish(name)
		local smoked = name == "Obsidian" and not Properties.BarColor
		shade.Color = ColorSequence.new(Color3.new(1, 1, 1), smoked and spec.Shade or Color3.fromHex("d5d7dc"))
	end
	finish(scopeUI.ctx.theme)
	scopeUI.ctx.finishes[BarBackground] = finish
	scopeUI.s:own(function()
		scopeUI.ctx.finishes[BarBackground] = nil
	end)

	local Bar = Creator:New("ImageLabel", {
		Name = "Bar",
		Size = BarSize,
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(BarXPos, 0, 0.5, 0),
		ImageTransparency = 1,
		ZIndex = 10,
	}, {
		round(),
		Creator:New("UIShadow", {
			ThemeTag = { Color = "StretchButtonShadow" },
			BlurRadius = UDim.new(0, enclosed and 2 or 7),
			Offset = UDim2.fromOffset(0, enclosed and 1 or 2),
			ShowBehindParent = false,
		}),
		Creator:New("UIScale", { Scale = 1 }),
		Creator:New("Frame", {
			Name = "Refraction",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
		}),
		Creator:New("Frame", {
			Name = "TooltipHolder",
			Size = UDim2.fromOffset(0, 0),
			Position = UDim2.new(0.5, 0, Slider.IsTooltipOnBottom and 1 or 0, Slider.IsTooltipOnBottom and 12 or -12),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
		}),
		BarBackground,
		Slider.IsLabelOnBar and TextBox or nil,
	})

	local Tooltip
	if Slider.IsTooltip then
		Tooltip = TooltipModule:New({
			Title = Slider.Value,
			Radius = Properties.Window.Radius ~= 0 and 999 or 0,
			Height = 28,
			MinWidth = 28 * 1.5,
			AccentColor = Slider.TooltipAccentColor,
			TitleColor = Slider.TooltipTitleColor,
			Scale = Properties.Window.IsFlat and 1 or 0.8,
			Parent = Bar:FindFirstChild("TooltipHolder"),
		})
		Tooltip.HolderFrame.Position = UDim2.new(0.5, 0, 0, 0)
		if Slider.IsTooltipOnBottom then
			Tooltip.TooltipFrame.Parent.CartoucheHolder.LayoutOrder = -999
			Tooltip.TooltipFrame.Parent.CartoucheHolder.Cartouche.Rotation = 180
			Tooltip.HolderFrame.AnchorPoint = Vector2.new(0.5, 0)
		end
	end

	-- Native rounded fills never depend on a loaded image or an offscreen mask.
	local AccentLine = Creator:New("Frame", {
		Name = "Fill",
		Position = UDim2.fromOffset(gutter, gutter),
		Size = UDim2.new(0, 0, 1, -2 * gutter),
		ThemeTag = { BackgroundColor3 = Slider.AccentColor },
		ZIndex = 1,
	}, { round() })
	local function railChild(name, height, depth)
		return Creator:New("Frame", {
			Name = name,
			Size = UDim2.new(1, -inset, 0, height),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			ZIndex = depth,
		})
	end
	local handle = railChild("BarHolder", math.round(16 * Creator.GlobalScale), 3)
	if Slider.IsBar then
		Bar.Parent = handle
	end
	local Line = Creator:New("Frame", {
		Name = "Line",
		Size = UDim2.new(Slider.Width.Scale, Slider.Width.Offset, 0, Slider.Thickness),
		ThemeTag = { BackgroundColor3 = Slider.SecondaryColor },
		ZIndex = 10,
	}, { round(), AccentLine, railChild("Content", 0, 2), handle })

	local Holder = Creator:New("Frame", {
		Name = "Slider",
		Size = slot and UDim2.new(1, 0, 0, scopeUI.hit) or UDim2.new(0, 0, 1, 0),
		AutomaticSize = slot and "None" or "X",
		Parent = Properties.Parent,
		Selectable = Slider.IsBar,
		BackgroundTransparency = 1,
	}, {
		not slot and Creator:New("UIListLayout", {
			FillDirection = "Horizontal",
			VerticalAlignment = "Center",
			HorizontalAlignment = "Right",
			Padding = UDim.new(0, spec.LabelGap),
		}) or nil,
		not Slider.IsLabelOnBar and TextBox or nil,
		Line,
	})
	if slot then
		Line.AnchorPoint = Vector2.new(0, 0.5)
		Line.Position = UDim2.fromScale(0, 0.5)
		-- Retain V2's original value editor outside the drag target.
		TextBox.Parent = Properties.Parent
		TextBox.AnchorPoint = Vector2.new(1, 0)
		TextBox.AutomaticSize = Enum.AutomaticSize.None
		TextBox.Size = UDim2.fromOffset(78, 24)
		TextBox.Position = UDim2.new(1, 0, 0, -28)
		TextBox.TextSize = 14
		TextBox.Visible = Properties.NumericInput == true and not Properties.Labels and Properties.Mode ~= "Effort"
		TextBox.ClearTextOnFocus = false
		scopeUI:paint(TextBox._Instance, "TextColor3", "Ink")
		scopeUI.s:on(TextBox.Focused, function()
			scopeUI:paint(TextBox._Instance, "TextColor3", "Accent")
		end)
		scopeUI.s:on(TextBox.FocusLost, function()
			scopeUI:paint(TextBox._Instance, "TextColor3", "Ink")
		end)
	end
	Slider.ValueBox = TextBox._Instance

	Slider.HolderFrame = Holder
	Slider.BarFrame = Bar
	Slider.LineFrame = Line
	scopeUI.s:on(Holder.Destroying, function()
		scopeUI.s:destroy()
	end)
	if not Slider.IsBar then
		scopeUI.s:own(function()
			Bar:Destroy()
		end)
	end

	local layers = table.clone(Properties.RefractionLayers or {})
	table.insert(layers, Line._Instance)
	table.insert(layers, AccentLine._Instance)
	local dots = {}
	local lens
	local function ResetDots()
		local count = Slider.Step > 0 and (Slider.Max - Slider.Min) / Slider.Step or 0
		if count < 1 or count > 10 then
			count = 0
		end
		-- Keep existing layers when bounds change so optical listeners stay valid.
		for i = 1, math.max(#dots, count > 0 and math.floor(count) + 1 or 0) do
			if not dots[i] then
				local side = math.clamp(Slider.Thickness - 2, 2, 4)
				dots[i] = Creator:New("Frame", {
					Name = "Dot",
					Size = UDim2.fromOffset(side, side),
					AnchorPoint = Vector2.new(0.5, 0.5),
					ThemeTag = { BackgroundColor3 = "SliderDots" },
					Parent = Line.Content,
				}, { round() })
				table.insert(layers, dots[i]._Instance)
			end
			dots[i].Visible = count > 0 and i - 1 <= count
			if dots[i].Visible then
				dots[i].Position = UDim2.fromScale((i - 1) / count, 0.5)
			end
		end
		if lens then
			lens:Invalidate()
		end
	end
	ResetDots()

	local position = BarXPos
	local function layout()
		-- Stretch inward at either end. The resting range remains the input coordinate system.
		local growth = enclosed and Bar.Size.X.Offset - barSize.X or 0
		local shift = math.round((0.5 - position) * growth)
		Bar.Position = UDim2.new(position, shift, 0.5, 0)
		AccentLine.Visible = position > 0
		local offset = math.round((0.5 - position) * inset) + shift - gutter
		AccentLine.Size = UDim2.new(position, position == 0 and 0 or offset, 1, -2 * gutter)
	end
	if enclosed then
		scopeUI.s:on(Bar:GetPropertyChangedSignal("Size"), layout)
	end
	local function move(v)
		position = math.clamp(v, 0, 1)
		layout()
	end
	local function setPosition(v, immediate)
		if Slider.IsNoAnim or immediate then
			Motion.cancel(scopeUI.s, "position")
			move(v)
		else
			scopeUI:spring("position", position, v, move)
		end
	end
	move(BarXPos)

	local dragInput, pendingSave
	local function flush()
		if pendingSave then
			pendingSave = false
			Properties.Config:SaveChanges(Properties)
		end
	end
	scopeUI.s:own(flush)
	function Slider:Set(NewValue, IsNoAnim, Silent)
		local previous = self.Value
		self.Value = math.clamp(RoundToStep(NewValue, self.Min, self.Step, self.Max), self.Min, self.Max)
		TextBox.Text = tostring(Slider.Value)

		if Tooltip then
			Tooltip.TooltipFrame.Title.Text = Slider.Value
		end

		setPosition(GetValuePos(Slider.Value, Slider.Min, Slider.Max), IsNoAnim)

		if Silent or (slot and self.Value == previous) then
			return self
		end
		if self.OnChange then
			self.OnChange(self.Value)
		end

		if Properties.Config then
			pendingSave = true
			if not dragInput then
				flush()
			end
		end

		return self
	end

	function Slider:SetMin(NewMin)
		self.Min = math.min(NewMin, self.Max)
		ResetDots()
		self:Set(self.Value)

		return self
	end

	function Slider:SetMax(NewMax)
		self.Max = math.max(NewMax, self.Min)
		ResetDots()
		self:Set(self.Value)

		return self
	end

	if Slider.IsBar and TextBox.Visible and not Slider.IsLabelOnBar then
		scopeUI.s:on(TextBox.FocusLost, function(EnterPressed)
			if TextBox.Text and tonumber(TextBox.Text) then
				Slider:Set(tonumber(TextBox.Text) or Slider.Value)
			else
				TextBox.Text = tostring(Slider.Value)
			end
		end)
	end

	if Slider.IsBar then
		local input = Creator.Services.UserInputService
		local gui = Creator.Services.GuiService
		scopeUI.s:on(input.InputBegan, function(event)
			if
				gui.SelectedObject ~= Holder._Instance
				or input:GetFocusedTextBox()
				or Properties.Window.FocusRoot
				or not Properties.Window.Opened
				or (Properties.DisabledProvider and Properties.DisabledProvider())
			then
				return
			end
			local page = Properties.Window.Selected
			if not page or not Holder:IsDescendantOf(page.Page) then
				return
			end
			local key = event.KeyCode.Name
			local step = Slider.Step > 0 and Slider.Step
				or (Slider.Max - Slider.Min) / (input:IsKeyDown(Enum.KeyCode.LeftShift) and 1000 or 100)
			if key == "Left" or key == "Down" or key == "DPadLeft" then
				Slider:Set(Slider.Value - step)
			elseif key == "Right" or key == "Up" or key == "DPadRight" then
				Slider:Set(Slider.Value + step)
			elseif key == "Home" then
				Slider:Set(Slider.Min)
			elseif key == "End" then
				Slider:Set(Slider.Max)
			end
		end)
		local press, pull
		lens, press, pull = scopeUI:thumb(Bar, layers, Properties.Window.IsFlat, true, enclosed)
		local startX, startValue, wasScrolling
		local lastX, lastTime, grabOffset
		local scroll = Properties.ScrollFrame
		if scroll and not scroll:IsA("ScrollingFrame") then
			scroll = nil
		end
		local function disabled()
			return Properties.DisabledProvider and Properties.DisabledProvider()
		end
		local function lift(down)
			if Slider.IsNoAnim or Properties.Window.IsFlat then
				return
			end
			press(down)
			if Slider.IsLabelOnBar and Tooltip then
				TextBox.Visible = not down
			end
		end
		local listeners
		local function unlock()
			if listeners then
				listeners:destroy()
				listeners = nil
			end
			if dragInput then
				Creator:RemoveInput(dragInput)
				dragInput = nil
				if scroll then
					scroll.ScrollingEnabled = wasScrolling
				end
			end
		end
		scopeUI.s:own(unlock)
		local function release(cancelled)
			if not dragInput then
				return
			end
			unlock()
			flush()
			lift(false)
			if Tooltip then
				Tooltip:Hide()
			end
			if not cancelled and not disabled() and Properties.OnCommit then
				Properties.OnCommit(Slider.Value)
			end
		end

		local function update(event, first)
			local x = Creator:GetCursor(event).X
			local width = math.max(1, handle.AbsoluteSize.X)
			-- Preserve the contact point when grabbing either end of the
			-- capsule. Stretch changes the visual bounds, never the input range.
			if first then
				local delta = x - (handle.AbsolutePosition.X + position * width)
				grabOffset = math.abs(delta) <= Bar.AbsoluteSize.X / 2 and delta or 0
			end
			x -= grabOffset
			local span = Slider.Max - Slider.Min
			local target = Slider.Min + math.clamp((x - handle.AbsolutePosition.X) / width, 0, 1) * span
			if not first and Slider.AutoSensitivity and Slider.Step > 0 and span / Slider.Step > width then
				target = startValue + (x - startX) * Slider.Step
				if x <= handle.AbsolutePosition.X then
					target = Slider.Min
				end
				if x >= handle.AbsolutePosition.X + width then
					target = Slider.Max
				end
			end
			local value = math.clamp(RoundToStep(target, Slider.Min, Slider.Step, Slider.Max), Slider.Min, Slider.Max)
			if value ~= Slider.Value then
				Slider:Set(value, true)
			else
				setPosition(GetValuePos(value, Slider.Min, Slider.Max), true)
			end
			if first then
				startX, startValue = x, value
			elseif not Slider.IsNoAnim then
				local elapsed = math.max(1 / 120, Motion.clock - lastTime)
				pull((x - lastX) / elapsed, GetValuePos(value, Slider.Min, Slider.Max))
			end
			lastX, lastTime = x, Motion.clock
			lens:Invalidate()
		end
		scopeUI.s:on(Holder.InputBegan, function(event)
			if disabled() or dragInput or not Creator:IsInputClick(event) or Creator:IsInputExist(event) then
				return
			end
			-- Tapping the inline value must not jump the thumb to the minimum.
			if
				not slot
				and Slider.IsLabel
				and not Slider.IsLabelOnBar
				and Creator:GetCursor(event).X < Line.AbsolutePosition.X
			then
				return
			end
			dragInput = Creator:AddInput(event)
			if not dragInput then
				return
			end
			if gui.SelectedObject == Holder._Instance then
				gui.SelectedObject = nil
			end
			if scroll then
				wasScrolling = scroll.ScrollingEnabled
				scroll.ScrollingEnabled = false
			end
			lift(true)
			if Tooltip then
				Tooltip:Show()
			end
			listeners = scopeUI:child().s
			listeners:on(input.InputChanged, function(event)
				if dragInput and Creator:IsInputMove(event) and Creator:CompareInputs(dragInput, event) then
					if disabled() then
						release(true)
					else
						update(event, false)
					end
				end
			end)
			listeners:on(input.InputEnded, function(event)
				if Creator:IsInputClick(event) and Creator:CompareInputs(dragInput, event) then
					release(event.UserInputState == Enum.UserInputState.Cancel)
				end
			end)
			listeners:on(input.WindowFocusReleased, function()
				release(true)
			end)
			update(event, true)
		end)
	end

	return Slider
end

return SliderModule
