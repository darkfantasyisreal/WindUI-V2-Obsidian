local base = require(script.Parent.Switch)
return {
	New = function(_, p)
		return base:New(p)
	end,
}
