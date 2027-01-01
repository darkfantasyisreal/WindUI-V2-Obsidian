local T = require(script.Parent.Tokens)
local Topbar = {}
local U, F = UDim2.new, UDim2.fromOffset

-- Each section owns its scroll position. Existing controls stay on the first page.
function Topbar.new(tab, titles)
	local n = #titles
	assert(n > 0, "Topbar needs at least one title")
	local ui = tab.UI:child()
	local spec = T.Sections
	local gutter = tab.Body.UIPadding.PaddingLeft.Offset
	local frame = ui:frame(tab.Page, "Topbar", U(1, -2 * gutter, 0, spec.Height), F(gutter, 0))
	local bar = { Frame = frame, Buttons = {}, Pages = {}, Selected = 1 }
	local labels = {}
	local divider = ui:frame(frame, "Divider", U(1, 0, 0, 1), U(0, 0, 1, -1), "Muted")
	divider.BackgroundTransparency = 0.8
	local ink = ui:frame(frame, "Indicator", U(1 / n, -16, 0, spec.Line), U(0, 8, 1, -spec.Line), "Accent", 1)
	ink.ZIndex = 2
	function bar:Select(index)
		assert(self.Pages[index], "Unknown section")
		if self.Selected == index then
			return self.Pages[index]
		end
		self.Selected = index
		for i, page in ipairs(self.Pages) do
			page.Body.Visible = i == index
			ui:paint(labels[i], "TextColor3", i == index and "Ink" or "Muted")
		end
		ui:spring("indicator", ink.Position.X.Scale, (index - 1) / n, function(x)
			ink.Position = U(x, 8, 1, -spec.Line)
		end, "Quick")
		return self.Pages[index]
	end
	local offset = spec.Height + spec.Gap
	for i, title in ipairs(titles) do
		local body = tab.Body
		if i > 1 then
			body = ui:scroll(tab.Page, "Section" .. i, U(1, 0, 1, 0), nil, tab.Body.UIListLayout.Padding.Offset, gutter)
			body.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		end
		body.UIPadding.PaddingTop = UDim.new(0, 2)
		body.Position = F(0, offset)
		body.Size = U(1, 0, 1, -offset)
		body.ClipsDescendants = true
		body.Visible = i == 1
		bar.Pages[i] = setmetatable({ Body = body, SectionBody = body }, { __index = tab })
		local button = ui:button(frame, title, U(1 / n, 0, 1, 0), U((i - 1) / n, 0, 0, 0), function()
			bar:Select(i)
		end)
		bar.Buttons[i] = button
		labels[i] = ui:text(button, title, U(1, -8, 1, 0), F(4, 0), "Label", i == 1 and "Ink" or "Muted", true)
	end
	ui.s:on(tab.Body:GetPropertyChangedSignal("AbsoluteSize"), function()
		local pad = tab.Body.UIPadding.PaddingLeft
		frame.Position = F(pad.Offset, 0)
		frame.Size = U(1, -2 * pad.Offset, 0, spec.Height)
		for i = 2, n do
			local padding = bar.Pages[i].Body.UIPadding
			padding.PaddingLeft, padding.PaddingRight = pad, pad
		end
	end)
	return bar
end
return Topbar
