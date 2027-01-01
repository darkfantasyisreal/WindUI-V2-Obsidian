local base = require(script.Parent.Input)
return {
	New = function(_, p)
		p.LeadingIcon = "search"
		p.Clearable = true
		return base:New(p)
	end,
}
