local NativeSlider = require(script.Parent.Parent.ui.Slider)
local Fields = require(script.Parent.Parent.Parent.modules.Fields)
local spec = require(script.Parent.Parent.Parent.modules.Tokens).Slider
local SliderElement = {}

function SliderElement:New(Properties)
	local Slider = require(script.Parent).Element:New(Properties)
	if Properties.Mode == "Segmented" or Properties.Mode == "Radio" then
		Fields.segmented(Slider, Properties)
		return Slider
	end

	local p = table.clone(Properties)
	p.DisabledProvider = function()
		return Slider.Disabled
	end
	local labels = p.Labels or p.Options
	if p.Mode == "Effort" then
		labels = labels or { "Low", "Medium", "High", "Ultra" }
	end
	local wide = labels ~= nil or p.NumericInput or p.Mode == "Continuous" or p.Step == 0
	p.ScrollFrame = p.ScrollFrame or p.Parent
	local output, help
	local stops = {}
	local ui = Slider.UI
	if wide then
		if labels then
			assert(#labels >= 2, "Slider requires at least two labels")
			p.Min, p.Max, p.Step = 1, #labels, 1
			p.Value = tonumber(p.Value) or table.find(labels, p.Value) or 1
			p.AutoSensitivity = false
		else
			p.Step = p.Step or 0
			p.Value = p.Value or p.Min or 0
		end
		local detail = p.Descriptions and 30 or 0
		local slot = Slider:wide(ui.hit + (labels and 22 or 0) + detail)
		p.Parent = slot
		p.TrackSlot = true
		p.Labels = labels
		p.Width = UDim.new(1, 0)
		p.IsLabel = false
		p.IsLabelOnBar = false
		Slider.TitleFrame.Size = UDim2.new(1, labels and -76 or -94, 0, 24)
		if not p.NumericInput or labels then
			output = ui:text(slot, "", UDim2.fromOffset(72, 24), UDim2.new(1, -72, 0, -28), "Label", "Ink")
			output.TextXAlignment = Enum.TextXAlignment.Right
		end
		if p.Descriptions then
			help = ui:text(slot, "", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 1, -30), "Caption", "Muted")
			help.TextWrapped = true
			help.TextTruncate = Enum.TextTruncate.None
		end
	else
		Slider.Frame.Right.Visible = true
		p.Parent = Slider.Frame.Right
		p.Parent.UIPadding.PaddingRight = UDim.new(0, 8)
		p.Parent.UIPadding.PaddingLeft = UDim.new(0, 8)
		if p.FullWidth then
			-- Resolve the parent first. A scale-sized rail cannot size its own parent.
			p.Parent.AutomaticSize = Enum.AutomaticSize.None
			p.IsLabel = false
		elseif p.IsLabel == nil then
			p.IsLabel = not p.IsTooltip and not p.IsLabelOnBar
		end
	end

	local function display(v)
		Slider.Value = v
		if output then
			output.Text = labels and labels[v] or string.format("%.6g", v) .. (p.Suffix or "")
		end
		if help then
			help.Text = p.Descriptions[v] or ""
		end
		for i, label in ipairs(stops) do
			ui:paint(label, "TextColor3", i == v and "Ink" or "Muted")
		end
	end
	p.OnChange = function(v)
		display(v)
		if Properties.OnChange then
			if labels then
				Properties.OnChange(v, labels[v])
			else
				Properties.OnChange(v)
			end
		end
	end
	local component = NativeSlider:New(p)
	Slider.Control = component.HolderFrame._Instance
	Slider.BarFrame = component.BarFrame
	Slider.LineFrame = component.LineFrame
	Slider.ValueBox = component.ValueBox
	if not wide then
		Slider.Control.Size = UDim2.new(p.FullWidth and 1 or 0, 0, 0, ui.hit)
		if p.FullWidth then
			Slider.Control.AutomaticSize = Enum.AutomaticSize.None
		elseif not p.Width then
			-- Keep room for the name and value when the window narrows.
			local function fit()
				local width = Slider.Frame.AbsoluteSize.X / p.Creator.UIScale
				local available = math.min(width / 2, width - spec.LabelSpace)
				local length = math.clamp(math.round(available), spec.MinInlineWidth, component.Width.Offset)
				component.LineFrame.Size = UDim2.fromOffset(length, component.Thickness)
			end
			ui.s:on(Slider.Frame:GetPropertyChangedSignal("AbsoluteSize"), fit)
			fit()
		end
	end
	for _, key in ipairs({
		"AccentColor",
		"SecondaryColor",
		"BarColor",
		"IsLabel",
		"IsLabelOnBar",
		"IsTooltip",
		"IsTooltipOnBottom",
		"AutoSensitivity",
		"Width",
		"Thickness",
		"OnChange",
		"Step",
		"Min",
		"Max",
	}) do
		Slider[key] = component[key]
	end
	function Slider:Set(value, flag)
		if labels then
			value = tonumber(value) or table.find(labels, value)
		end
		if type(value) ~= "number" or value ~= value then
			return self
		end
		component:Set(value, not wide and flag, wide and flag)
		display(component.Value)
		return self
	end
	function Slider:SetMin(value)
		if not labels then
			component:SetMin(value)
			self.Min = component.Min
		end
		return self
	end
	function Slider:SetMax(value)
		if not labels then
			component:SetMax(value)
			self.Max = component.Max
		end
		return self
	end
	if labels then
		for i, text in ipairs(labels) do
			local t = (i - 1) / (#labels - 1)
			local inset = (i == 1 or i == #labels) and 0 or math.round((0.5 - t) * component.BarFrame.Size.X.Offset)
			local label = ui:text(
				Slider.Slot,
				text,
				UDim2.new(1 / #labels, (i == 1 or i == #labels) and -6 or 0, 0, 25),
				UDim2.new(t, inset, 0, ui.hit - 3),
				"Caption",
				"Muted",
				true,
				"TextButton"
			)
			label.AnchorPoint = Vector2.new((i == 1 or i == #labels) and t or 0.5, 0)
			label.TextXAlignment = if i == 1
				then Enum.TextXAlignment.Left
				elseif i == #labels then Enum.TextXAlignment.Right
				else Enum.TextXAlignment.Center
			label.AutoButtonColor = false
			ui.s:on(label.Activated, function()
				if not Slider.Disabled then
					Slider:Set(i)
				end
			end)
			stops[i] = label
		end
		if p.ShortLabels then
			Slider:responsive(function(narrow)
				for i, label in ipairs(stops) do
					label.Text = (narrow and p.ShortLabels[i]) or labels[i]
				end
			end)
		end
	end
	display(component.Value)
	return Slider
end
return SliderElement
