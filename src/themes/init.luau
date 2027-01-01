local Types = require(script.Parent.types)

return function(Creator: Types.CreatorType)
	local Themes = {}

	for _, Theme in next, script:GetChildren() do
		if Theme.Name ~= "Fallbacks" then
			Themes[Theme.Name] = require(Theme)(Creator)
		end
	end

	local tokens = require(script.Parent.modules.Tokens)
	for _, name in ipairs({ "Obsidian", "LiquidGlass", "HighContrast" }) do
		local p = tokens.Themes[name]
		local theme = table.clone(Themes.Dark)
		for key, color in pairs({
			Background = p.Base,
			Foreground = p.Ink,
			Panel = p.Panel,
			Element = p.Field,
			Element2 = p.Base,
			ElementContent = p.Muted,
			Tab = p.Selected,
			TabIcon = p.Accent,
			SliderAccent = p.Accent,
			SliderSecondary = name == "HighContrast" and Color3.fromHex("616161") or p.Line,
			SwitchEnabled = name == "HighContrast" and p.Accent or p.Accent:Lerp(p.OnAccent, 0.42),
			SliderDots = p.Ink,
			SwitchDisabled = p.Line,
			TagAccent = p.Selected,
			TagTitle = p.Accent,
			TagIcon = p.Accent,
			StretchButton2 = p.Base,
			StretchButtonForeground = p.Ink,
			TabHiddenIcon = p.Muted,
			TabHiddenTitle = p.Muted,
			TabTitle = p.Ink,
			Primary = p.Accent,
			PrimaryForeground = p.OnAccent,
			SecondaryForeground = p.Muted,
			Indicator = p.Muted,
			Accent = p.Base,
		}) do
			theme[key] = Creator:SetColor(color, 0)
		end
		theme.PrimaryTransparent = Creator:SetColor(p.Accent, 0.85)
		if name == "Obsidian" then
			theme.SwitchEnabled = Creator:SetColor(Color3.fromHex("34b960"), 0)
			theme.SliderSecondary = Creator:SetColor(Color3.fromHex("38383c"), 0)
			theme.SliderInsetTrack = Creator:SetColor(tokens.Slider.InsetTrack, 0)
			theme.SliderInsetFill = Creator:SetColor(tokens.Slider.InsetFill, 0)
			theme.SliderAccent = Creator:SetColor(Color3.fromHex("acafb9"), 0)
			theme.SliderBar = Creator:SetColor(tokens.Slider.Thumb, 0)
			theme.SliderLabel = Creator:SetColor(p.Ink, 0)
			theme.SliderDots = Creator:SetColor(Color3.fromHex("74747e"), 0)
			theme.Tab = Creator:SetColor(p.Selected, 0.2)
			theme.Hover = Creator:SetColor(p.Ink, 0.9)
			theme.Indicator = Creator:SetColor(p.Ink, 0.55)
		end
		Themes[name] = theme
	end
	return Themes
end
