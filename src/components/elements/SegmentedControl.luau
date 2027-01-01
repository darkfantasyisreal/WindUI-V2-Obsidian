local base = require(script.Parent.Slider)
return {
	New = function(_, p)
		p.Mode = "Segmented"
		return base:New(p)
	end,
}
