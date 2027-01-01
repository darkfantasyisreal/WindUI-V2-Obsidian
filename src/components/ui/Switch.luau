local Creator = require(script.Parent.Parent.Parent.modules.creator)
local Types = require(script.Parent.Parent.Parent.types)

type SwitchModuleType = {
	New: (self: SwitchModuleType, Properties: Types.SwitchComponentPropertiesType) -> Types.SwitchComponentType,
}

local SwitchModule: SwitchModuleType = {
	New = nil,
}

local BorderModule = require(script.Parent.Border)
local spec = require(script.Parent.Parent.Parent.modules.Tokens).Switch

function SwitchModule:New(Properties)
	local scopeUI = (Properties.ScopeUI or Properties.Window.UI):child()
	local Switch: Types.SwitchComponentType = {
		Title = Properties.Title or "Switch",
		Content = Properties.Content,

		Value = Properties.Value or false,

		IsLabel = Properties.IsLabel or false,

		EnabledAccentColor = Properties.EnabledAccentColor or "SwitchEnabled",
		DisabledAccentColor = Properties.DisabledAccentColor or "SwitchDisabled",
		EnabledBarColor = Properties.EnabledBarColor or "SwitchBarEnabled",
		DisabledBarColor = Properties.DisabledBarColor or "SwitchBarDisabled",
		EnabledLabelColor = Properties.EnabledLabelColor or "SwitchLabelEnabled",
		DisabledLabelColor = Properties.DisabledLabelColor or "SwitchLabelDisabled",

		OnSwitch = Properties.OnSwitch,

		Set = nil,
	}

	local BarXPos = Properties.Value and 1 or 0 -- 0-1

	local BarSize = not Properties.Window.IsFlat
			and UDim2.new(0, math.round(20.8 * Creator.GlobalScale), 0, math.round(13 * Creator.GlobalScale))
		or UDim2.new(0, math.round(13 * Creator.GlobalScale), 0, math.round(13 * Creator.GlobalScale))
	local Background = Creator:DynamicShape(999, "Squircle", {
		Size = UDim2.new(1, 0, 1, 0),
		--Image = Image,
		BackgroundTransparency = 1,
		ThemeTag = {
			ImageColor3 = Switch.Value and Switch.EnabledBarColor or Switch.DisabledBarColor,
		},
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Name = "Background",
		ImageTransparency = 0, -- 0.88
	}, nil, nil, false, nil, Vector2.new(BarSize.X.Offset, BarSize.Y.Offset), false)

	local Bar = Creator:New("ImageLabel", {
		Size = BarSize,
		--Image = Image,
		BackgroundTransparency = 1,
		--[[ThemeTag = {
			ImageColor3 = Switch.Value and Switch.EnabledBarColor or Switch.DisabledBarColor,
		},]]

		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(Switch.Value and 1 or 0, 0, 0.5, 0),
		Name = "Bar",
		--ImageTransparency = 0, -- 0.65
		ImageTransparency = 1,
	}, {
		--Creator:New("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Creator:New("UIShadow", {
			BlurRadius = UDim.new(0, 10),
			Offset = UDim2.new(0, 0, 0, 3),
			ThemeTag = {
				Color = "SwitchShadowHidden",
			},
		}),

		--

		Creator:New("UIScale", {
			Scale = 1, --1.67
		}),
		Creator:DynamicShape(999, "Squircle", {
			Size = UDim2.new(1, 0, 1, 0),
			--Image = Image,
			BackgroundTransparency = 1,
			ThemeTag = {
				ImageColor3 = "Element",
			},
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Name = "GlassSSBackground",
			ImageTransparency = 0, -- 0.65
			Visible = Properties.Window.IsRefraction,
		}, nil, nil, false, nil, Vector2.new(BarSize.X.Offset, BarSize.Y.Offset), false),
		Creator:New("ImageLabel", {
			--Name = "GlassSS",
			Name = "Refraction",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			--Visible = Properties.Window.Radius > 0,
			Visible = Properties.Window.IsRefraction,
			ThemeTag = {
				ImageColor3 = Switch.Value and Switch.EnabledAccentColor or Switch.DisabledAccentColor,
			},
		}),
		Background,

		--BarBorder,
	})

	local BarBorder = not Properties.Window.IsFlat
			and Creator.EditableSupported
			and BorderModule:New({
				IsSlice = false,
				IsChange = false,
				Size = Vector2.new(BarSize.X.Offset * (1 + spec.Lift), BarSize.Y.Offset * (1 + spec.Lift)),
				IsTransparent = true,
				Parent = Bar,
			})
		or nil

	local LabelOffIcon
	local LabelOnIcon

	if Switch.IsLabel then
		LabelOffIcon = Creator.IconsModule:GetImage({
			Icon = "lucide:minus",
			IconSize = math.round(7 * Creator.GlobalScale),
			IconTheme = Switch.DisabledLabelColor,
		})
		LabelOffIcon.Rotation = 90
		LabelOffIcon.AnchorPoint = Vector2.new(0, 0.5)
		LabelOffIcon.Position = UDim2.new(
			0,
			((math.round(16 * Creator.GlobalScale) - math.round(8 * Creator.GlobalScale)) / 2)
				- (Properties.Window.IsFlat and 2 or 0),
			0.5,
			0
		)

		LabelOnIcon = Creator.IconsModule:GetImage({
			Icon = "lucide:circle",
			IconSize = math.round(7 * Creator.GlobalScale),
			IconTheme = Switch.DisabledLabelColor,
		})
		LabelOnIcon.AnchorPoint = Vector2.new(1, 0.5)
		LabelOnIcon.Position = UDim2.new(
			1,
			-((math.round(16 * Creator.GlobalScale) - math.round(8 * Creator.GlobalScale)) / 2)
				+ (Properties.Window.IsFlat and 2 or 0),
			0.5,
			0
		)
	end

	local Accent = Creator:DynamicShape(Properties.Window.Radius, "Squircle", {
		Size = UDim2.new(
			0,
			not Properties.Window.IsFlat and math.round(36.5 * Creator.GlobalScale)
				or math.round((36.5 - (20.8 - 13) - 1 - 2) * Creator.GlobalScale),
			0,
			math.round(16 * Creator.GlobalScale)
		),
		ThemeTag = {
			ImageColor3 = Switch.Value and Switch.EnabledAccentColor or Switch.DisabledAccentColor,
		},
		Parent = Properties.Parent,
	}, {
		--[[Creator:New("UIPadding", {
			PaddingLeft = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 2),
		}),]]

		LabelOffIcon,
		LabelOnIcon,

		Creator:New("Frame", {
			Size = UDim2.new(
				0,
				(
					not Properties.Window.IsFlat and math.round(36.5 * Creator.GlobalScale)
					or math.round((36.5 - (20.8 - 13) - 1 - 2) * Creator.GlobalScale)
				)
					- BarSize.X.Offset
					- 4,
				1,
				0
			),
			Name = "BarHolder",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
		}, {
			Bar,
		}),
	}, true)

	Switch.BarFrame = Bar
	Switch.Control = Accent._Instance
	local layers = table.clone(Properties.RefractionLayers or {})
	table.insert(layers, Accent._Instance)
	local preview = Switch.Value

	function Switch:Set(NewValue, IsOnlyColor)
		if IsOnlyColor and preview == NewValue then
			return self
		end
		preview = NewValue
		local changed = NewValue ~= self.Value
		local AccentColor
		local BarColor
		--local BarGlassSSColor
		local RefractionColorColor
		local LabelOffColor
		local LabelOnColor

		if not IsOnlyColor then
			if self.OnSwitch and NewValue ~= self.Value then
				self.OnSwitch(NewValue)
			end

			self.Value = NewValue
			BarXPos = NewValue and 1 or 0
		end

		if NewValue then
			AccentColor = Creator.ThemeModule:SetThemeTag(Accent, "ImageColor3", Switch.EnabledAccentColor)
			--BarGlassSSColor = Creator.ThemeModule:SetThemeTag(Bar.GlassSS, "ImageColor3", Switch.EnabledAccentColor)
			RefractionColorColor =
				Creator.ThemeModule:SetThemeTag(Bar.Refraction, "ImageColor3", Switch.EnabledAccentColor)
			BarColor = Creator.ThemeModule:SetThemeTag(Background, "ImageColor3", Switch.EnabledBarColor)
			if LabelOffIcon then
				LabelOffColor = Creator.ThemeModule:SetThemeTag(LabelOffIcon, "ImageColor3", Switch.EnabledLabelColor)
			end
			if LabelOnIcon then
				LabelOnColor = Creator.ThemeModule:SetThemeTag(LabelOnIcon, "ImageColor3", Switch.EnabledLabelColor)
			end
		else
			AccentColor = Creator.ThemeModule:SetThemeTag(Accent, "ImageColor3", Switch.DisabledAccentColor)
			--BarGlassSSColor = Creator.ThemeModule:SetThemeTag(Bar.GlassSS, "ImageColor3", Switch.DisabledAccentColor)
			RefractionColorColor =
				Creator.ThemeModule:SetThemeTag(Bar.Refraction, "ImageColor3", Switch.DisabledAccentColor)
			BarColor = Creator.ThemeModule:SetThemeTag(Background, "ImageColor3", Switch.DisabledBarColor)
			if LabelOffIcon then
				LabelOffColor = Creator.ThemeModule:SetThemeTag(LabelOffIcon, "ImageColor3", Switch.DisabledLabelColor)
			end
			if LabelOnIcon then
				LabelOnColor = Creator.ThemeModule:SetThemeTag(LabelOnIcon, "ImageColor3", Switch.DisabledLabelColor)
			end
		end

		Creator.TweenModule
			:Tween(Accent, 0.12, { ImageColor3 = AccentColor.Color, ImageTransparency = AccentColor.Transparency })
			:Play()
		--[[Creator.TweenModule
			:Tween(Bar.GlassSS, 0.34, {
				ImageColor3 = BarGlassSSColor.Color,
				ImageTransparency = BarGlassSSColor.Transparency,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()]]
		Creator.TweenModule
			:Tween(Bar.Refraction, 0.34, {
				ImageColor3 = RefractionColorColor.Color,
				ImageTransparency = RefractionColorColor.Transparency,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()

		--Creator.TweenModule:Tween(Bar, 0.18, {  }):Play()
		if not IsOnlyColor then
			if BarBorder then
				Creator.TweenModule:Tween(BarBorder.BlackBorder, 0.18, { ImageTransparency = 1 }):Play()
				Creator.TweenModule:Tween(BarBorder.WhiteBorder, 0.18, { ImageTransparency = 1 }):Play()
				Creator.TweenModule:Tween(BarBorder.BlackShade, 0.18, { ImageTransparency = 1 }):Play()
				Creator.TweenModule:Tween(BarBorder.WhiteShade, 0.18, { ImageTransparency = 1 }):Play()
			end

			Creator.TweenModule
				:Tween(Background, 0.34, {
					ImageColor3 = BarColor.Color,
					ImageTransparency = BarColor.Transparency,
				}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				:Play()
			Creator.TweenModule:Tween(Bar, scopeUI:reduced() and 0 or spec.Duration, {
				Position = UDim2.new(BarXPos, 0, 0.5, 0),
				Size = BarSize,
			}, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
		end

		if LabelOffIcon then
			Creator.TweenModule
				:Tween(
					LabelOffIcon,
					0.12,
					{ ImageColor3 = LabelOffColor.Color, ImageTransparency = LabelOffColor.Transparency }
				)
				:Play()
		end
		if LabelOnIcon then
			Creator.TweenModule
				:Tween(
					LabelOnIcon,
					0.12,
					{ ImageColor3 = LabelOnColor.Color, ImageTransparency = LabelOnColor.Transparency }
				)
				:Play()
		end

		if Properties.Config and not IsOnlyColor and changed then
			Properties.Config:SaveChanges(Properties)
		end

		return self
	end

	-- Keep the original V2 geometry and release curve. Only a held thumb refracts.
	scopeUI.s:on(Bar.Destroying, function()
		scopeUI.s:destroy()
	end)
	if Properties.Window.IsFlat then
		scopeUI.s:on(Accent.Activated, function()
			if not Properties.Disabled then
				Switch:Set(not Switch.Value)
			end
		end)
		return Switch
	end
	local lens, press = scopeUI:thumb(Bar, layers, false)
	local scroll = Properties.ScrollFrame
	if scroll and not scroll:IsA("ScrollingFrame") then
		scroll = nil
	end
	local startX, startPos, wasScrolling, moved
	local function unlock()
		if scroll and wasScrolling ~= nil then
			scroll.ScrollingEnabled = wasScrolling
			wasScrolling = nil
		end
	end
	scopeUI.s:own(unlock)
	scopeUI.s:on(Accent.Activated, function(input)
		if not Properties.Disabled and input and input.KeyCode == Enum.KeyCode.ButtonA then
			Switch:Set(not Switch.Value)
		end
	end)
	local function shadow(key)
		local c = Creator.ThemeModule:SetThemeTag(Bar.UIShadow, "Color", key)
		Creator.TweenModule:Tween(
			Bar.UIShadow,
			scopeUI:reduced() and 0 or 0.18,
			{ Color = c.Color, Transparency = c.Transparency }
		)
	end
	scopeUI:drag(Accent, function(point)
		if Properties.Disabled then
			return false
		end
		Creator.TweenModule:StopTween(Bar._Instance, "Position")
		Creator.TweenModule:StopTween(Bar._Instance, "Size")
		startX, startPos, moved = point.X, Bar.Position.X.Scale, false
		if scroll then
			wasScrolling = scroll.ScrollingEnabled ~= false
			scroll.ScrollingEnabled = false
		end
		press(true)
		Creator.TweenModule:Tween(
			Background,
			scopeUI:reduced() and 0 or 0.18,
			{ ImageTransparency = lens.sprite and 0.57 or lens.options.Enabled and 0.88 or 0.16 }
		)
		if BarBorder then
			for part, alpha in pairs({ BlackBorder = 0.9, WhiteBorder = 0.8, BlackShade = 0.78, WhiteShade = 0.78 }) do
				Creator.TweenModule:Tween(BarBorder[part], 0.18, { ImageTransparency = alpha })
			end
		end
		shadow("SwitchShadow")
	end, function(point)
		local delta = point.X - startX
		if not moved and math.abs(delta) < 3 then
			return
		end
		moved = true
		local width = math.max(1, Accent.BarHolder.AbsoluteSize.X)
		local x = startPos + delta / width
		BarXPos = math.clamp(x, 0, 1)
		Switch:Set(BarXPos >= 0.5, true)
		local w = width / Creator.UIScale
		local stretch = scopeUI:reduced() and 0 or Creator:GetStretch(x, w)
		Bar.Position = UDim2.new(BarXPos + stretch / w * 0.36, 0, 0.5, 0)
		Bar.Size = BarSize + UDim2.fromOffset(math.abs(stretch) * 0.1, -math.abs(stretch) * 0.077)
		lens:Invalidate()
	end, function(cancelled)
		unlock()
		local nextValue = not Switch.Value
		if cancelled or Properties.Disabled then
			nextValue = Switch.Value
		elseif moved then
			nextValue = BarXPos >= 0.5
		end
		press(false)
		shadow("SwitchShadowHidden")
		Switch:Set(nextValue)
	end)
	return Switch
end

return SwitchModule
