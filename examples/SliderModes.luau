-- Optional ModuleScript. Call require(SliderModes)(window) on an existing WindUI window.
return function(window)
	local page = window:Tab({ Title = "Sliders", Icon = "lucide:sliders-vertical", Group = "Examples" })
	local effort = page:EffortSlider({
		Title = "Effort",
		Labels = { "Low", "Medium", "High", "Ultra" },
		ShortLabels = { "Low", "Med", "High", "Ultra" },
		Descriptions = { "Quick replies", "Everyday tasks", "Complex questions", "In-depth analysis" },
		Value = 3,
	})
	local segments = page:SegmentedControl({
		Title = "Segmented",
		Labels = { "Performance", "Balanced", "Ultra" },
		ShortLabels = { "Eco", "Auto", "Ultra" },
		Descriptions = { "Lower GPU load", "Balanced glass quality", "Maximum detail" },
		Value = 2,
	})
	local radio = page:RadioGroup({
		Title = "Radio",
		Labels = { "Small", "Medium", "Large" },
		ShortLabels = { "Small", "Med", "Large" },
		Descriptions = { "Compact spacing", "Standard spacing", "Extra spacing" },
		Value = 1,
	})
	page:Select()
	return page, effort, segments, radio
end
