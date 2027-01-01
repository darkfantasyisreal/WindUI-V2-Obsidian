local Types = require(script.Parent.Parent.Parent.types)
local Creator = require(script.Parent.Parent.Parent.modules.creator)

local Modules = script.Parent.Parent.Parent.modules
local Tokens = require(Modules.Tokens)
local Chrome = require(Modules.Chrome)
local UI = require(Modules.UI)
local Motion = require(Modules.Motion)
local WindowModule = {
	DefaultRadius = Tokens.Radius.Window,

	DefaultSize = Vector2.new(800, 560),
	DefaultMinSize = Vector2.new(360 * Creator.GlobalScale, 200 * Creator.GlobalScale),
	DefaultMaxSize = Vector2.new(620 * Creator.GlobalScale, 480 * Creator.GlobalScale),
}

local TabModule = require(script.Parent.Tab)
--local StretchButtonModule = require(script.Parent.StretchButton)
local ModalModule = require(script.Parent.Modal)
local ButtonModule = require(script.Parent.Button)
local ConfigModule = require(script.Parent.Parent.Parent.modules.config)
local TagModule = require(script.Parent.Tag)
--local SearchModule = require(script.Parent.Parent.core.search)
local BottomButtonModule = require(script.Parent.BottomButton)
local SettingsModule = require(script.Parent.Parent.core.settings)
local AdvancedDialogModule = require(script.Parent.AdvancedDialog)

local LastWindowClicked = nil

