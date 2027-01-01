-- The two panes share a toolbar baseline. Keep the controls outside both scroll views.
local T = require(script.Parent.Tokens)
local U, F = UDim2.new, UDim2.fromOffset
local Motion = require(script.Parent.Motion)
local C = T.Chrome
local light = require(script.Parent.WindowLight)
local Chrome = {}

local function traffic(ui, win, parent)
	local step = ui.hit == T.Size.Touch and 32 or 24
	local group = ui:frame(parent, "WindowControls", F(3 * step, ui.hit), U(0, 12, 0.5, -ui.hit / 2))
	local symbols = {}
	local buttons = {
		{
			"Close",
			"x",
			function()
				win:Destroy()
			end,
		},
		{
			"Minimize",
			"minus",
			function()
				win:Minimize()
			end,
		},
		{
			"Zoom",
			"move-diagonal",
			function()
				win:Maximize()
			end,
		},
	}
	for i, info in ipairs(buttons) do
		local button = ui:button(group, info[1], F(step, ui.hit), F((i - 1) * step, 0), info[3])
		button.Feedback.Visible = false
		symbols[i] = light(ui, button, i, info[2], nil, ui.hit == T.Size.Touch)
	end
	local function reveal(value)
		for _, glyph in ipairs(symbols) do
			glyph.Visible = value or ui.hit == T.Size.Touch
		end
	end
	ui.s:on(group.MouseEnter, function()
		reveal(true)
	end)
	ui.s:on(group.MouseLeave, function()
		reveal(false)
	end)
	return group
end

local function searchBox(ui, win, parent)
	local wrap = ui:frame(parent, "Search", F(164, 30), U(1, -218, 0.5, -15), "Base", T.Radius.Field)
	local border = ui:line(wrap, "Accent", 1)
	ui:icon(wrap, "search", 15, U(0, 9, 0.5, -7), "Muted")
	local input = ui:text(wrap, "", U(1, -58, 1, 0), F(31, 0), "Label", "Ink", false, "TextBox")
	input.PlaceholderText = "Search"
	input.ClipsDescendants = true
	local clear = ui:button(wrap, "Clear", F(28, 28), U(1, -29, 0.5, -14), function()
		input.Text = ""
	end, nil, "circle-x")
	clear.Visible = false
	ui.s:on(input:GetPropertyChangedSignal("Text"), function()
		clear.Visible = input.Text ~= ""
		win:FilterTabs(input.Text)
	end)
	ui.s:on(input.Focused, function()
		border.Transparency = 0.25
	end)
	ui.s:on(input.FocusLost, function(enter)
		border.Transparency = 1
		if enter then
			local first
			for _, tab in pairs(win.Tabs) do
				if
					tab.HolderFrame.Visible
					and (not first or tab.HolderFrame.LayoutOrder < first.HolderFrame.LayoutOrder)
				then
					first = tab
				end
			end
			if first then
				first:Select()
				input.Text = ""
			end
		end
	end)
	return wrap, input
end

-- One optical surface across the split. The UI and resize grips sit above it.
local function windowGlass(ui, win, frame, layers, backgroundImage)
	local radius = win.Radius
	local mount = ui:frame(frame, "WindowGlass", U(1, 0, 1, 0), F(0, 0), nil, radius)
	mount.ZIndex = 0
	ui:paint(mount, "BackgroundColor3", "Base")
	local source
	if (not layers or #layers == 0) and backgroundImage ~= false and not win.IsFlat then
		if type(backgroundImage) == "string" then
			source = ui:make("ImageLabel", mount, "Fold", U(1, 0, 1, 0))
			source.Image = backgroundImage
			source.ScaleType = Enum.ScaleType.Crop
		else
			source = require(script.Parent.Glass).satin(mount, U(1, 0, 1, 0), "Fold", 640, 400)
		end
		source.ZIndex = 0
		source.BackgroundTransparency = 1
		source.ImageTransparency = type(backgroundImage) == "string" and 0.46 or 0.22
		ui.ctx.creator:New("UICorner", { Parent = source, CornerRadius = UDim.new(0, radius) })
		layers = { source }
	end
	local lens = ui:lens(mount, layers or {}, {
		Radius = radius,
		WindowSurface = true,
		ImageRefresh = source and math.huge or nil,
		-- URI images cannot be sampled as EditableImages. Show the native photo and blur.
		Flat = win.IsFlat or (source ~= nil and type(backgroundImage) == "string"),
	})
	lens.image.ZIndex = 1
	ui.ctx.creator:New("UICorner", { Parent = lens.image, CornerRadius = UDim.new(0, radius) })
	-- Keep the bevel and highlight in the optical pass. A separate tint
	-- gives the reading surface a deeper black near the bottom.
	local depth = ui:frame(mount, "Depth", U(1, 0, 1, 0), nil, "Shade", radius)
	depth.ZIndex = 2
	ui.ctx.creator:New("UIGradient", {
		Parent = depth,
		Rotation = 83,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.88),
			NumberSequenceKeypoint.new(0.44, 0.62),
			NumberSequenceKeypoint.new(1, 0.48),
		}),
	})
	local blur = win.Holder.Blur.UIBlur
	local function refresh()
		local active = ui:glassAllowed() and not win.IsFlat
		mount.Visible = active
		frame.BackgroundTransparency = active
				and T.WindowGlass.BaseTransparency * math.clamp(
					game:GetService("GuiService").PreferredTransparency,
					0,
					1
				)
			or 0
		if blur:IsA("UIBlur") then
			blur.Enabled = active
		end
		if source then
			source.Visible = active
		end
		depth.Visible = ui.ctx.theme == "Obsidian" or ui.ctx.theme == "LiquidGlass"
	end
	lens.refresh = refresh
	refresh()
	return mount
