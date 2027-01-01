local base = require(script.Parent.Button)
return {
	New = function(_, p)
		p.Title = p.Title or ""
		return base:New(p)
	end,
}
