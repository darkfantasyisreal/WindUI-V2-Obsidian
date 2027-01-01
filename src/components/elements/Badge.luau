local Tag = require(script.Parent.Parent.ui.Tag)
return {
	New = function(_, p)
		p.Radius = p.Radius or 6
		return Tag:New(p)
	end,
}