end

function Chrome.new(win, frame, props)
	local ui, creator = win.UI, win.UI.ctx.creator
	local content = ui:frame(frame, "Content", U(1, 0, 1, 0))
	local sidebar = ui:frame(content, "Sidebar", U(0, win.SidebarWidth, 1, 0))
	local pane = ui:frame(content, "PanelHolder", U(1, -win.SidebarWidth, 1, 0))
	-- Both panes share a single edge-to-edge glass surface.
	local header = T.Size.Header
	local panel = ui:frame(pane, "Panel", U(1, 0, 1, 0))
	local gradient = ui:finish(frame, win.Radius, "Window")
	local material = windowGlass(ui, win, frame, props.GlassLayers, props.BackgroundImage)
	local divider = ui:frame(pane, "Divider", U(0, T.Border, 1, 0), F(0, 0), "Line")
	divider.BackgroundTransparency = 0.42
	local bar = ui:frame(sidebar, "Titlebar", U(1, 0, 0, header))
	local lights = traffic(ui, win, bar)
	local toggle
	toggle = ui:button(bar, "Sidebar", F(ui.hit, ui.hit), U(1, -ui.hit - 8, 0.5, -ui.hit / 2), function()
		if win.Size.X >= C.MinSplit then
			win:Collapse()
			return
		end
		local list = {}
		for _, tab in pairs(win.Tabs) do
			table.insert(list, tab)
		end
		table.sort(list, function(a, b)
			return a.HolderFrame.LayoutOrder < b.HolderFrame.LayoutOrder
		end)
		local actions = {}
		for _, tab in ipairs(list) do
			table.insert(actions, {
				Title = tab.Title,
				Icon = tab.Icon,
				Selected = tab.Selected,
				OnClick = function()
					tab:Select()
				end,
			})
		end
		win:Popover({
			Anchor = toggle,
			Actions = actions,
			Sidebar = true,
			Width = T.SidebarMenu.Width,
			WindowActions = {
				{
					Title = "Minimize",
					Icon = "minus",
					Light = 2,
					OnClick = function()
						win:Minimize()
					end,
				},
				{
					Title = "Close",
					Icon = "x",
					Light = 1,
					OnClick = function()
						win:Destroy()
					end,
				},
			},
		})
	end, nil, "panel-left")
	local brand = ui:frame(sidebar, "Brand", U(1, -32, 0, C.BrandHeight), F(16, header))
	brand.ClipsDescendants = true
	local iconSize = math.clamp(props.IconSize or 24, 16, 30)
	local inset = win.Icon and iconSize + 9 or 0
	if win.Icon then
		local icon = creator.IconsModule:GetImage({
			Icon = win.Icon,
			Name = win.Icon,
			IconSize = iconSize,
			IconTheme = win.IconColor,
		})
		icon.Position = U(0, 0, 0.5, -math.floor(iconSize / 2))
		icon.Parent = brand
	end
	local title =
		ui:text(brand, win.Title, U(1, -inset, 0, 20), U(0, inset, 0.5, win.Desc ~= "" and -18 or -10), "Heading")
	local subtitle = ui:text(brand, win.Desc, U(1, -inset, 0, 16), U(0, inset, 0.5, 2), "Caption", "Muted")
	subtitle.Visible = win.Desc ~= ""
	local tags = ui:frame(brand, "Tags", U(1, -inset, 0, 20), U(0, inset, 0.5, -18))
	creator:New(
		"UIListLayout",
		{
			Parent = tags,
			FillDirection = "Horizontal",
			VerticalAlignment = "Center",
			HorizontalAlignment = "Right",
			Padding = UDim.new(0, 4),
		}
	)
	local function fitTitle()
		title.Size =
			U(1, -inset - math.ceil(tags.UIListLayout.AbsoluteContentSize.X / math.max(creator.UIScale, 0.1)), 0, 20)
	end
	ui.s:on(tags.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), fitTitle)
	local toolbar = ui:frame(panel, "Toolbar", U(1, 0, 0, header))
	local heading = ui:text(toolbar, "", U(1, -72, 1, 0), F(18, 0), "Title")
	heading.Active = true
	local settings = ui:button(toolbar, "Settings", F(ui.hit, ui.hit), U(1, -ui.hit - 9, 0.5, -ui.hit / 2), function()
		win:OpenSettings()
	end, nil, "settings")
	local search, input
	if props.Search then
		search, input = searchBox(ui, win, toolbar)
	end
	local pages = ui:frame(panel, "Pages", U(1, 0, 1, -header), F(0, header))
	pages.ClipsDescendants = true
	local shell = {
		Bar = bar,
		Title = title,
		Brand = brand,
		Tags = tags,
		Description = subtitle,
		Heading = heading,
		Pages = pages,
		Input = input,
		Material = material,
	}
	function shell:light(amount)
		gradient.Rotation = 87 + 12 * amount
	end
	function shell:select(tab)
		heading.Text = tab and tab.Title or ""
		local show = not tab or tab.IsTopbar
		toolbar.Visible = show or self.Narrow
		heading.Visible = show and (not self.Narrow or self.HasHeading)
		settings.Visible = show or self.Narrow
		if not show and input then
			input.Text = ""
		end
		local offset = toolbar.Visible and toolbar.Size.Y.Offset or 0
		pages.Position = F(0, offset)
		pages.Size = U(1, 0, 1, -offset - C.BottomSpace)
	end
	function shell:resize(narrow, width, animate)
		local function split(x)
			local seam = math.round(x)
			sidebar.Size = U(0, seam, 1, 0)
			pane.Position = F(seam, 0)
			pane.Size = U(1, -seam, 1, 0)
		end
		if animate then
			ui:spring("split", sidebar.Size.X.Offset, width, split, "Rail")
		else
			Motion.cancel(ui.s, "split")
			split(width)
		end
		lights.Visible = not narrow
		self.Short = win.Size.Y < C.ShortHeight
		self.Narrow = narrow
		self.BrandInset = narrow and 0 or (self.Short and C.CompactBrandHeight or C.BrandHeight)
		self.HasHeading = win.Size.X - width >= 292
		if narrow then
			brand.Parent = toolbar
			brand.Position = F(10, 0)
			brand.Size = U(1, -ui.hit - (self.HasHeading and 116 or 18), 1, 0)
		else
			brand.Parent = sidebar
			brand.Position = F(16, self.Short and C.ShortHeader or header)
			brand.Size = U(1, -26, 0, self.BrandInset)
		end
		title.TextSize = (narrow or self.Short) and 15 or T.Type.Heading
		local height = self.Short and C.ShortHeader or header
		bar.Size = U(1, 0, 0, height)
		toolbar.Size = bar.Size
		self:select(win.Selected)
		toggle.Position = narrow and U(0.5, -ui.hit / 2, 0.5, -ui.hit / 2) or U(1, -ui.hit - 8, 0.5, -ui.hit / 2)
		local showSearch = search and not narrow and win.Size.X - width >= 348
		if search then
			search.Visible = showSearch
			if not showSearch then
				input.Text = ""
			end
			search.Position = U(1, -ui.hit - 181, 0.5, -15)
		end
		local gap = narrow and 12 or 18
		heading.Position = F(gap, 0)
		heading.Size = U(1, -gap - ui.hit - (showSearch and 194 or 16), 1, 0)
		heading.TextSize = narrow and T.Type.Label or T.Type.Title
		if narrow then
			heading.Position = U(1, -ui.hit - 103, 0, 0)
			heading.Size = U(0, 94, 1, 0)
			heading.TextXAlignment = Enum.TextXAlignment.Right
		else
			heading.TextXAlignment = Enum.TextXAlignment.Left
		end
		settings.Position = U(1, -ui.hit - (narrow and 2 or 9), 0.5, -ui.hit / 2)
	end
	return shell
end
return Chrome
