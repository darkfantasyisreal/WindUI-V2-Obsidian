local base = require(script.Parent.Slider)
return {
	New = function(_, p)
		p.Mode = "Radio"
		return base:New(p)
	end,
}
