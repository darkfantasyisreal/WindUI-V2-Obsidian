local base = require(script.Parent.Progress)
return {
	New = function(_, p)
		return base:New(p)
	end,
}
