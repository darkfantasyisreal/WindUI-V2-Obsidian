local base = require(script.Parent.Label)
return {
	New = function(_, p)
		p.Text = p.Text or p.Title
		p.Weight = "SemiBold"
		p.IsPadding = true
		return base:New(p)
	end,
}
