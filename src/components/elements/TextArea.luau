local base = require(script.Parent.Input)
return {
	New = function(_, p)
		p.Multiline = true
		return base:New(p)
	end,
}
