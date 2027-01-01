local T = require(script.Parent.Tokens)
local Motion = require(script.Parent.Motion)
local light = require(script.Parent.WindowLight)
local Gui = game:GetService("GuiService")
local UIS = game:GetService("UserInputService")
local U, F = UDim2.new, UDim2.fromOffset
local spec, timing = T.SidebarMenu, T.Dropdown
local Overlay = {}

-- V2 pinches the trigger for 90 ms before the menu unfolds. Animate only
-- the mask and its origin. Rows retain their final width throughout.
local function transition(t, obj, reverse, finish)
	t.s:clear("reveal")
	local start = obj.Elapsed
	local total = timing.Pinch + timing.Expand
	local duration = reverse and timing.Exit or total
	local elapsed = 0
	local function advance(dt)
		if t.s.dead then
			return
		end
		elapsed += dt
		local p = math.min(1, elapsed / duration)
		obj.Elapsed = reverse and start * (1 - p) ^ 3 or total * p
		obj.Position()
		if p >= 1 then
			t.s:clear("reveal")
			if finish then
				finish()
			end
		end
	end
	if t:reduced() or obj.Instant then
		advance(duration)
	else
		t.s:own(Motion.watch(advance), "reveal")
	end
end

function Overlay.attach(win, root)
	local ui = win.UI
	local popup, closing
	function win:Dismiss(immediate)
		if popup then
			popup:Close(immediate)
		end
		if immediate and closing then
			closing()
		end
	end
	ui.s:on(UIS.InputBegan, function(i)
		if popup and (i.KeyCode == Enum.KeyCode.Escape or i.KeyCode == Enum.KeyCode.ButtonB) then
			win:Dismiss()
		end
	end)
	local function open(anchor, width, height, config)
		win:Dismiss(true)
		local t = ui:child()
		local saved = Gui.SelectedObject
		local sidebar = config and config.Sidebar
		local reveal = anchor and config and (sidebar or config.Dropdown)
		-- Keep the dismiss target behind the list. A parent button can also
		-- receive a touch intended for its descendant on some clients.
		local shield = t:frame(root, "Dismiss", U(1, 0, 1, 0), nil, "Shade", win.Radius)
		shield.ZIndex = 1000000000
		shield.BackgroundTransparency = anchor and 1 or 0.34
		local outside = t:button(shield, "Outside", U(1, 0, 1, 0), nil, function()
			win:Dismiss()
		end)
		outside.Feedback.Visible = false
		outside.Selectable = false
		local box = t:frame(shield, sidebar and "SidebarMenu" or "Popover", F(1, 1), nil, "Panel", spec.Radius)
		box.ZIndex = 2
		box.Active = true
		box.SelectionGroup = true
		for _, direction in ipairs({ "Up", "Down", "Left", "Right" }) do
			box["SelectionBehavior" .. direction] = Enum.SelectionBehavior.Stop
		end
		local obj = { UI = t, Frame = box, Elapsed = 0, Instant = config and config.IsTween == false }
		local seed
		if reveal then
			seed = t:icon(box, sidebar and "panel-left" or "chevron-down", 16, U(0.5, -8, 0.5, -8), "Ink")
			box.ClipsDescendants = true
			t.ctx.creator:New("UIGradient", {
				Parent = box,
				Rotation = 86,
				Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("c7c7ca")),
			})
		else
			t:line(box)
		end
		local function position()
			local scale = math.max(0.01, root.AbsoluteSize.X / math.max(1, win.Size.X))
			local bounds = root.AbsoluteSize / scale
			local w = math.min(width, math.max(1, bounds.X - 24))
			local h = math.min(height, math.max(1, bounds.Y - 24))
			local x, y = (bounds.X - w) / 2, (bounds.Y - h) / 2
			if anchor then
				local pos = (anchor.AbsolutePosition - root.AbsolutePosition) / scale
				local hit = anchor.AbsoluteSize / scale
				x = math.clamp(
					config and config.Dropdown and pos.X + hit.X - w or pos.X,
					8,
					math.max(8, bounds.X - w - 8)
				)
				y = pos.Y + hit.Y + spec.Gap
				if sidebar then
					h = math.min(h, math.max(spec.Seed, bounds.Y - y - spec.Gutter))
				elseif config and config.Dropdown then
					-- Pick a side with room for complete rows, leaving the trigger visible.
					local below = bounds.Y - y - spec.Gutter
					local above = pos.Y - spec.Gap - spec.Gutter
					local room = math.max(below, above)
					if room >= ui.hit + timing.Pad * 2 then
						h = math.min(h, room)
					end
				end
				if obj.FitRows then
					h = obj.FitRows(h)
				end
				if y + h > bounds.Y - spec.Gutter then
					y = pos.Y - h - spec.Gap
					if y < spec.Gutter then
						y = math.clamp(
							pos.Y + (hit.Y - h) / 2,
							spec.Gutter,
							math.max(spec.Gutter, bounds.Y - h - spec.Gutter)
						)
					end
				end
				if reveal then
					local time = obj.Elapsed
					local pinch = 1 - 2 ^ (-10 * math.min(time / timing.Pinch, 1))
					local expand = 1 - (1 - math.clamp((time - timing.Pinch) / timing.Expand, 0, 1)) ^ 5
					local travel = math.clamp(Motion.solve(0, 0, 1, time, T.Motion.Sidebar), 0, 1)
					local rounding = 1 - (1 - math.clamp((time - timing.Pinch - 0.08) / timing.Round, 0, 1)) ^ 5
					local side = math.min(spec.Seed, w, h)
					local core = side * (1 - 0.31 * pinch)
					local sx = pos.X + (hit.X - side) * 0.5
					local sy = pos.Y + (hit.Y - side) * 0.5
					local left = sidebar and x or x + w - side
					x = sx + (left - sx) * travel
					y = sy + (y - sy) * travel
					seed.Visible = expand < 0.35
					seed.ImageTransparency = math.min(1, expand * 3)
					if obj.Menu then
						obj.Menu.Size = F(w, math.max(1, h - obj.Foot - 2 * timing.Pad))
						obj.Menu.Position = F(0, timing.Pad + math.round((1 - expand) * 12))
						obj.Menu.Visible = expand > 0.28
						if obj.Actions then
							obj.Actions.Visible = expand > 0.94
							obj.Actions.Position = F(0, h - obj.Foot)
							obj.Actions.Size = F(w, obj.Foot)
						end
					end
					w = core + (w - core) * expand
					h = core + (h - core) * expand
					if not sidebar then
						x += side - w
					end
					x += (sidebar and 1 or -1) * (side - core) * 0.5 * (1 - expand)
					y += (side - core) * 0.5 * (1 - expand)
					local radius = math.min(w, h) * 0.5
					box.UICorner.CornerRadius = UDim.new(0, math.round(radius + (spec.Radius - radius) * rounding))
					shield.BackgroundTransparency = 1 - 0.27 * expand
				end
			end
			box.Size = F(math.round(w), math.round(h))
			box.Position = F(
				math.round(math.clamp(x, 0, math.max(0, bounds.X - w))),
				math.round(math.clamp(y, 0, math.max(0, bounds.Y - h)))
			)
		end
		t.s:on(root:GetPropertyChangedSignal("AbsoluteSize"), position)
		local function dispose()
			if closing == dispose then
				closing = nil
			end
			t.s:destroy()
		end
		t.s:own(function()
			shield:Destroy()
		end)
		function obj:Close(immediate)
			if t.s.dead then
				return
			end
			if popup == self then
				popup = nil
				win.FocusRoot = nil
				if saved and saved.Parent then
					Gui.SelectedObject = saved
				end
				if config and config.OnClose then
					config.OnClose()
				end
			end
			if immediate or not reveal or not win.Opened then
				dispose()
				return
			end
			closing = dispose
			shield.Interactable = false
			transition(t, obj, true, dispose)
		end
		popup = obj
		win.FocusRoot = box
		if anchor then
			t.s:on(anchor.Destroying, function()
				obj:Close(true)
			end)
			t.s:on(anchor:GetPropertyChangedSignal("AbsolutePosition"), position)
			t.s:on(anchor:GetPropertyChangedSignal("AbsoluteSize"), position)
		end
		obj.Position = position
		position()
		if reveal then
			transition(t, obj, false)
		else
			local scale = Instance.new("UIScale")
			scale.Parent = box
			t:spring("enter", 0.96, 1, function(a)
				scale.Scale = a
			end, "Quick")
		end
		return obj
	end
	function win:Surface(anchor, width, height)
		return open(anchor, width, height)
	end
	function win:Popover(p)
		local items = p.Actions or {}
		local gap, pad = timing.Gap, timing.Pad
		local row = ui.hit
		for _, item in ipairs(items) do
			if item.Content then
				row = math.max(row, 48)
			end
		end
		local foot = p.WindowActions and ui.hit + pad or 0
		local obj = open(p.Anchor, p.Width or 224, math.max(1, #items) * (row + gap) + pad * 2 + foot, p)
		local t = obj.UI
		local list = t:scroll(obj.Frame, "Menu", U(1, 0, 1, 0), nil, gap, pad)
		obj.Menu = list
		obj.Foot = foot
		if p.Sidebar or p.Dropdown then
			list.UIPadding.PaddingTop = UDim.new(0, 0)
			list.UIPadding.PaddingBottom = UDim.new(0, 0)
		end
		if p.Dropdown then
			local color = p.MenuColor and t.ctx.creator.ThemeModule:GetProperty(p.MenuColor)
			if color and color.Color then
				obj.Frame.BackgroundColor3 = color.Color
			end
		end
		if p.WindowActions then
			local footer = t:frame(obj.Frame, "WindowControls")
			obj.Actions = footer
			for i, item in ipairs(p.WindowActions) do
				local button = t:button(
					footer,
					item.Title,
					U(0.5, -pad - 2, 0, t.hit),
					U((i - 1) * 0.5, i == 1 and pad or 2, 0, 0),
					function()
						if popup == obj then
							obj:Close(true)
							item.OnClick()
						end
					end,
					"Field"
				)
				light(t, button, item.Light, item.Icon, 18, true)
				t:text(button, item.Title, U(1, -36, 1, 0), F(33, 0), "Label", "Ink")
			end
		end
		if (p.Sidebar or p.Dropdown) and #items > 0 then
			local layout = list:FindFirstChildOfClass("UIListLayout")
			function obj.FitRows(height)
				local available = height - pad * 2 - foot
				local count = math.min(#items, math.max(1, math.floor((available + 1) / (row + 1))))
				local gutter = math.clamp(math.floor((available - count * row) / math.max(1, count - 1)), 1, gap)
				if layout.Padding.Offset ~= gutter then
					layout.Padding = UDim.new(0, gutter)
				end
				return math.min(height, count * row + (count - 1) * gutter + pad * 2 + foot)
			end
		end
		obj.Position()
		obj.Rows = {}
		for j, item in ipairs(items) do
			local b = t:button(list, item.Title, U(1, -3, 0, row), nil, function()
				if item.Disabled or popup ~= obj then
					return
				end
				if not item.KeepOpen then
					obj:Close()
				end
				if item.OnClick then
					item.OnClick(item)
				end
			end, "Selected")
			b.BackgroundTransparency = item.Selected and 0 or 1
			b.LayoutOrder = j
			b.Active = not item.Disabled
			b.Selectable = not item.Disabled
			b.Interactable = not item.Disabled
			local offset = (p.Dropdown or item.Icon or item.Selected) and 32 or 10
			local check = t:icon(b, "check", 16, U(0, 8, 0.5, -8), "Accent")
			local icon
			if item.Icon then
				icon = t:icon(b, item.Icon, 16, U(0, 8, 0.5, -8), "Accent")
			elseif typeof(item.Color) == "Color3" then
				icon = t:frame(b, "Color", F(12, 12), U(0, 10, 0.5, -6), nil, 6)
				icon.BackgroundTransparency = 0
				icon.BackgroundColor3 = item.Color
			end
			local text = t:text(
				b,
				item.Title,
				U(1, -offset - 8, 1, 0),
				F(offset, item.Content and -8 or 0),
				"Label",
				item.Disabled and "Muted" or "Ink"
			)
			if item.Content then
				t:text(b, item.Content, U(1, -offset - 8, 0, 16), U(0, offset, 0.5, 1), "Caption", "Muted")
			end
			local function selectRow(value)
				b.BackgroundTransparency = value and 0 or 1
				if item.Style then
					local style = item.Style
					local function tint(node, prop, key)
						local c = key and t.ctx.creator.ThemeModule:GetProperty(key)
						if c and c.Color then
							node[prop] = c.Color
						end
					end
					tint(text, "TextColor3", value and style.SelectedTitleColor or style.TitleColor)
					tint(check, "ImageColor3", style.CheckmarkIconColor)
					if icon and item.Icon then
						tint(icon, "ImageColor3", value and style.SelectedIconColor or style.IconColor)
					end
					if style.SelectedOptionColor or style.OptionColor then
						local c = t.ctx.creator.ThemeModule:GetProperty(
							value and style.SelectedOptionColor or style.OptionColor
						)
						if c and c.Color then
							b.BackgroundColor3 = c.Color
							b.BackgroundTransparency = c.Transparency or 0
						end
					end
				end
				check.Visible = value == true
				if icon then
					icon.Visible = not value
				end
			end
			selectRow(item.Selected)
			obj.Rows[j] = { Button = b, Select = selectRow, Title = text }
			if j == 1 and UIS.GamepadEnabled then
				Gui.SelectedObject = b
			end
		end
		return obj
	end
	win.ContextMenu = win.Popover
end
return Overlay
