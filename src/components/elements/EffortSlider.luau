local base = require(script.Parent.Slider)
return {
	New = function(_, p)
		p.Mode = "Effort"
		return base:New(p)
	end,
}
