local base = require(script.Parent.Input)
return {
	New = function(_, p)
		if p.Clearable == nil then
			p.Clearable = true
		end
		p.CompactInput = true
		return base:New(p)
	end,
}