function WindowModule:New(Properties: Types.WindowPropertiesType, Library: Types.LibraryType)
	local Window: Types.WindowType =
		{
			Index = Creator:GenerateGUID(),

			Icon = Properties.Icon,
			Title = Properties.Title or "WindUI",
			Author = Properties.Author,
			Desc = Properties.Desc or Properties.Description or Properties.Author or "",

			Size = Properties.Size or WindowModule.DefaultSize,
			MinSize = Properties.MinSize or WindowModule.DefaultMinSize,
			MaxSize = Properties.MaxSize or WindowModule.DefaultMaxSize,

			Radius = Properties.Radius or WindowModule.DefaultRadius,
			SidebarWidth = Properties.SidebarWidth or Properties.SidebarOnlyIcon and ((math.round(
				12 * Creator.GlobalScale
			) * 2) + (math.round(4 * Creator.GlobalScale) * 2)) or Tokens.Size.Sidebar,
			SidebarOnlyIcon = Properties.SidebarOnlyIcon or false,
			DragWidth = Properties.DragWidth or 140,

			ElementRadius = 0,

			User = Properties.User or { Anonymous = false, Enabled = false },

			--TopbarStyle = Properties.TopbarStyle or "Default",

			Padding = math.round(4 * Creator.GlobalScale),

			IconColor = Properties.IconColor or "WindowIcon",
			IconSize = Properties.IconSize or 18,

			IsRefraction = Properties.IsRefraction ~= false and Creator.EditableSupported,

			Opened = false,
			ShowingSomething = false,

			ShowSomething = nil,
			HideSomething = nil,

			BottomButton = nil,

			--IsSearchBar = Properties.IsSearchBar or false,
			--IsSidebarToggle = Properties.IsSidebarToggle or false,

			IsFlat = Properties.IsFlat or false,

			AccentColor = Properties.AccentColor or "Primary",
			AccentForegroundColor = Properties.AccentForegroundColor or "PrimaryForeground",

			Holder = nil,

			Open = nil,
			Close = nil,
			Destroy = nil,

			SetTitle = nil,

			Tab = nil,
			Tag = nil,
			Dialog = nil,
			AdvancedDialog = nil,

			DarkeningFrame = nil,

			ActiveDialogs = {},

			Config = Properties.Config,
			Flags = {},

			AllElementsWithFlag = {},
			AllElements = {},

			OnValueChange = nil,
			OnValueChangeFuncs = {},

			--

			--FileSystemModule = nil,
		}

	Window.ElementRadius = math.max(0, Window.Radius - (Window.IsFlat and 9 or 6))
	Window.Compact = Properties.Compact == true
	if Properties.Theme then
		Library:SetTheme(Properties.Theme)
	end
	local themes = Creator.ThemeModule
	local function palette(name)
		if name == "Obsidian" or name == "LiquidGlass" or name == "HighContrast" then
			return name
		end
		local colors = { BaseTheme = Tokens.Themes[name] and name or "Dark" }
		for key, tag in pairs({
			Base = "Background",
			Panel = "Panel",
			Field = "Element",
			Ink = "Foreground",
			Muted = "SecondaryForeground",
			Accent = "Primary",
			OnAccent = "PrimaryForeground",
			Selected = "Tab",
		}) do
			local c = themes:GetProperty(tag)
			if c then
				colors[key] = c.Color
			end
		end
		return colors
	end
	local ui = UI.new(
		{ Theme = palette(themes.CurrentTheme), Glass = Properties.Glass, ReducedMotion = Properties.ReducedMotion },
		Creator
	)
	Window.UI = ui
	ui.ctx.flat = Window.IsFlat
	if Properties.IsRefraction == false then
		ui.ctx.glass.Enabled = false
	end
	Window.IsRefraction = Window.IsRefraction and ui.ctx.glass.Enabled
	ui.s:on(themes.OnThemeChange, function(name)
		ui:theme(palette(name))
	end)
	function Window:SetTheme(name)
		Library:SetTheme(name)
		return self
	end
	function Window:SetGlass(options)
		if options.Enabled ~= nil then
			self.IsRefraction = options.Enabled and Creator.EditableSupported
		end
		ui:material(options)
		return self
	end
	function Window:SetReducedMotion(value)
		ui.ctx.reduced = value
		if value and self.Opened and not self.ShowingSomething then
			self:SkipIntro()
		end
		return self
	end

	local IsOpening = false
	--local IsSearchBarOpened = false

	--local SettingsOpened = false

	local TopbarHeight = math.round(16 * Creator.GlobalScale) * 2

	local ResizeTweenTime = 0.1

	Window.OnValueChange = Creator.SignalModule:New(Window.OnValueChangeFuncs)

	Window.User.OnValueChangeFuncs = {}

	--print(TopbarHeight)

	Window.Size = Vector2.new(
		math.clamp(Window.Size.X, Window.MinSize.X, Window.MaxSize.X),
		math.clamp(Window.Size.Y, Window.MinSize.Y, Window.MaxSize.Y)
	)

	Window.Flags = setmetatable({}, {
		__index = function(_, Flag: string): any
			local element = Window.AllElementsWithFlag[Flag]
			return if element then element.Value else nil
		end,
		__newindex = function(_, Flag: string, Value: any)
			local element = Window.AllElementsWithFlag[Flag]
			if element and element.Set then
				element:Set(Value)
				return
			end
			task.spawn(function()
				repeat
					task.wait()
				until ui.s.dead or (Window.AllElementsWithFlag[Flag] and Window.AllElementsWithFlag[Flag].Set)
				if ui.s.dead then
					return
				end

				Window.AllElementsWithFlag[Flag]:Set(Value)
			end)
		end,
		__iter = function()
			local key: string?
			return function()
				local element
				key, element = next(Window.AllElementsWithFlag, key)
				if key then
					--print(key, element)
					return key, element.Value
				end
				return nil
			end
		end,
	}) :: any

	if Window.Config and Window.Config.Path then
		local Config = ConfigModule:Init(Window, Creator)
		Window.Config = setmetatable({}, {
			__index = function(_, Key: string)
				return Config[Key]
			end,
			__newindex = function(_, Key: string, Value: any)
				if Key == "Path" and typeof(Value) == "string" then
					Config:SetPath(Value)
				else
					Config[Key] = Value
				end
			end,
			__iter = function()
				return next, Config
			end,
		}) :: any
	end

	table.insert(Library.Windows, Window)

	-- activity

	local _WindowActivity = Library.Island:Activity({
		ID = "Window" .. Window.Index,

		SmallLeftIcon = Window.Icon,
		--SmallLeftIcon = "solar:notebook-minimalistic-bold",
		SmallLeftIconColor = Window.IconColor,
		SmallRightTitle = Window.Title,

		SmallIcon = Window.Icon,
		SmallIconColor = Window.IconColor,
		SmallTitle = Window.Title,

		--Hidden = true,

		OpenBigOnHold = true,

		BigSize = Vector2.new(360, 66),
		BigLeft = {
			Library.Island.Templates:Title({
				Icon = Window.Icon,
				Title = Window.Title,
				Content = Window.Author,

				IconColor = Window.IconColor,
			}),
		},
		BigRight = {
			Library.Island.Templates:Buttons({
				Actions = {
					{
						Title = "Unload",
						AccentColor = "RedHalf2Transparent",
						TitleColor = "Red",
						OnClick = function()
							Window:Destroy()
						end,
					},
					{
						Title = "Show",
						AccentColor = Window.AccentColor,
						TitleColor = Window.AccentForegroundColor,
						OnClick = function()
							if Window.Opened then
								Window:Close()
							else
								Window:Open()
							end
						end,
					},
				},
			}),
		},

		OnClick = function(CurrentActivity)
			--CurrentActivity:Hide()
			--Library.Island:RefreshActivities()

			if Window.Opened then
				Window:Close()
			else
				Window:Open()
			end
		end,
	})

	--Window.FileSystemModule = require(script.Parent.Parent.Parent.modules.creator.FileSystem):Init(Library, Window)

	local ShadowFrame = Creator:New("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		Name = "Shadow",
		BackgroundTransparency = 1,
	}, {
		Creator:New("UICorner", {
			Name = "Corner",
			CornerRadius = UDim.new(0, Window.Radius),
		}),
		Creator:New("UIShadow", {
			Name = "Shadow",
			BlurRadius = UDim.new(0, 48),
			ThemeTag = {
				Color = "Shadow",
			},
		}),
	})

	local DarkeningFrame = Creator:DynamicShape(Window.Radius, "Squircle", {
		Size = UDim2.new(1, 0, 1, 0),
		ImageTransparency = 1,
		ImageColor3 = Color3.fromRGB(0, 0, 0),
		Name = "Darkening",
		ZIndex = 999999999,
		Active = true,
		Visible = false,
	})

	Window.DarkeningFrame = DarkeningFrame

	--local DarkeningFrameInput = Creator:GenerateGUID()
	ui.s:on(DarkeningFrame.InputBegan, function(Input: InputObject) -- damn i love this input system
		if next(Window.ActiveDialogs) == nil then
			return
		end

		if Creator:IsInputClick(Input) and not Creator:IsInputExist(Input) then
			--Creator.CurrentInput = DarkeningFrameInput
			Creator:AddInput(Input)
		end
	end)

	local WindowHolder = Creator:New("Frame", {
		--AutomaticSize = "XY",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 0),
		Parent = Library.ScreenGui:FindFirstChild("Windows"),
		--AnchorPoint = Vector2.new(0.5, 0.5),
		--Position = UDim2.new(0.5, 0, 0.5, 0),
		Position = UDim2.new(0.5, -Window.Size.X / 2, 0.5, -Window.Size.Y / 2),
		Name = "Window",
		Visible = false,
		ZIndex = 0,
	}, {
		ShadowFrame,
		DarkeningFrame,

		Creator:New("Frame", {
			Name = "Blur",
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			--BackgroundTransparency = 0,
			--ThemeTag = {
			--	BackgroundColor3 = "BackgroundHalfTransparent",
			--},
			ZIndex = -99999,
		}, {
			Creator:New("UICorner", {
				CornerRadius = UDim.new(0, Window.Radius),
			}),
			Creator:New("UIBlur", {
				Strength = "Heavy",
				Color = Color3.fromHex("#ffffff"),
			}),
		}),
	})

	Window.Holder = WindowHolder
	Window.ScreenGui = Library.ScreenGui._Instance
	local scale = Creator:New("UIScale", { Parent = WindowHolder, Scale = 1 })
	require(Modules.Overlay).attach(Window, WindowHolder._Instance)
	ui.s:on(WindowHolder.Destroying, function()
		local index = table.find(Library.Windows, Window)
		if index then
			table.remove(Library.Windows, index)
		end
		if LastWindowClicked == Window.Index then
			LastWindowClicked = nil
		end
		ui.s:destroy()
	end)

	ui.s:on(WindowHolder.InputBegan, function(Input: InputObject)
		if Creator:IsInputClick(Input) then
			if LastWindowClicked and LastWindowClicked ~= Window.Index then
				return
			end

			LastWindowClicked = Window.Index

			WindowHolder.ZIndex = 9999

			for _, OtherWindow in next, Library.Windows do
				if OtherWindow.Index ~= Window.Index then
					OtherWindow.Holder.ZIndex = 0
				end
			end
		end
	end)

	ui.s:on(WindowHolder.InputEnded, function(Input: InputObject)
		if Creator:IsInputClick(Input) then
			if LastWindowClicked and LastWindowClicked ~= Window.Index then
				return
			end

			LastWindowClicked = nil
		end
	end)

	local WindowStaticHolder = Creator:New("Frame", {
		AutomaticSize = "XY",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 0),
		Parent = WindowHolder,
		--AnchorPoint = Vector2.new(0.5, 0.5),
		--Position = UDim2.new(0.5, 0, 0.5, 0),
		Name = "Static",
	})
	local WindowCanvasGroupHolder =
		Creator:New("CanvasGroup", { -- canvas group are suck bcus its so blury on lowend deviceds bruh
			AutomaticSize = "XY",
			BackgroundTransparency = 1,
			Size = UDim2.new(0, 0, 0, 0),
			Parent = WindowHolder,
			Name = "Transparency",
			GroupTransparency = 1,
		})

	local WindowContentHolder = Creator:New("Frame", {
		AutomaticSize = "XY",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 0, 0, 0),
		Parent = WindowCanvasGroupHolder,
		Name = "Content",
	}, {
		Creator:New("UIListLayout", {
			FillDirection = "Vertical",
			Padding = UDim.new(0, 0),
		}),
	})

	local UserFrameHeight = math.round(TopbarHeight * 1.5)

	local UserFrame = Creator:New("TextButton", {
		Size = UDim2.new(1, -Window.Radius, 0, UserFrameHeight),
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		ZIndex = 99999999,
		Active = true,
		Visible = Window.User and Window.User.Enabled or false,
	}, {
		Creator:New("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			ClipsDescendants = true,
			BackgroundTransparency = 1,
			Name = "Mask",
			ZIndex = 0,
		}, {
			Creator:DynamicShape(Window.Radius, "Squircle-TL-BL", {
				Size = UDim2.new(1, 0, 2, 0),
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, 0),
				Name = "Cut",
				ThemeTag = {
					ImageColor3 = "Background",
				},
			}, {
				Creator:New("UIGradient", {
					ThemeTag = {
						Color = "HeaderHalfGradient",
					},
					Rotation = 90,
				}),
			}),
		}),
		Creator:DynamicShape(Window.Radius - Window.Padding, "Squircle", {
			Name = "Background",
			Size = UDim2.new(1, -Window.Padding * 2, 1, -Window.Padding * 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			ThemeTag = {
				ImageColor3 = "UserFrame",
			},
			Active = true,
		}, {
			Creator:DynamicShape(999, "Squircle", {
				Size = UDim2.new(0, UserFrameHeight - (Window.Padding * 4), 0, UserFrameHeight - (Window.Padding * 4)),
				ThemeTag = {
					ImageColor3 = "UserIcon",
				},
				Name = "User",
			}, {
				Creator:New("ImageLabel", {
					Size = UDim2.new(1, 0, 1, 0),
					--[[Image = Creator.Services.Players:GetUserThumbnailAsync(
						Creator.Services.Players.LocalPlayer.UserId,
						Enum.ThumbnailType.HeadShot,
						Enum.ThumbnailSize.Size420x420
					),]]
					Name = "Icon",
					BackgroundTransparency = 1,
				}, {
					Creator:New("UICorner", {
						CornerRadius = UDim.new(1, 0),
					}),
				}),
			}),
			Creator:New("Frame", {
				Size = UDim2.new(1, (-(UserFrameHeight - (Window.Padding * 4)) - (Window.Padding * 2)), 1, 0),
				BackgroundTransparency = 1,
				Name = "VStack",
				Visible = true,
			}, {
				Creator:New("UIListLayout", {
					FillDirection = "Vertical",
					VerticalAlignment = "Center",
					Padding = UDim.new(0, 1),
				}),
				Creator:New("TextLabel", {
					Name = "UserDisplayName",
					Text = Window.User and Window.User.Anonymous and "Anonymous"
						or Creator.Services.Players.LocalPlayer.DisplayName,
					TextSize = 16,
					ThemeTag = {
						TextColor3 = "UserFrameTitle",
					},
					FontFace = Creator:SetFont("Medium"),
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = "Y",
					TextTruncate = "AtEnd",
					TextXAlignment = "Left",
				}),
				Creator:New("TextLabel", {
					Name = "UserName",
					Text = Window.User and Window.User.Anonymous and "@anonymous"
						or "@" .. Creator.Services.Players.LocalPlayer.Name,
					TextSize = 13,
					ThemeTag = {
						TextColor3 = "UserFrameContent",
					},
					FontFace = Creator:SetFont("Regular"),
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 0),
					AutomaticSize = "Y",
					TextTruncate = "AtEnd",
					TextXAlignment = "Left",
				}),
			}),
			Creator:New("UIPadding", {
				PaddingTop = UDim.new(0, Window.Padding),
				PaddingLeft = UDim.new(0, Window.Padding),
				PaddingRight = UDim.new(0, Window.Padding),
				PaddingBottom = UDim.new(0, Window.Padding),
			}),
			Creator:New("UIListLayout", {
				FillDirection = "Horizontal",
				VerticalAlignment = "Center",
				Padding = UDim.new(0, Window.Padding * 2),
			}),
		}),
	})

	if Window.User and Window.User.OnClick then
		ui.s:on(UserFrame.InputBegan, function(Input: InputObject)
			if Creator:IsInputMove(Input) then
				local UserFrameHoverColor =
					Creator.ThemeModule:SetThemeTag(UserFrame.Background, "ImageColor3", "UserFrameHover")

				Creator.TweenModule
					:Tween(UserFrame.Background, 0.12, {
						ImageColor3 = UserFrameHoverColor.Color,
						ImageTransparency = UserFrameHoverColor.Transparency,
					})
					:Play()
			end
		end)

		ui.s:on(UserFrame.InputEnded, function(Input: InputObject)
			if Creator:IsInputMove(Input) then
				local UserFrameColor = Creator.ThemeModule:SetThemeTag(UserFrame.Background, "ImageColor3", "UserFrame")

				Creator.TweenModule
					:Tween(
						UserFrame.Background,
						0.12,
						{ ImageColor3 = UserFrameColor.Color, ImageTransparency = UserFrameColor.Transparency }
					)
					:Play()
			end
		end)
	end

	task.spawn(function()
		UserFrame.Background.User.Icon.Image = Creator.Services.Players:GetUserThumbnailAsync(
			Window.User and Window.User.Anonymous and 1 or Creator.Services.Players.LocalPlayer.UserId,
			Enum.ThumbnailType.HeadShot,
			Enum.ThumbnailSize.Size180x180
		)
	end)

	local SidebarResizeIndicator
	local SidebarResize
	if not Window.SidebarOnlyIcon then
		SidebarResizeIndicator = Creator:DynamicShape(999, "Squircle", {
			Size = UDim2.new(0, 4, 0, 56 * Creator.GlobalScale), -- UDim2.new(0, 4, 0, 64 * Creator.GlobalScale)
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Name = "Indicator",
			ThemeTag = {
				ImageColor3 = "IndicatorHidden",
			},
		})
		SidebarResize = Creator:New("Frame", {
			Size = UDim2.new(0, Window.Padding, 0, (64 * Creator.GlobalScale)),
			BackgroundTransparency = 1,
			Name = "Resize",
			ZIndex = 999999999,
			Active = true,
		}, {
			SidebarResizeIndicator,
		})
	end

	local WindowFrame = ui:frame(
		WindowContentHolder,
		"Background",
		UDim2.fromOffset(Window.Size.X, Window.Size.Y),
		nil,
		"Panel",
		Window.Radius
	)
	WindowFrame.Active = true
	local chrome = Chrome.new(Window, WindowFrame, Properties)
	Window.Chrome = chrome
	local Title = chrome.Title
	local sidebar = WindowFrame.Content.Sidebar
	local tabs = ui:make("CanvasGroup", sidebar, "TabsHolder", UDim2.fromScale(1, 1))
	local scroll = ui:scroll(tabs, "Scroll", UDim2.fromScale(1, 1), nil, 3, Tokens.Chrome.NavPadding)
	scroll.ScrollBarThickness = 0
	local empty = ui:text(scroll, "No matching tabs", UDim2.new(1, 0, 0, 36), nil, "Label", "Muted", true)
	empty.Visible = false
	scroll.UIListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	UserFrame.Parent = tabs
	UserFrame.Size = UDim2.new(1, 0, 0, UserFrameHeight)
	if SidebarResize then
		SidebarResize.Parent = sidebar
		SidebarResize.Position = UDim2.fromScale(1, 0.5)
		SidebarResize.AnchorPoint = Vector2.new(0.5, 0.5)
	end

	local WindowUser = Window.User

	if WindowUser and WindowUser ~= {} then
		function WindowUser:SetEnabled(Value)
			WindowUser.Enabled = Value

			UserFrame.Visible = Value and not Window.SidebarOnlyIcon
			scroll.UIPadding.PaddingBottom = UDim.new(0, UserFrame.Visible and UserFrameHeight or Window.Padding)
		end
		function WindowUser:SetAnonymous(Value)
			WindowUser.Anonymous = Value

			UserFrame.Background.User.Icon.Image = ""

			task.spawn(function()
				UserFrame.Background.User.Icon.Image = Creator.Services.Players:GetUserThumbnailAsync(
					Value and 1 or Creator.Services.Players.LocalPlayer.UserId,
					Enum.ThumbnailType.HeadShot,
					Enum.ThumbnailSize.Size180x180
				)
			end)
			UserFrame.Background.VStack.UserDisplayName.Text = Value and "Anonymous"
				or Creator.Services.Players.LocalPlayer.DisplayName
			UserFrame.Background.VStack.UserName.Text = Value and "@anonymous"
				or "@" .. Creator.Services.Players.LocalPlayer.Name
		end

		WindowUser.OnValueChange = Creator.SignalModule:New(WindowUser.OnValueChangeFuncs)

		--[[if WindowUser.Anonymous then
			WindowUser:SetAnonymous(true)
		end]]
	end

	Window.User = setmetatable({}, {
		__index = function(_, Key: string)
			return WindowUser[Key]
		end,
		__newindex = function(_, Key: string, Value: any)
			if Key == "Enabled" and typeof(Value) == "boolean" then
				WindowUser:SetEnabled(Value)
			elseif Key == "Anonymous" and typeof(Value) == "boolean" then
				WindowUser:SetAnonymous(Value)
			else
				WindowUser[Key] = Value
			end

			for _, Func in next, WindowUser.OnValueChangeFuncs or {} do
				task.spawn(function()
					local _, _ = pcall(function(...)
						return Func(Key, Value)
					end)
				end)
			end
		end,
		__iter = function()
			return next, WindowUser
		end,
	}) :: any

	local DragIndicatorBackground = Creator:DynamicShape(9999, "Squircle", {
		Size = UDim2.new(1, 0, 1, 0),
		Name = "Background",
		ThemeTag = {
			ImageColor3 = "Indicator",
		},
	}, nil, nil, true, nil, Vector2.new(Window.SidebarWidth * 2, Window.SidebarWidth), false)

	local DragIndicatorBackground2 = Creator:DynamicShape(9999, "Squircle", {
		Size = UDim2.new(1, 0, 1, 0),
		Name = "Background2",
		ThemeTag = {
			ImageColor3 = "BackgroundTransparent",
		},
	}, nil, nil, true, nil, Vector2.new(Window.SidebarWidth * 2, Window.SidebarWidth), false)

	local BottomFrame = Creator:New("Frame", {
		Name = "Bottom",
		Size = UDim2.new(1, 0, 0, math.round(10 * Creator.GlobalScale)),
		Position = UDim2.new(0, 0, 1, 0),
		AutomaticSize = "Y",
		BackgroundTransparency = 1,
		Parent = WindowHolder,
	}, {
		Creator:New("Frame", {
			--Text = "",
			Name = "Drag",
			Size = UDim2.new(0, Window.DragWidth + (4.5 * Creator.GlobalScale * 2), 1, 0),
			--AutomaticSize = "X",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			Active = true,
		}, {
			Creator:New("TextButton", { -- hitbox
				Text = "",
				Name = "Hitbox",
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Active = true,
				ZIndex = 9999,
			}),
			Creator:New("Frame", {
				Size = UDim2.new(0, Window.DragWidth, 0, 5),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, Window.Padding),
				Name = "Indicator",
				BackgroundTransparency = 1,
				--ImageTransparency = 1,
				--[[ThemeTag = {
					ImageColor3 = "Indicator",
				},]]
			}, {
				Creator:New("Frame", {
					Name = "Blur",
					Size = UDim2.new(1, 0, 1, 0),
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0.5, 0, 0.5, 0),
					BackgroundTransparency = 1,
				}, {
					Creator:New("UICorner", {
						CornerRadius = UDim.new(1, 0),
					}),
					Creator:New("UIBlur", {
						Strength = "Medium",
					}),
				}),
				DragIndicatorBackground,
				DragIndicatorBackground2,
				Creator:New("TextButton", {
					Name = "Buttons",
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundTransparency = 1,
				}, {
					Creator:New("UIListLayout", {
						FillDirection = "Horizontal",
						Padding = UDim.new(0, Window.Padding),
						VerticalAlignment = "Center",
						HorizontalAlignment = "Center",
					}),
					Creator:New("UIPadding", {
						PaddingLeft = UDim.new(0, Window.Padding),
						PaddingRight = UDim.new(0, Window.Padding),
					}),
				}),
			}),
			--Creator:New("UIPadding", {}),
		}),

		Creator:New("Frame", {
			Name = "Resize",
			Size = UDim2.new(0, 18, 0, 18),
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, math.round(7 * Creator.GlobalScale), 0, math.round(7 * Creator.GlobalScale)),
			BackgroundTransparency = 1,
			Active = true,
		}, {
			Creator:New("ImageLabel", {
				Name = "Indicator",
				Image = "rbxassetid://127698418912943",
				Size = UDim2.new(0, 27 * Creator.GlobalScale, 0, 27 * Creator.GlobalScale),
				AnchorPoint = Vector2.new(1, 1),
				Position = UDim2.new(1, 0, 1, 0),
				ThemeTag = {
					ImageColor3 = "Indicator",
				},
			}),
		}),
	})

	-- topbar

	local expandedWidth = Properties.SidebarWidth or Tokens.Size.Sidebar
	local requested = Window.Size
	local collapsed = Window.SidebarOnlyIcon
	local zoomOffset = Vector2.zero
	local function navigation(animate)
		local narrow = collapsed or Window.Size.X < Tokens.Chrome.MinSplit
		Window.SidebarOnlyIcon = narrow
		local width = narrow and Tokens.Size.Rail
			or math.clamp(
				expandedWidth,
				Tokens.Chrome.MinSidebar,
				math.min(Tokens.Chrome.MaxSidebar, math.floor(Window.Size.X * 0.4))
			)
		Window.SidebarWidth = width
		chrome:resize(narrow, width, animate == true)
		UserFrame.Visible = not narrow and Window.User.Enabled
		if SidebarResize then
			SidebarResize.Visible = not narrow
		end
		local top = chrome.Bar.Size.Y.Offset + chrome.BrandInset
		scroll.UIListLayout.Padding = UDim.new(0, chrome.Short and 0 or 3)
		scroll.Position = UDim2.fromOffset(0, top)
		scroll.Size = UDim2.new(1, 0, 1, -top)
		local gap = narrow and Tokens.Chrome.RailPadding or Tokens.Chrome.NavPadding
		scroll.UIPadding.PaddingLeft = UDim.new(0, gap)
		scroll.UIPadding.PaddingRight = UDim.new(0, gap)
		scroll.UIPadding.PaddingTop = UDim.new(0, chrome.Short and 0 or 4)
		scroll.UIPadding.PaddingBottom = UDim.new(0, UserFrame.Visible and UserFrameHeight or gap)
		for _, tab in pairs(Window.Tabs or {}) do
			tab:UpdateRail(narrow)
		end
		if Window.TabGroups then
			Window:FilterTabs(Window.Query)
		end
	end
	function Window:FilterTabs(query)
		local nextQuery = string.lower(query or "")
		if nextQuery ~= self.Query then
			scroll.CanvasPosition = Vector2.zero
		end
		self.Query = nextQuery
		local matched = false
		for _, group in pairs(self.TabGroups) do
			group.Header.Visible = false
		end
		for _, tab in pairs(self.Tabs or {}) do
			tab.HolderFrame.Visible = self.Query == ""
				or string.find(string.lower(tab.Title), self.Query, 1, true) ~= nil
			matched = matched or tab.HolderFrame.Visible
			if tab.NavigationGroup and tab.HolderFrame.Visible and not self.SidebarOnlyIcon and not chrome.Short then
				tab.NavigationGroup.Header.Visible = true
			end
		end
		empty.Visible = not self.SidebarOnlyIcon and self.Query ~= "" and not matched
	end
	function Window:Collapse(value)
		collapsed = if value == nil then not collapsed else value
		navigation(self.Opened)
		return self
	end
	local function bounds()
		local v = Library.ScreenGui.AbsoluteSize / math.max(0.1, Creator.UIScale)
		if v.X <= 0 or v.Y <= 0 then
			return Window.MaxSize
		end
		return Vector2.new(math.max(1, v.X - 16), math.max(1, v.Y - 38))
	end
	local function fit(size)
		local limit = bounds()
		return Vector2.new(
			math.min(limit.X, math.clamp(size.X, Window.MinSize.X, Window.MaxSize.X)),
			math.min(limit.Y, math.clamp(size.Y, Window.MinSize.Y, Window.MaxSize.Y))
		)
	end
	function Window:Resize(size: Vector2)
		requested = size or requested
		local fitted = fit(self.Maximized and self.MaxSize or requested)
		self.Size = fitted
		WindowFrame.Size = UDim2.fromOffset(fitted.X, fitted.Y)
		WindowHolder.Size = WindowFrame.Size
		WindowHolder.Position = UDim2.new(0.5, -fitted.X / 2 + zoomOffset.X, 0.5, -fitted.Y / 2 + zoomOffset.Y)
		navigation()
		return self
	end
	function Window:Maximize(value)
		self.Maximized = if value == nil then not self.Maximized else value
		return self:Resize()
	end
	ui.s:on(Library.ScreenGui:GetPropertyChangedSignal("AbsoluteSize"), function()
		Window:Resize()
	end)
	local function ResetHolderSize()
		WindowHolder.Size = WindowFrame.Size
	end
	Window:Resize()

	ui.s:on(WindowFrame:GetPropertyChangedSignal("AbsoluteSize"), ResetHolderSize)
	ResetHolderSize()

	--  window drag

	local IsWindowDragHolding = false --
	local IsDragHandleHovering = false
	local IsWindowMoved = false
	local IsBottomBarOpened = false

	--

	local WindowDragWrapper = Creator.DragModule:New(
		WindowHolder,
		{ BottomFrame.Drag.Hitbox, chrome.Heading, chrome.Brand },
		function(Frame: Instance)
			IsWindowMoved = false

			--print("a", Frame)

			if Frame == BottomFrame.Drag.Hitbox then
				IsWindowDragHolding = true

				--[[local IndicatorHoldColor =
			Creator.ThemeModule:SetThemeTag(BottomFrame.Drag.Indicator, "ImageColor3", "IndicatorHold")
			
			Creator.TweenModule
			:Tween(
				BottomFrame.Drag.Indicator,
				0.07,
				{ ImageColor3 = IndicatorHoldColor.Color, ImageTransparency = IndicatorHoldColor.Transparency }
				)
				:Play()
				]]
			end
		end,
		function(Frame: Instance)
			if Frame == BottomFrame.Drag.Hitbox then
				IsWindowDragHolding = false

				if IsDragHandleHovering then
					return
				end

				local DragIndicatorColor =
					Creator.ThemeModule:SetThemeTag(DragIndicatorBackground, "ImageColor3", "Indicator")

				Creator.TweenModule
					:Tween(DragIndicatorBackground, 0.22, {
						ImageColor3 = DragIndicatorColor.Color,
						ImageTransparency = DragIndicatorColor.Transparency,
					})
					:Play()
			end
		end,
		function(Frame: Instance)
			IsWindowMoved = true
		end,
		true
	)

	local BottomBar = BottomButtonModule:Init({ Holder = BottomFrame.Drag.Indicator.Buttons, Window = Window })

	do
		ui.s:on(BottomFrame.Drag.Hitbox.InputBegan, function(Input: InputObject)
			if Creator:IsInputMove(Input) then
				IsDragHandleHovering = true

				if not IsWindowDragHolding and not IsBottomBarOpened then
					local DragIndicatorColor =
						Creator.ThemeModule:SetThemeTag(DragIndicatorBackground, "ImageColor3", "IndicatorHold")

					Creator.TweenModule
						:Tween(DragIndicatorBackground, 0.13, {
							ImageColor3 = DragIndicatorColor.Color,
							ImageTransparency = DragIndicatorColor.Transparency,
						})
						:Play()
				end
			end
		end)

		ui.s:on(BottomFrame.Drag.Hitbox.InputEnded, function(Input: InputObject)
			if Creator:IsInputMove(Input) then
				--print(IsWindowDragHolding)
				IsDragHandleHovering = false

				if not IsWindowDragHolding then
					local DragIndicatorColor =
						Creator.ThemeModule:SetThemeTag(DragIndicatorBackground, "ImageColor3", "Indicator")

					Creator.TweenModule
						:Tween(DragIndicatorBackground, 0.22, {
							ImageColor3 = DragIndicatorColor.Color,
							ImageTransparency = DragIndicatorColor.Transparency,
						})
						:Play()
				end
			end
		end)

		-- bottom bar
		ui.s:on(BottomFrame.Drag.Hitbox.MouseButton1Click, function()
			if not IsWindowMoved and not IsBottomBarOpened then
				IsBottomBarOpened = true
				WindowDragWrapper:Disable()

				BottomBar.Enabled = true
				BottomBar:Show()

				--BottomFrame.Drag.Indicator.Buttons.ZIndex = 999999999
				BottomFrame.Drag.Hitbox.Visible = false

				Creator.TweenModule
					:Tween(BottomFrame.Drag.Indicator, 0.56, {
						Size = UDim2.new(
							0,
							(BottomFrame.Drag.Indicator.Buttons.UIListLayout.AbsoluteContentSize.X / Creator.UIScale)
								+ (Window.Padding * 2),
							0,
							BottomBar.Size + (Window.Padding * 2)
						),
					}, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
					:Play()

				local BottomBarColor =
					Creator.ThemeModule:SetThemeTag(DragIndicatorBackground2, "ImageColor3", "BottomBar")

				Creator.TweenModule
					:Tween(DragIndicatorBackground2, 0.28, {
						ImageColor3 = BottomBarColor.Color,
						ImageTransparency = BottomBarColor.Transparency,
					})
					:Play()

				local DragIndicatorColor =
					Creator.ThemeModule:SetThemeTag(DragIndicatorBackground, "ImageColor3", "Indicator")

				Creator.TweenModule
					:Tween(DragIndicatorBackground, 0.22, {
						ImageColor3 = DragIndicatorColor.Color,
						ImageTransparency = DragIndicatorColor.Transparency,
					})
					:Play()
			end
		end)

		ui.s:on(Creator.Services.UserInputService.InputEnded, function(Input: InputObject)
			if
				IsBottomBarOpened
				and Creator:IsInputClick(Input)
				and not (
					Creator:IsPointInFrame(Creator:GetCursor(Input), BottomFrame.Drag.Indicator.Buttons)
					or Creator:IsPointInFrame(Creator:GetCursor(Input), BottomFrame.Drag)
				)
			then
				IsBottomBarOpened = false
				WindowDragWrapper:Enable()

				BottomBar.Enabled = false
				BottomBar:Hide()

				--BottomFrame.Drag.Indicator.Buttons.ZIndex = 0
				BottomFrame.Drag.Hitbox.Visible = true

				Creator.TweenModule
					:Tween(BottomFrame.Drag.Indicator, 0.5, {
						Size = UDim2.new(0, Window.DragWidth, 0, 5),
					}, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
					:Play()

				local BottomBarColor =
					Creator.ThemeModule:SetThemeTag(DragIndicatorBackground2, "ImageColor3", "BackgroundTransparent")

				Creator.TweenModule
					:Tween(DragIndicatorBackground2, 0.13, {
						ImageColor3 = BottomBarColor.Color,
						ImageTransparency = BottomBarColor.Transparency,
					})
					:Play()
			end
		end)
	end

	-- * sidebar resize
	do
		if SidebarResize then
			local IsSidebarResizeHolding = false
			local IsSidebarResizeHovering = false
			local SidebarResizeInput
			ui.s:on(Creator.Services.UserInputService.WindowFocusReleased, function()
				if SidebarResizeInput then
					IsSidebarResizeHolding = false
					SidebarResizeInput = Creator:RemoveInput(SidebarResizeInput)
				end
			end)
			--local CurrentFingerInput = nil
			--local OldInputPos = nil

			local ResizeStartX: number
			local ResizeStartWidth: number

			ui.s:on(SidebarResize.MouseEnter, function()
				IsSidebarResizeHovering = true

				if not IsSidebarResizeHolding then
					local ResizeIndicatorColor =
						Creator.ThemeModule:SetThemeTag(SidebarResizeIndicator, "ImageColor3", "IndicatorHover")

					Creator.TweenModule
						:Tween(SidebarResizeIndicator, 0.13, {
							ImageColor3 = ResizeIndicatorColor.Color,
							ImageTransparency = ResizeIndicatorColor.Transparency,
							--Size = UDim2.new(0, 4, 0, 64 * Creator.GlobalScale),
						})
						:Play()
				end
			end)

			ui.s:on(SidebarResize.InputEnded, function(Input: InputObject)
				if not Creator:IsInputMove(Input) then
					return
				end

				IsSidebarResizeHovering = false

				if not IsSidebarResizeHolding then
					local ResizeIndicatorColor =
						Creator.ThemeModule:SetThemeTag(SidebarResizeIndicator, "ImageColor3", "IndicatorHidden")

					Creator.TweenModule
						:Tween(SidebarResizeIndicator, 0.22, {
							ImageColor3 = ResizeIndicatorColor.Color,
							ImageTransparency = ResizeIndicatorColor.Transparency,
							--Size = UDim2.new(0, 4, 0, 48 * Creator.GlobalScale),
						})
						:Play()
				end
			end)

			ui.s:on(SidebarResize.InputBegan, function(Input: InputObject)
				if Creator:IsInputClick(Input) and not Creator:IsInputExist(Input) and not SidebarResizeInput then
					IsSidebarResizeHolding = true
					--Creator.CurrentInput = SidebarResizeInput
					--CurrentFingerInput = Input
					SidebarResizeInput = Creator:AddInput(Input)

					ResizeStartX = Creator.Services.UserInputService.MouseEnabled
							and Creator.Services.UserInputService:GetMouseLocation().X
						or Input.Position.X
					ResizeStartWidth = Window.SidebarWidth

					local ResizeIndicatorColor =
						Creator.ThemeModule:SetThemeTag(SidebarResizeIndicator, "ImageColor3", "Indicator")

					Creator.TweenModule
						:Tween(SidebarResizeIndicator, 0.16, {
							ImageColor3 = ResizeIndicatorColor.Color,
							ImageTransparency = ResizeIndicatorColor.Transparency,
							Size = UDim2.new(0, 4, 0, 64 * Creator.GlobalScale),
						}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						:Play()

					--print("Holding")
				end
			end)

			ui.s:on(Creator.Services.UserInputService.InputEnded, function(Input: InputObject)
				if Creator:IsInputClick(Input) and Creator:CompareInputs(SidebarResizeInput, Input) then
					--[[if CurrentFingerInput ~= Input then
					return
				end]]
					if not IsSidebarResizeHolding then
						return
					end

					--print(Input.UserInputType)

					IsSidebarResizeHolding = false
					--Creator.CurrentInput = nil
					--CurrentFingerInput = nil
					SidebarResizeInput = Creator:RemoveInput(Input)

					local ResizeIndicatorColor =
						Creator.ThemeModule:SetThemeTag(SidebarResizeIndicator, "ImageColor3", "IndicatorHidden")

					if IsSidebarResizeHovering then
						ResizeIndicatorColor =
							Creator.ThemeModule:SetThemeTag(SidebarResizeIndicator, "ImageColor3", "IndicatorHover")
					end

					Creator.TweenModule
						:Tween(SidebarResizeIndicator, 0.22, {
							ImageColor3 = ResizeIndicatorColor.Color,
							ImageTransparency = ResizeIndicatorColor.Transparency,
							Size = UDim2.new(0, 4, 0, 56 * Creator.GlobalScale),
						}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						:Play()

					--print("Released")
				end
			end)

			ui.s:on(Creator.Services.UserInputService.InputChanged, function(Input: InputObject)
				if Creator:IsInputMove(Input) and Creator:CompareInputs(SidebarResizeInput, Input) then
					if not IsSidebarResizeHolding then
						return
					end

					local CurrentX = Creator.Services.UserInputService.MouseEnabled
							and Creator.Services.UserInputService:GetMouseLocation().X
						or Input.Position.X

					local NewWidth = math.clamp(
						math.round(ResizeStartWidth + (CurrentX - ResizeStartX) / Creator.UIScale),
						Tokens.Chrome.MinSidebar,
						Tokens.Chrome.MaxSidebar
					)

					if NewWidth == Window.SidebarWidth then
						return
					end

					expandedWidth = NewWidth
					navigation()
				end
			end)
		end
	end

	-- * window resize
	do
		local IsResizeHandleHolding = false
		local IsResizeHandleHovering = false
		local ResizeCursorStart
		local ResizeSizeStart
		--local ResizePositionStart

		local WindowResizeInput
		ui.s:on(Creator.Services.UserInputService.WindowFocusReleased, function()
			if WindowResizeInput then
				IsResizeHandleHolding = false
				WindowResizeInput = Creator:RemoveInput(WindowResizeInput)
			end
		end)

		local LastCursorX = 0
		local LastTime = os.clock()
		local Velocity = 0

		ui.s:on(BottomFrame.Resize.MouseEnter, function()
			IsResizeHandleHovering = true

			if not IsResizeHandleHolding then
				local ResizeIndicatorColor =
					Creator.ThemeModule:SetThemeTag(BottomFrame.Resize.Indicator, "ImageColor3", "IndicatorHold")

				Creator.TweenModule
					:Tween(BottomFrame.Resize.Indicator, 0.13, {
						ImageColor3 = ResizeIndicatorColor.Color,
						ImageTransparency = ResizeIndicatorColor.Transparency,
					})
					:Play()
			end
		end)

		ui.s:on(BottomFrame.Resize.InputEnded, function(Input: InputObject)
			if not Creator:IsInputMove(Input) then
				return
			end

			IsResizeHandleHovering = false

			if not IsResizeHandleHolding then
				local ResizeIndicatorColor =
					Creator.ThemeModule:SetThemeTag(BottomFrame.Resize.Indicator, "ImageColor3", "Indicator")

				Creator.TweenModule
					:Tween(BottomFrame.Resize.Indicator, 0.22, {
						ImageColor3 = ResizeIndicatorColor.Color,
						ImageTransparency = ResizeIndicatorColor.Transparency,
					})
					:Play()
			end
		end)

		--
		ui.s:on(BottomFrame.Resize.InputBegan, function(Input: InputObject)
			if Creator:IsInputClick(Input) and not Creator:IsInputExist(Input) and not WindowResizeInput then
				--WindowDragWrapper:Disable()

				IsResizeHandleHolding = true
				WindowResizeInput = Creator:AddInput(Input)

				ResizeCursorStart = Creator:GetCursor(Input)
				ResizeSizeStart = Window.Size
				--ResizePositionStart = WindowHolder.Position

				LastCursorX = Creator:GetCursor(Input).X
				LastTime = os.clock()
				Velocity = 0
			end
		end)

		ui.s:on(Creator.Services.UserInputService.InputEnded, function(Input: InputObject)
			if Creator:IsInputClick(Input) and Creator:CompareInputs(WindowResizeInput, Input) then
				if not IsResizeHandleHolding then
					return
				end

				--WindowDragWrapper:Enable()

				IsResizeHandleHolding = false
				WindowResizeInput = Creator:RemoveInput(Input)

				local ResizeIndicatorColor =
					Creator.ThemeModule:SetThemeTag(BottomFrame.Resize.Indicator, "ImageColor3", "Indicator")

				if IsResizeHandleHovering then
					ResizeIndicatorColor =
						Creator.ThemeModule:SetThemeTag(BottomFrame.Resize.Indicator, "ImageColor3", "IndicatorHold")
				end

				Creator.TweenModule
					:Tween(BottomFrame.Resize.Indicator, 0.22, {
						ImageColor3 = ResizeIndicatorColor.Color,
						ImageTransparency = ResizeIndicatorColor.Transparency,
					}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					:Play()
			end
		end)

		ui.s:on(Creator.Services.UserInputService.InputChanged, function(Input: InputObject)
			if Creator:IsInputMove(Input) and Creator:CompareInputs(WindowResizeInput, Input) then
				if not WindowResizeInput then
					return
				end
				--[[if IsWindowDragHolding then
					return
				end]]

				local NewSizeX, NewSizeY =
					math.clamp(
						math.round(
							ResizeSizeStart.X + (Creator:GetCursor(Input).X - ResizeCursorStart.X) / Creator.UIScale
						),
						Window.MinSize.X,
						Window.MaxSize.X
					),
					math.clamp(
						math.round(
							ResizeSizeStart.Y + (Creator:GetCursor(Input).Y - ResizeCursorStart.Y) / Creator.UIScale
						),
						Window.MinSize.Y,
						Window.MaxSize.Y
					)

				local fitted = fit(Vector2.new(NewSizeX, NewSizeY))
				NewSizeX, NewSizeY = fitted.X, fitted.Y
				local CursorX = Creator:GetCursor(Input).X
				local Now = os.clock()
				local Dt = math.max(Now - LastTime, 1 / 240)

				local InstantVelocity = math.abs(CursorX - LastCursorX) / Dt

				Velocity = Velocity + (InstantVelocity - Velocity) * 0.35

				LastCursorX = CursorX
				LastTime = Now

				local Alpha = math.clamp(Velocity / 2000, 0, 1)
				local TweenTime = (0.3 - (0.3 - 0.05) * Alpha)

				ResizeTweenTime = TweenTime

				--WindowHolder.Position = ResizePositionStart
				--	+ UDim2.fromOffset((NewSizeX - ResizeSizeStart.X) / 2, (NewSizeY - ResizeSizeStart.Y) / 2)

				Creator.TweenModule
					:Tween(
						WindowFrame,
						TweenTime,
						{ Size = UDim2.fromOffset(NewSizeX, NewSizeY) },
						Enum.EasingStyle.Quint,
						Enum.EasingDirection.Out
					)
					:Play()

				--WindowFrame.Size = UDim2.fromOffset(NewSizeX, NewSizeY)

				Window.Size = Vector2.new(NewSizeX, NewSizeY)
				requested = Window.Size
				Window.Maximized = false
				navigation()
			end
		end)
	end

	-- The native title and page are revealed independently of the existing Island.
	local intro = ui:make("CanvasGroup", WindowHolder, "Launch", UDim2.fromScale(1, 1), nil, "Base", Window.Radius)
	intro.Visible = false
	intro.ZIndex = 90
	intro.Active = false
	local mark = ui:icon(intro, Window.Icon or "lucide:wind", 28, UDim2.new(0.5, -14, 0.5, -35), "Accent")
	local wordmark =
		ui:text(intro, Window.Title, UDim2.new(1, -32, 0, 30), UDim2.new(0, 16, 0.5, 2), "Heading", "Ink", true)
	local first = Properties.Intro ~= false
	-- Keep the visual center fixed without changing drag or resize coordinates.
	local function zoom(value)
		local shift = Window.Size * ((1 - value) / 2)
		local nextOffset = Vector2.new(math.round(shift.X), math.round(shift.Y))
		local delta = nextOffset - zoomOffset
		WindowHolder.Position += UDim2.fromOffset(delta.X, delta.Y)
		zoomOffset = nextOffset
		scale.Scale = value
		chrome:light((1 - value) * 10)
	end
	local function reveal(to, duration)
		ui:spring("visibility", WindowCanvasGroupHolder.GroupTransparency, to, function(alpha)
			WindowCanvasGroupHolder.GroupTransparency = math.clamp(alpha, 0, 1)
		end, duration)
	end
	function Window:SkipIntro()
		if not self.Opened then
			return
		end
		for _, key in ipairs({ "zoom", "visibility", "sidebar", "launch" }) do
			Motion.cancel(ui.s, key)
		end
		ui.s:clear("transition")
		intro.Visible = false
		WindowCanvasGroupHolder.GroupTransparency = 0
		zoom(1)
		tabs.GroupTransparency = 0
		WindowContentHolder.Parent = WindowStaticHolder
		IsOpening = false
	end
	function Window:ReplayIntro()
		first = true
		self:Open()
	end
	function Window:Open()
		if self.Destroyed then
			return
		end
		if self.ShowingSomething then
			return
		end

		self.Opened = true
		IsOpening = true
		WindowHolder.Visible = true

		--WindowActivity:Hide()

		if first and not ui:reduced() then
			wordmark.Text = self.Title
			intro.GroupTransparency = 0
			intro.Visible = true
			mark.Position = UDim2.new(0.5, -14, 0.5, -29)
			Motion.cancel(ui.s, "launch")
			ui:spring(
				"launch",
				0,
				1,
				function(alpha)
					mark.Position = UDim2.new(0.5, -14, 0.5, -29 - 10 * alpha)
					intro.GroupTransparency = math.clamp((alpha - 0.25) / 0.75, 0, 1)
				end,
				"Window",
				function()
					intro.Visible = false
				end,
				0.075
			)
			WindowContentHolder.Parent = WindowCanvasGroupHolder
			zoom(0.925)
			tabs.GroupTransparency = 1
			WindowCanvasGroupHolder.GroupTransparency = 1
		end
		reveal(0, "Control")
		ui:spring("zoom", scale.Scale, 1, zoom, "Window")
		ui:spring("sidebar", tabs.GroupTransparency, 0, function(v)
			tabs.GroupTransparency = math.clamp(v, 0, 1)
		end, "Control", nil, first and 0.075 or 0)
		first = false

		Creator.TweenModule:Tween(WindowHolder.Blur.UIBlur, 0.3, { Transparency = 0 }):Play()

		local DragIndicatorColor = Creator.ThemeModule:SetThemeTag(DragIndicatorBackground, "ImageColor3", "Indicator")

		Creator.TweenModule
			:Tween(DragIndicatorBackground, 0.32, {
				ImageColor3 = DragIndicatorColor.Color,
				ImageTransparency = DragIndicatorColor.Transparency,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()
		Creator.TweenModule
			:Tween(BottomFrame.Drag.Indicator, 0.32, {
				Size = UDim2.new(0, Window.DragWidth, 0, 5),
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()

		local ResizeIndicatorColor =
			Creator.ThemeModule:SetThemeTag(BottomFrame.Resize.Indicator, "ImageColor3", "Indicator")

		Creator.TweenModule
			:Tween(BottomFrame.Resize.Indicator, 0.32, {
				ImageColor3 = ResizeIndicatorColor.Color,
				ImageTransparency = ResizeIndicatorColor.Transparency,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()

		local ShadowColor = Creator.ThemeModule:SetThemeTag(ShadowFrame.Shadow, "Color", "Shadow")
		Creator.TweenModule
			:Tween(ShadowFrame.Shadow, 0.18, { Color = ShadowColor.Color, Transparency = ShadowColor.Transparency })
			:Play()

		if ui:reduced() or Properties.Intro == false then
			self:SkipIntro()
		else
			ui.s:after("transition", 0.38, function()
				Window:SkipIntro()
			end)
		end
		return self
	end

	function Window:Close(IsDestroy)
		if self.Destroyed or (self.ShowingSomething and not IsDestroy) then
			return
		end

		self.Opened = false
		intro.Visible = false
		Motion.cancel(ui.s, "launch")
		IsOpening = false
		WindowDragWrapper:Enable()
		self.Destroyed = IsDestroy == true
		self:Dismiss(true)
		IsBottomBarOpened = false

		BottomBar.Enabled = false
		BottomBar:Hide()

		BottomFrame.Drag.Indicator.Buttons.Active = false

		BottomFrame.Drag.Hitbox.Visible = true

		--WindowActivity:Show()

		reveal(1, "Exit")
		ui:spring("zoom", scale.Scale, 0.95, zoom, "Exit")
		WindowContentHolder.Parent = WindowCanvasGroupHolder

		Creator.TweenModule:Tween(WindowHolder.Blur.UIBlur, 0.3, { Transparency = 1 }):Play()

		local DragIndicatorColor =
			Creator.ThemeModule:SetThemeTag(DragIndicatorBackground, "ImageColor3", "IndicatorHidden")

		Creator.TweenModule
			:Tween(DragIndicatorBackground, 0.37, {
				--Size = UDim2.new(0, Window.DragWidth - 32, 0, BottomFrame.Drag.Indicator.Size.Y.Offset),
				ImageColor3 = DragIndicatorColor.Color,
				ImageTransparency = DragIndicatorColor.Transparency,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()
		Creator.TweenModule
			:Tween(BottomFrame.Drag.Indicator, 0.32, {
				Size = UDim2.new(0, Window.DragWidth - 32, 0, 5),
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()

		local BottomBarColor =
			Creator.ThemeModule:SetThemeTag(DragIndicatorBackground2, "ImageColor3", "BackgroundTransparent")

		Creator.TweenModule
			:Tween(DragIndicatorBackground2, 0.13, {
				ImageColor3 = BottomBarColor.Color,
				ImageTransparency = BottomBarColor.Transparency,
			})
			:Play()

		local ResizeIndicatorColor =
			Creator.ThemeModule:SetThemeTag(BottomFrame.Resize.Indicator, "ImageColor3", "IndicatorHidden")

		Creator.TweenModule
			:Tween(BottomFrame.Resize.Indicator, 0.37, {
				ImageColor3 = ResizeIndicatorColor.Color,
				ImageTransparency = ResizeIndicatorColor.Transparency,
			}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			:Play()

		local ShadowColor = Creator.ThemeModule:SetThemeTag(ShadowFrame.Shadow, "Color", "ShadowHidden")
		Creator.TweenModule
			:Tween(ShadowFrame.Shadow, 0.18, { Color = ShadowColor.Color, Transparency = ShadowColor.Transparency })
			:Play()

		ui.s:after("transition", ui:reduced() and 0 or 0.18, function()
			if not Window.Opened then
				WindowHolder.Visible = false

				if IsDestroy then
					_WindowActivity:Hide(true)
					WindowHolder:Destroy()
				end
			end
		end)
	end

	function Window:Destroy()
		self:Close(true)
	end

	function Window:ShowSomething()
		if self.Opened then
			self.ShowingSomething = true

			DarkeningFrame.Active = true
			DarkeningFrame.Visible = true

			Creator.TweenModule
				:Tween(
					WindowCanvasGroupHolder,
					0.18,
					{ GroupTransparency = 0.75 },
					Enum.EasingStyle.Exponential,
					Enum.EasingDirection.Out
				)
				:Play()
			WindowContentHolder.Parent = WindowCanvasGroupHolder
		end
	end

	function Window:HideSomething()
		if self.Opened then
			self.ShowingSomething = false

			DarkeningFrame.Active = false

			Creator.TweenModule
				:Tween(
					WindowCanvasGroupHolder,
					0.18,
					{ GroupTransparency = 0 },
					Enum.EasingStyle.Exponential,
					Enum.EasingDirection.Out
				)
				:Play()

			task.delay(0.18, function()
				if not self.ShowingSomething then
					WindowContentHolder.Parent = WindowStaticHolder

					DarkeningFrame.Visible = false
				end
			end)
		end
	end

	local TabUIModule = TabModule:Init()
	Window.Tabs = TabUIModule.Tabs
	Window.TabGroups = {}
	local order = 0
	function Window:GroupTabs(name)
		local group = self.TabGroups[name]
		if not group then
			order += 1
			local header = ui:text(tabs.Scroll, name, UDim2.new(1, -16, 0, 26), nil, "Caption", "Muted")
			header.LayoutOrder = order * 1000
			header.Font = Enum.Font.BuilderSansMedium
			header.Visible = not self.SidebarOnlyIcon and not chrome.Short
			group = { Header = header, Count = 0 }
			self.TabGroups[name] = group
		end
		return group
	end
	function Window:Minimize()
		self:Close()
	end
	function Window:Restore()
		if self.Maximized then
			self:Maximize(false)
		end
		if not self.Opened then
			self:Open()
		end
		return self
	end
	function Window:Chatbox(options)
		return require(Modules.Chat).new(self, options or {})
	end

	--
	function Window:Tab(Properties)
		Properties.Window = self
		Properties.Library = Library
		Properties.Parent = WindowFrame.Content.Sidebar.TabsHolder.Scroll
		Properties.ContentParent = chrome.Pages

		local tab = TabUIModule:New(Properties)
		if Properties.Group then
			local group = self:GroupTabs(Properties.Group)
			group.Count += 1
			group.Last = (group.Last or 0) + 1
			tab.NavigationGroup = group
			tab.HolderFrame.LayoutOrder = group.Header.LayoutOrder + group.Last
		else
			order += 1
			tab.HolderFrame.LayoutOrder = order * 1000
		end
		if self.Query then
			self:FilterTabs(self.Query)
		end
		return tab
	end

	-- tag
	function Window:Tag(TagProperties)
		TagProperties.Parent = chrome.Tags
		TagProperties.Window = self

		return TagModule:New(TagProperties)
	end

	--
	function Window:Dialog(Properties)
		local Dialog: Types.DialogType = {
			Index = Creator:GenerateGUID(),

			Title = Properties.Title or "Dialog",
			Icon = Properties.Icon,
			Content = Properties.Content,
			Actions = Properties.Actions or {},
			ActionsDirection = Properties.ActionsDirection or "Horizontal",

			IconColor = Properties.IconColor or "StretchButtonIcon",

			Width = Properties.Width or math.round(150 * Creator.GlobalScale),
			Padding = math.round(9 * Creator.GlobalScale),

			Opened = false,

			Close = nil,
			Open = nil,
		}

		local Frame = ModalModule:New({
			Size = Vector2.new(Dialog.Width, 0),
			Parent = DarkeningFrame,
			Window = Window,
			DefaultScale = 1.28,
		})
		Frame.HolderFrame.AnchorPoint = Vector2.new(0.5, 0.5)
		Frame.HolderFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
		Frame.HolderFrame.AutomaticSize = "Y"
		Frame.ModalFrame.AutomaticSize = "Y"

		Creator:New("UIListLayout", {
			Parent = Frame.ModalFrame,
			FillDirection = "Vertical",
			Padding = UDim.new(0, -Dialog.Padding / 1.5),
		})

		local Icon = Dialog.Icon
				and Creator.IconsModule:GetImage({
					Icon = Dialog.Icon,
					IconSize = math.round(12 * Creator.GlobalScale),
					IconTheme = Dialog.IconColor,
				})
			or nil

		local Title = Creator:New("TextLabel", {
			Size = UDim2.new(1, Icon and (-math.round(12 * Creator.GlobalScale) - (Dialog.Padding / 2)) or 0, 0, 0),
			Text = Dialog.Title,
			AutomaticSize = "Y",
			TextSize = 16,
			FontFace = Creator:SetFont("SemiBold"),
			ThemeTag = {
				TextColor3 = "DialogTitle",
			},
			BackgroundTransparency = 1,
			TextXAlignment = "Left",
			Name = "Title",
			TextWrapped = true,
		})

		local Content = Dialog.Content
				and Creator:New("TextLabel", {
					Size = UDim2.new(1, 0, 0, 0),
					Text = Dialog.Content,
					AutomaticSize = "Y",
					TextSize = 14,
					FontFace = Creator:SetFont("Regular"),
					ThemeTag = {
						TextColor3 = "DialogContent",
					},
					BackgroundTransparency = 1,
					TextXAlignment = "Left",
					Name = "Content",
					TextWrapped = true,
				})
			or nil

		local _Body = Creator:New("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			AutomaticSize = "Y",
			Parent = Frame.ModalFrame,
			Name = "Body",
		}, {
			Creator:New("UIPadding", {
				PaddingTop = UDim.new(0, Dialog.Padding),
				PaddingLeft = UDim.new(0, Dialog.Padding),
				PaddingRight = UDim.new(0, Dialog.Padding),
				PaddingBottom = UDim.new(0, Dialog.Padding),
			}),
			Creator:New("UIListLayout", {
				FillDirection = "Vertical",
				Padding = UDim.new(0, 7),
			}),
			Creator:New("Frame", {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = "Y",
				BackgroundTransparency = 1,
			}, {
				Icon,
				Title,
				Creator:New("UIListLayout", {
					FillDirection = "Horizontal",
					Padding = UDim.new(0, Dialog.Padding / 2),
					VerticalAlignment = "Center",
				}),
			}),
			Content,
		})

		local ButtonsStack = Creator:New("Frame", {
			Size = UDim2.new(1, 0, 0, TopbarHeight),
			AutomaticSize = "Y",
			BackgroundTransparency = 1,
			Parent = Frame.ModalFrame,
			Name = "Buttons",
		}, {
			Creator:New("UIListLayout", {
				FillDirection = Dialog.ActionsDirection,
				HorizontalFlex = "Fill",
				Padding = UDim.new(0, Dialog.Padding / 2),
			}),
			Creator:New("UIPadding", {
				PaddingTop = UDim.new(0, math.round(6 * Creator.GlobalScale)),
				PaddingLeft = UDim.new(0, math.round(6 * Creator.GlobalScale)),
				PaddingRight = UDim.new(0, math.round(6 * Creator.GlobalScale)),
				PaddingBottom = UDim.new(0, math.round(6 * Creator.GlobalScale)),
			}),
		})

		local function UpdateButtons()
			for _, Child in next, ButtonsStack:GetChildren() do
				if not table.find({ "UIListLayout", "UIPadding" }, Child.ClassName) then
					Child:Destroy()
				end
			end

			for _, Action in next, Dialog.Actions do
				Action.Parent = ButtonsStack
				Action.Window = Window
				Action.AccentColor = Action.AccentColor or "Button"
				Action.FullWidth = true
				Action.Radius = Window.Radius - math.round(3 * Creator.GlobalScale)

				local OnClickCopy = Action.OnClick

				if OnClickCopy then
					Action.OnClick = function()
						OnClickCopy(Dialog)
					end
				end

				local ActionFrame = ButtonModule:New(Action)
				ActionFrame.ButtonFrame.Size =
					UDim2.new(1, 0, 0, TopbarHeight - (math.round(6 * Creator.GlobalScale) * 2))
				ActionFrame.HolderFrame.Size =
					UDim2.new(1, 0, 0, TopbarHeight - (math.round(6 * Creator.GlobalScale) * 2))
				ActionFrame.ButtonFrame.Highlight.TextLabel.TextSize = math.round(10 * Creator.GlobalScale)
			end
		end

		UpdateButtons()

		-- open
		function Dialog:Open()
			task.spawn(function()
				repeat
					task.wait()
				until not IsOpening or Window.Destroyed
				if Window.Destroyed or not Window.Opened then
					return
				end

				--task.wait()

				Dialog.Opened = true
				Window.ActiveDialogs[Dialog.Index] = Dialog

				Window:ShowSomething()
				Frame:Open()
			end)

			return self
		end

		function Dialog:Close()
			Dialog.Opened = false
			Window.ActiveDialogs[self.Index] = nil

			if next(Window.ActiveDialogs) == nil then
				Window:HideSomething()
			end
			Frame:Close()

			return self
		end

		return Dialog
	end

	--
	function Window:AdvancedDialog(Properties)
		Properties.Window = Window
		Properties.Config = Window.Config
		Properties.Library = Library

		return AdvancedDialogModule:New(Properties)
	end

	--
	function Window:BottomButton(Properties)
		Properties.Self = BottomBar
		return BottomBar:New(Properties)
	end

	--

	function Window:SetTitle(NewTitle: string)
		self.Title = NewTitle

		if Title then
			Title.Text = NewTitle
		end
	end

	local WindowMeta = setmetatable({}, {
		__index = function(_, Key: string)
			return Window[Key]
		end,
		__newindex = function(_, Key: string, Value: any)
			if Key == "Title" and typeof(Value) == "string" then
				Window:SetTitle(Value)
			else
				Window[Key] = Value
			end

			--print(Key, Value)

			for _, Func in next, Window.OnValueChangeFuncs or {} do
				task.spawn(function()
					local _, _ = pcall(function(...)
						return Func(Key, Value)
					end)
				end)
			end
		end,
		__iter = function()
			return next, Window
		end,
	})

	--setup

	local Settings = SettingsModule:Init({
		--Window = Window,
		--Library = Library,
	}, WindowMeta, Library)

	WindowMeta:BottomButton({
		Title = "Destroy",
		Icon = "lucide:x",
		OnClick = function()
			WindowDragWrapper:Enable()
			WindowMeta:HideSomething()
			WindowMeta:Destroy()
		end,
	})
	WindowMeta:BottomButton({
		Title = "Minimize",
		Icon = "lucide:minus",
		OnClick = function()
			WindowDragWrapper:Enable()
			WindowMeta:HideSomething()
			WindowMeta:Close()
		end,
	})
	WindowMeta:BottomButton({
		Title = "Settings",
		Icon = "lucide:cog",
		OnClick = function()
			--if not SettingsOpened then
			Settings:Open()
			--else
			--Settings:Close()
			--end

			--SettingsOpened = not SettingsOpened
		end,
	})

	WindowMeta:BottomButton({
		Title = "Sidebar",
		Icon = "lucide:panel-left",
		OnClick = function()
			Window:Collapse()
		end,
	})
	WindowMeta:BottomButton({
		Title = "Maximize",
		Icon = "lucide:maximize",
		OnClick = function()
			Window:Maximize()
		end,
	})
	function Window:OpenSettings()
		if self.Opened and not self.ShowingSomething then
			Settings:Open()
		end
	end
	Window.Modal = Window.Dialog
	return WindowMeta
end

return WindowModule
