local Types = require(script.Parent.Parent.Parent.Parent.types)

type DialogType = Types.AllElementsTypes<DialogType> & Types.AllElementsType2Group<DialogType> & { [string]: any }

return function(Dialog: DialogType, Window: Types.WindowType, Library: Types.LibraryType, Settings)
	--

	local CachedValues = {}

	local RefractionsSwitch = Dialog:Switch({
		RowInset = Library.Tokens.Settings.RowInset,
		Title = "Liquid Glass",
		Value = Window.UI.ctx.glass.Enabled,
		Flag = "IsRefractions",
		OnSwitch = function(Value)
			--print("S", Value)
			Window:SetGlass({ Enabled = Value })
		end,
	})

	local CurrentTheme = Library.Creator.ThemeModule.CurrentTheme
	local Themes = {}
	local ThemesIdk = {}
	local ThemesIdk2 = {}
	local ThemesDropdown

	local function RefreshThemeValues()
		Themes = {}
		ThemesIdk = {}
		ThemesIdk2 = {}

		for Name, Theme in next, Library.Creator.ThemeModule.AllThemes do
			table.insert(Themes, { Title = Theme.Name or Name, Color = Theme.Accent.Color })
			ThemesIdk[Theme.Name or Name] = Name
			ThemesIdk2[Name] = Theme.Name or Name
		end
		CurrentTheme = Library.Creator.ThemeModule.CurrentTheme
	end

	local function SelectCurrentTheme()
		RefreshThemeValues()

		ThemesDropdown:Select(ThemesIdk2[CurrentTheme], true)
	end

	local function RefreshThemeDropdown()
		RefreshThemeValues()

		ThemesDropdown:Refresh(Themes)
		ThemesDropdown:Select(ThemesIdk2[CurrentTheme], true)
	end

	RefreshThemeValues()

	ThemesDropdown = Dialog:Dropdown({
		RowInset = Library.Tokens.Settings.RowInset,
		Title = "Theme",
		ButtonWidth = Library.Tokens.Settings.MenuWidth,
		Options = Themes :: any,
		Selected = ThemesIdk2[CurrentTheme],
		Flag = "CurrentTheme",
		--IsTween = false,
		MenuColor = "Dropdown2",
		AllowNone = false,
		OnChange = function(Value)
			local ThemeName = ThemesIdk[Value]
			if ThemeName then
				Library.Creator.ThemeModule:SetTheme(ThemeName)
			end
		end,
	})

	--

	local UserGroup = Dialog:Group()
	local UserEnabledSwitch = UserGroup:Switch({
		RowInset = Library.Tokens.Settings.RowInset,
		Title = "Show profile",
		Value = Window.User.Enabled,
		Flag = "IsUserEnabled",
		OnSwitch = function(Value)
			Window.User.Enabled = Value
		end,
	})
	local UserAnonymousSwitch = UserGroup:Switch({
		RowInset = Library.Tokens.Settings.RowInset,
		Title = "Anonymous",
		Value = Window.User.Anonymous,
		Flag = "IsUserAnonymous",
		OnSwitch = function(Value)
			Window.User.Anonymous = Value
		end,
	})

	--

	-- onchange

	Window.OnValueChange:Connect(function(K, V)
		if K == "IsRefraction" and V ~= RefractionsSwitch.Value then
			RefractionsSwitch:Set(V)
			--[[elseif K == "User" then
			print("a")]]
		end
	end)
	Window.User.OnValueChange:Connect(function(K, V)
		if K == "Enabled" and V ~= UserEnabledSwitch.Value then
			UserEnabledSwitch:Set(V)
		elseif K == "Anonymous" and V ~= UserAnonymousSwitch.Value then
			UserAnonymousSwitch:Set(V)
		end
	end)

	--auto

	Window.UI.s:on(Library.Creator.ThemeModule.OnThemeChange, function()
		SelectCurrentTheme()
	end)

	Dialog.OnOpen:Connect(function()
		RefreshThemeDropdown()

		CachedValues.IsRefractions = RefractionsSwitch.Value
		CachedValues.CurrentTheme = ThemesDropdown.Selected
		CachedValues.Enabled = UserEnabledSwitch.Value
		CachedValues.Anonymous = UserAnonymousSwitch.Value
	end)

	Settings.OnReset = function()
		RefractionsSwitch:Set(CachedValues.IsRefractions)
		ThemesDropdown:Select(CachedValues.CurrentTheme)
		UserEnabledSwitch:Set(CachedValues.Enabled)
		UserAnonymousSwitch:Set(CachedValues.Anonymous)
	end
	Settings.OnConfirm = function()
		Settings:Close()
	end
end
