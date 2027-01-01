-- WindUI V2 slider examples. Call require(V2Sliders)(window):Select() to open this tab.
return function(window)
	local page = window:Tab({ Title = "V2 Sliders", Icon = "lucide:sliders-vertical", Group = "Examples" })
	local function heading(name)
		return page:Section({ Title = name, TextSize = 13, TextColor = "SecondaryForeground" })
	end

	-- The three examples in the WindUI V2 slider guide.
	heading("Default")
	local basic = page:Slider({ Title = "Volume", Value = 50, AccentColor = "Yellow" })

	heading("Full width")
	local full = page:Slider({ Title = "", FullWidth = true, Value = 64, AccentColor = "Yellow" })

	heading("Tooltip")
	local tip = page:Slider({
		Title = "Volume",
		Value = 40,
		IsTooltip = true,
		IsTooltipOnBottom = true,
		AccentColor = "Yellow",
		TooltipAccentColor = "Yellow",
		TooltipTitleColor = "Black",
	})

	-- Compare the other options from client/Example.client.luau over the same range.
	-- Leave space for the bubble at both ends of the track.
	local sensitivity = heading("Drag sensitivity")
	sensitivity.LabelFrame.UIPadding.PaddingTop = UDim.new(0, 30)
	local group = page:Group()
	local function labelled(title, automatic, thickness)
		return group:Slider({
			Title = title,
			Min = 0,
			Max = 1000,
			Value = 50,
			AutoSensitivity = automatic,
			Thickness = thickness,
			-- Keep the live reading in the handle so adjacent values stay visible.
			IsLabelOnBar = true,
		})
	end
	local auto = labelled("Auto", true)
	local direct = labelled("Direct", false)
	local thick = labelled("20 px track", false, 20)
	return page, basic, full, tip, auto, direct, thick
end
