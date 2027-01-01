return {
	New = function(_, p)
		local row = require(script.Parent).Element:New(p)
		row.Frame.Right.Visible = true
		local size = p.Size or 28
		local image = p.Image or (p.UserId and "rbxthumb://type=AvatarHeadShot&id=" .. p.UserId .. "&w=150&h=150")
		row.Avatar = p.Creator.IconsModule:GetImage({
			Icon = image or "lucide:user",
			IconSize = size,
			Radius = size / 2,
			IconThemed = not image,
		})
		row.Avatar.Parent = row.Frame.Right
		function row:SetImage(id)
			self.Avatar.Image = id
		end
		return row
	end,
}
