-- For a private repo pass { GitHubToken = readOnlyToken } to this chunk.
local function loadWindUI(options)
    local repo = "darkfantasyisreal/WindUI-V2-Obsidian"
    local token = type(options) == "table" and options.GitHubToken
    local authorized = type(token) == "string" and token ~= ""
    local chunk
    if not authorized then
        local ok, source = pcall(function()
            return game:HttpGet("https://raw.githubusercontent.com/" .. repo .. "/main/dist/main.luau")
        end)
        if ok and type(source) == "string" and source:find("%S") then
            chunk = loadstring(source, "@WindUI")
        end
    end
    if not chunk then
        assert(syn and type(syn.request) == "function", "WindUI requires syn.request for private GitHub access")
        local headers = { Accept = "application/vnd.github.raw+json" }
        if authorized then
            headers.Authorization = "Bearer " .. token
        end
        local ok, res = pcall(syn.request, {
            Url = "https://api.github.com/repos/" .. repo .. "/contents/dist/main.luau?ref=main",
            Method = "GET",
            Headers = headers,
        })
        assert(ok and type(res) == "table", "WindUI could not reach GitHub")
        if res.StatusCode ~= 200 then
            error("WindUI GitHub HTTP " .. tostring(res.StatusCode) .. ". Check repository access and GitHubToken.")
        end
        assert(type(res.Body) == "string" and res.Body:find("%S"), "WindUI received an empty response")
        chunk = loadstring(res.Body, "@WindUI")
    end
    assert(chunk, "GitHub did not return valid WindUI source")
    return chunk()
end

local WindUI = loadWindUI(...)
-- Generated from examples/Showcase and examples/V2Sliders by tools/usage.cjs.
local function showcaseModule()
local function materialSample(tab, glass)
	local ui = tab.UI
	local stage = glass.satin(tab.Body, UDim2.new(1, 0, 0, 116), "Satin", 960, 194)
	ui.ctx.creator:New("UICorner", { Parent = stage, CornerRadius = UDim.new(0, 12) })
	local tile = ui:button(stage, "Move glass", UDim2.fromOffset(78, 78), UDim2.fromScale(0.5, 0.5), nil, "Base")
	tile.AnchorPoint = Vector2.new(0.5, 0.5)
	tile.BackgroundTransparency = 0.48
	tile.UICorner.CornerRadius = UDim.new(0, 22)
	tile.Feedback.UICorner.CornerRadius = UDim.new(0, 22)
	local lens = ui:lens(tile, { stage }, { Radius = 22, StaticPhoto = true, ImageRefresh = math.huge })
	lens.refresh = function()
		tile.BackgroundTransparency = lens.options.Enabled and 0.48 or 0
	end
	lens.refresh()
	local mark = ui:icon(tile, "wind", 39, UDim2.new(0.5, -19, 0.5, -19), "Ink")
	mark.ZIndex = 2
	local function fit()
		local h = tab.Page.AbsoluteSize.Y
		local short = h > 0 and h < 450
		local side = short and 44 or 78
		local symbol = short and 24 or 39
		local radius = short and 13 or 22
		local compact = tab.Window.Size.Y <= 340
		tab.Body.UIListLayout.Padding = UDim.new(0, compact and 6 or 10)
		stage.Size = UDim2.new(1, 0, 0, compact and 50 or short and 56 or 116)
		tile.Size = UDim2.fromOffset(side, side)
		tile.UICorner.CornerRadius = UDim.new(0, radius)
		tile.Feedback.UICorner.CornerRadius = UDim.new(0, radius)
		mark.Size = UDim2.fromOffset(symbol, symbol)
		mark.Position = UDim2.new(0.5, -math.floor(symbol / 2), 0.5, -math.floor(symbol / 2))
		ui.ctx.lenses[lens].Radius = radius
		lens:SetOptions({ Radius = radius })
	end
	ui.s:on(tab.Page:GetPropertyChangedSignal("AbsoluteSize"), fit)
	fit()
	local offset, wasScrolling
	local function move(x)
		local width = math.max(1, stage.AbsoluteSize.X)
		local scale = tile.AbsoluteSize.X / math.max(1, tile.Size.X.Offset)
		local edge = math.min(0.5, (tile.AbsoluteSize.X / 2 + 8 * scale) / width)
		tile.Position = UDim2.fromScale(math.clamp(x, edge, 1 - edge), 0.5)
		lens:Invalidate()
	end
	ui:drag(tile, function(p)
		offset = p.X - tile.AbsolutePosition.X - tile.AbsoluteSize.X / 2
		wasScrolling = tab.Body.ScrollingEnabled
		tab.Body.ScrollingEnabled = false
	end, function(p)
		move((p.X - offset - stage.AbsolutePosition.X) / math.max(1, stage.AbsoluteSize.X))
	end, function()
		tab.Body.ScrollingEnabled = wasScrolling
	end)
	ui.s:on(stage:GetPropertyChangedSignal("AbsoluteSize"), function()
		move(tile.Position.X.Scale)
	end)
	ui.s:on(tile.InputBegan, function(input)
		if input.KeyCode == Enum.KeyCode.Left then
			move(tile.Position.X.Scale - 0.08)
		elseif input.KeyCode == Enum.KeyCode.Right then
			move(tile.Position.X.Scale + 0.08)
		end
	end)
	return stage
