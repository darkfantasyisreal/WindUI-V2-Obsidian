local base = require(script.Parent.Paragraph)
return {
	New = function(_, p)
		return base:New(p)
	end,
}
