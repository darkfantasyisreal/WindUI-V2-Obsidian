local Motion = require(script.Parent.Parent.Parent.modules.Motion)
return {
	New = function(_, p)
		local row = require(script.Parent).Element:New(p)
		local ui = row.UI
		row.Frame.Right.Visible = true
		local wheel = ui:icon(row.Frame.Right, "loader-circle", 20, nil, "Accent")
		function row:Set(active)
			self.Value = active
			wheel.Visible = active
			ui.s:clear("spin")
			if active then
				ui.s:own(
					Motion.watch(function(dt)
						if
							p.Window.Opened
							and not ui:reduced()
							and p.Window.Selected
							and wheel:IsDescendantOf(p.Window.Selected.Page)
						then
							wheel.Rotation = (wheel.Rotation + dt * 250) % 360
						end
					end),
					"spin"
				)
			end
			return self
		end
		return row:Set(p.Value ~= false)
	end,
}