end

-- Uses the stock V2 factory, settings, Island and element registry.
return function(WindUI)
	local w = WindUI:Window({
		Theme = "Obsidian",
		BackgroundImage = true,
		Title = "WindUI",
		Icon = "lucide:wind",
		Author = "Obsidian",
		Search = true,
		Size = Vector2.new(842, 576),
		Glass = { Quality = "HD", Mode = "Reflection", ImageRefresh = math.huge },
	})
	w.Holder.AutoLocalize = false
	local background = w.Chrome.Material:FindFirstChild("Fold")
	local home = w:Tab({ Title = "Workspace", Icon = "lucide:panels-top-left", Selected = true })
	local sample = materialSample(home, WindUI.Glass)
	local material = home:Group()
	material:Toggle({
		Title = "Liquid Glass",
		Value = true,
		Flag = "Optics",
		OnSwitch = function(enabled)
			w:SetGlass({ Enabled = enabled })
		end,
	})
	material:Slider({
		Title = "Refraction",
		Flag = "Bend",
		Min = 0,
		Max = 3,
		Step = 0.05,
		Value = 1,
		NumericInput = true,
		OnChange = function(v)
			w:SetGlass({ RefractionIntensity = v })
		end,
	})
	material:SegmentedControl({
		Title = "Glass quality",
		Flag = "Quality",
		InlineOnShort = true,
		Labels = { "Performance", "HD", "Ultra" },
		ShortLabels = { "Eco", "HD", "Ultra" },
		Value = 2,
		OnChange = function(_, label)
			w:SetGlass({ Quality = label })
		end,
	})
	home:EffortSlider({
		Title = "Reasoning effort",
		ShortLabels = { "Low", "Med", "High", "Ultra" },
		Flag = "Effort",
		Value = 3,
		Descriptions = {
			"Quick replies",
			"Everyday tasks",
			"For complex tasks and longer answers",
			"In-depth analysis",
		},
	})
	local lastFailed = false
	local chat = w:Chatbox({
		Title = "Chat",
		Placeholder = "Message",
		Messages = w.Size.Y < 540
				and {
					{ Role = "user", Text = "How can I soften the glass?" },
					{
						Role = "assistant",
						Text = "Raise **Frost** in **Appearance**, then drag the logo in **Workspace**.",
					},
				}
			or {
				{ Role = "system", Text = "Local demo · No network" },
				{
					Role = "assistant",
					Text = "Drag the WindUI logo in **Workspace** to see the glass bend light.",
				},
				{ Role = "user", Text = "How do I make the glass clearer?" },
				{
					Role = "assistant",
					Text = "Lower **Frost** in **Appearance**. To change how far light bends, adjust **Refraction** in **Workspace**.",
				},
			},
		Actions = {
			{
				Title = "Attach settings",
				Icon = "paperclip",
				OnClick = function(tab)
					tab:Attach("settings.luau")
				end,
			},
			{
				Title = "Clear history",
				Icon = "trash-2",
				OnClick = function(tab)
					tab:SetHistory({})
				end,
			},
		},
		OnSend = function(text, _, done, tab)
			if text == "/error" and not lastFailed then
				lastFailed = true
				done("Demo error. Retry to continue.")
				return
			end
			lastFailed = false
			local id = tab:AddMessage({ Role = "assistant", Text = "Current configuration" })
			tab:SetStatus("Typing")
			tab.UI.s:after("demo", 0.45, function()
				tab:Stream(id, "\n```luau\nlocal effort = " .. w.Flags.Effort .. "\n```")
				done()
			end)
		end,
		OnStop = function(tab)
			tab.UI.s:clear("demo")
		end,
	})
	local style = w:Tab({ Title = "Appearance", Group = "Preferences", Icon = "lucide:palette" })
	local frost
	style:SegmentedControl({
		Title = "Glass material",
		Flag = "GlassMode",
		Labels = { "Normal", "Reflection", "Oil", "Morph" },
		ShortLabels = { "Normal", "Mirror", "Oil", "Morph" },
		Value = 2,
		OnChange = function(_, name)
			w:SetGlass({ Mode = name })
			if frost then
				frost:Set(math.round(w.UI.ctx.glass.FrostIntensity * 100), false, true)
			end
		end,
	})
	style:SegmentedControl({
		Title = "Theme",
		Labels = { "Obsidian", "Light", "Dark", "HighContrast" },
		ShortLabels = { "Black", "Light", "Dark", "HC" },
		OnChange = function(_, name)
			w:SetTheme(name)
		end,
	})
	style:Switch({
		Title = "Reduced motion",
		OnSwitch = function(v)
			w:SetReducedMotion(v)
		end,
	})
	style:Checkbox({
		Title = "Adaptive quality",
		Value = true,
		OnCheckbox = function(v)
			w:SetGlass({ AdaptiveQuality = v })
		end,
	})
	frost = style:Slider({
		Title = "Frost",
		NumericInput = true,
		Min = 0,
		Max = 100,
		Value = math.round(w.UI.ctx.glass.FrostIntensity * 100),
		Step = 1,
		IsTooltip = false,
		OnChange = function(v)
			w:SetGlass({ FrostIntensity = v / 100 })
		end,
	})
	style:Colorpicker({
		Title = "Glass tint",
		Color = Color3.fromHex("c4c4cb"),
		OnChange = function(color)
			w:SetGlass({ SurfaceTint = color })
		end,
	})
	style:Button({
		Title = "Replay intro",
		Icon = "lucide:play",
		OnClick = function()
			w:ReplayIntro()
		end,
	})
	local form = w:Tab({ Title = "Controls", Group = "Preferences", Icon = "lucide:sliders-horizontal" })
	form:Textbox({ Title = "Display name", Clearable = true, Placeholder = "Your name", MaxLength = 32, Counter = true })
	form:Dropdown({ Title = "Language", Flag = "Language", Options = { "English", "Tiếng Việt" }, Selected = "English" })
	form:Input({ Title = "Project", Placeholder = "Name" })
	form:Textbox({
		Title = "Access code",
		Password = true,
		Validate = function(s)
			if #s > 0 and #s < 4 then
				return "Enter at least four characters"
			end
		end,
	})
	form:TextArea({ Title = "Notes", AutoResize = true, MaxLength = 400, Counter = true })
	form:RadioGroup({ Title = "Density", Labels = { "Small", "Medium", "Large" }, Value = 2 })
	form:MultiSelect({ Title = "Channels", Options = { "Design", "Code", "QA" } })
	form:Keybind({ Title = "Shortcut", KeyCode = Enum.KeyCode.G })
	local feedback = w:Tab({ Title = "Feedback", Group = "Preferences", Icon = "lucide:bell" })
	local loading = feedback:LoadingIndicator({ Title = "Synchronizing" })
	feedback:Toggle({
		Title = "Show activity",
		Value = true,
		OnSwitch = function(v)
			loading:Set(v)
		end,
	})
	feedback:Progress({ Title = "Indexing", Value = 64 })
	feedback:Button({ Title = "Unavailable", Disabled = true, OnClick = function() end })
	local function notify()
		WindUI:Notification({ Title = "Saved", Content = "Local changes applied.", Icon = "lucide:check", Duration = 3 })
	end
	feedback:Button({ Title = "Show notification", OnClick = notify })
	feedback:Button({
		Title = "Open dialog",
		OnClick = function()
			local dialog
			dialog = w:Dialog({
				Title = "Reset effort?",
				Content = "Returns the slider to Medium.",
				Actions = {
					{
						Title = "Cancel",
						OnClick = function()
							dialog:Close()
						end,
					},
					{
						Title = "Reset",
						OnClick = function()
							w.Flags.Effort = 2
							dialog:Close()
						end,
					},
				},
			})
			dialog:Open()
		end,
	})
	feedback:Button({
		Title = "More actions",
		OnClick = function(row)
			w:ContextMenu({
				Anchor = row.Frame._Instance,
				Actions = {
					{ Title = "Save", Icon = "check", OnClick = notify },
					{
						Title = "Minimize",
						Icon = "minus",
						OnClick = function()
							w:Minimize()
						end,
					},
				},
			})
		end,
	})
	local elements = w:Tab({ Title = "Elements", Icon = "lucide:blocks", Group = "Examples" })
	local sections = elements:Topbar({ "Inputs", "Choices", "Actions" })
	local inputs, choices, actions = sections.Pages[1], sections.Pages[2], sections.Pages[3]
	inputs:Textbox({ Title = "Display name", Placeholder = "Your name", MaxLength = 32, Clearable = true })
	inputs:Slider({ Title = "Volume", Min = 0, Max = 100, Value = 64, NumericInput = true })
	inputs:Switch({ Title = "Notifications", Value = true })
	choices:SegmentedControl({ Title = "Alignment", Labels = { "Left", "Center", "Right" }, Value = 2 })
	choices:RadioGroup({ Title = "Row height", Labels = { "Small", "Medium", "Large" }, Value = 2 })
	choices:Checkbox({ Title = "Show labels", Value = true })
	actions:Button({ Title = "Show notification", OnClick = notify })
	actions:Button({
		Title = "Window settings",
		OnClick = function()
			w:OpenSettings()
		end,
	})
	actions:Button({
		Title = "Back to Workspace",
		OnClick = function()
			home:Select()
		end,
	})
	local media = w:Tab({ Title = "Library", Group = "Examples", Icon = "lucide:layers" })
	media:Section({ Title = "Profile" })
	media:Avatar({ Title = "Local user", UserId = game:GetService("Players").LocalPlayer.UserId })
	media:Badge({ Title = "V2" })
	media:Divider()
	media:Card({ Title = "WindUI", Content = "The same window and tab API used by the original examples." })
	media:Code({ Title = "Window.luau", Code = "local window = WindUI:Window({ Title = 'Workspace' })" })
	media:Image({ Image = WindUI.Creator.IconsModule:GetIcon({ Icon = "lucide:wind" }), Height = 54, ScaleType = "Fit" })
	local part = Instance.new("Part")
	part.Size = Vector3.new(4, 3, 3)
	part.Color = Color3.fromHex("76e2c3")
	media:Viewport({ Object = part, Height = 148, Interactive = true })
	local layout = w:Tab({ Title = "Layout", Icon = "lucide:layout-grid", Group = "Examples" })
	layout:SearchBar({
		Title = "Find a tab",
		Placeholder = "Filter sidebar",
		OnChange = function(v)
			w:FilterTabs(v)
		end,
	})
	local buttons = layout:HStack()
	buttons:Button({
		Title = "Home",
		OnClick = function()
			home:Select()
		end,
	})
	buttons:Button({
		Title = "Chat",
		OnClick = function()
			chat:Select()
		end,
	})
	local stack = layout:VStack()
	stack:Label({ Text = "Workspace", Weight = "Medium" })
	stack:Space({ Height = 4 })
	local group = layout:Group()
	group:Paragraph({ Title = "Keyboard", Content = "Select a slider and use the arrow keys." })
	group:Paragraph({ Title = "Touch", Content = "Tap a stop or drag the slider." })
	layout:ButtonGroup({
		Title = "Window",
		Actions = {
			{
				Title = "Fit",
				OnClick = function()
					w:Maximize()
				end,
			},
			{
				Title = "Reset",
				OnClick = function()
					w:Restore()
				end,
			},
		},
	})
	local fold = layout:Accordion({ Title = "More controls" })
	fold:ProgressBar({ Title = "Completion", Value = 85 })
	fold:IconButton({ Icon = "lucide:bell", OnClick = notify })
	w:Open()
	return w, home, chat, background, sample, style
