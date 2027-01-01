local base = require(script.Parent.Dropdown)
return {
	New = function(_, p)
		p.IsMulti = true
		return base:New(p)
	end,
}