end
end
local function slidersModule()
-- WindUI V2 slider examples. Call require(V2Sliders)(window):Select() to open this tab.
return function(window)
	local page = window:Tab({ Title = "V2 Sliders", Icon = "lucide:sliders-vertical", Group = "Examples" })
	local function heading(name)
		return page:Section({ Title = name, TextSize = 13, TextColor = "SecondaryForeground" })
	end

	-- The three examples in the WindUI V2 slider guide.
	heading("Default")
	local basic = page:Slider({ Title = "Volume", Value = 50, AccentColor = "Yellow" })

	heading("Full width")
	local full = page:Slider({ Title = "", FullWidth = true, Value = 64, AccentColor = "Yellow" })

	heading("Tooltip")
	local tip = page:Slider({
		Title = "Volume",
		Value = 40,
		IsTooltip = true,
		IsTooltipOnBottom = true,
		AccentColor = "Yellow",
		TooltipAccentColor = "Yellow",
		TooltipTitleColor = "Black",
	})

	-- Compare the other options from client/Example.client.luau over the same range.
	-- Leave space for the bubble at both ends of the track.
	local sensitivity = heading("Drag sensitivity")
	sensitivity.LabelFrame.UIPadding.PaddingTop = UDim.new(0, 30)
	local group = page:Group()
	local function labelled(title, automatic, thickness)
		return group:Slider({
			Title = title,
			Min = 0,
			Max = 1000,
			Value = 50,
			AutoSensitivity = automatic,
			Thickness = thickness,
			-- Keep the live reading in the handle so adjacent values stay visible.
			IsLabelOnBar = true,
		})
	end
	local auto = labelled("Auto", true)
	local direct = labelled("Direct", false)
	local thick = labelled("20 px track", false, 20)
	return page, basic, full, tip, auto, direct, thick
end
end
local w, home, _, background, sample = showcaseModule()(WindUI)
slidersModule()(w)
return w, home, background, sample, WindUI
