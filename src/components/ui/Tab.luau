local Creator = require(script.Parent.Parent.Parent.modules.creator)
local Types = require(script.Parent.Parent.Parent.types)
local Motion = require(script.Parent.Parent.Parent.modules.Motion)

type TabModuleInitType = {
	SelectTab: (self: TabModuleInitType, Index: string) -> TabModuleInitType,
	New: (self: TabModuleInitType, Properties: Types.TabPropertiesType) -> Types.TabType,

	Tabs: { [string]: Types.TabType },
	CurrentTab: string,
	OnSelectFuncs: {},
}

type TabModuleType = {
	Init: (self: TabModuleType) -> TabModuleInitType,
}

--[[
type TabProps = {
	Title: string,
	Icon: string,
	IconSize: number?,
	Selected: boolean?,

	Window: Types.WindowType,

	Parent: Instance,
	ContentParent: Instance, -- parent for right contetn panel
}
]]

--

local TabModule: TabModuleType = {
	--Tabs = {},
	--CurrentTab = nil,

	--SelectTab = nil,
	--New = nil,
	Init = nil,

	--OnSelectFuncs = {},
}

local TagModule = require(script.Parent.Tag)

--

function TabModule:Init()
	local Self: TabModuleInitType = {
		Tabs = {},
		CurrentTab = nil,

		SelectTab = nil,
		New = nil,

		OnSelectFuncs = {},
	}

	function Self:SelectTab(NewIndex)
		local previous = self.Tabs[self.CurrentTab]
		self.CurrentTab = NewIndex

		for CustomIndex, Func in next, self.OnSelectFuncs do
			Func(NewIndex == CustomIndex)
		end

		for Index, Tab in next, self.Tabs do
			if Index ~= NewIndex then
				if not Tab.Selected then
					continue
				end
				Motion.cancel(Tab.UI.s, "page")
				Tab.Selected = false
				Tab.Indicator.Visible = false

				Tab.ContentFrame.Visible = false

				local TabFrameColor = Creator.ThemeModule:SetThemeTag(Tab.TabFrame, "ImageColor3", Tab.AccentColor)
				local TitleFrameColor = Creator.ThemeModule:SetThemeTag(Tab.TitleFrame, "TextColor3", Tab.TitleColor)

				Creator.TweenModule
					:Tween(
						Tab.TabFrame,
						0.11,
						{ ImageColor3 = TabFrameColor.Color, ImageTransparency = TabFrameColor.Transparency }
					)
					:Play()

				Creator.TweenModule
					:Tween(
						Tab.TitleFrame,
						0.11,
						{ TextColor3 = TitleFrameColor.Color, TextTransparency = TitleFrameColor.Transparency }
					)
					:Play()

				if Tab.IconFrame then
					local IconFrameColor = Creator.ThemeModule:SetThemeTag(Tab.IconFrame, "ImageColor3", Tab.IconColor)

					Creator.TweenModule
						:Tween(
							Tab.IconFrame,
							0.11,
							{ ImageColor3 = IconFrameColor.Color, ImageTransparency = IconFrameColor.Transparency }
						)
						:Play()
				end
			else
				Tab.Selected = true
				Tab.Window.Selected = Tab
				Tab.Window.Chrome:select(Tab)
				Tab.Window:Dismiss()
				if previous ~= Tab then
					local heading = Tab.Window.Chrome.Heading
					local travel = previous and (previous.HolderFrame.AbsolutePosition.Y - Tab.HolderFrame.AbsolutePosition.Y)
						/ Creator.UIScale or 0
					local direction = previous and previous.HolderFrame.LayoutOrder > Tab.HolderFrame.LayoutOrder and -1 or 1
					local function enter(v)
						local fade = math.clamp(v, 0, 1)
						Tab.ContentFrame.Position = UDim2.fromOffset(0, math.round(direction * 14 * v))
						heading.TextTransparency = fade * 0.48
						Tab.Indicator.Position = UDim2.new(0, 0, 0.5, math.round(travel * v))
						Tab.Indicator.Size = UDim2.fromOffset(3, math.round(18 + 36 * fade * (1 - fade)))
					end
					if not Tab.UI:reduced() then
						enter(1)
					end
					Tab.UI:spring("page", 1, 0, enter, "Page")
				end

				Tab.ContentFrame.Visible = true
				Tab.Indicator.Visible = true

				local TabFrameColor =
					Creator.ThemeModule:SetThemeTag(Tab.TabFrame, "ImageColor3", Tab.SelectedAccentColor)
				local TitleFrameColor =
					Creator.ThemeModule:SetThemeTag(Tab.TitleFrame, "TextColor3", Tab.SelectedTitleColor)

				Creator.TweenModule
					:Tween(
						Tab.TabFrame,
						0.07,
						{ ImageColor3 = TabFrameColor.Color, ImageTransparency = TabFrameColor.Transparency }
					)
					:Play()

				Creator.TweenModule
					:Tween(
						Tab.TitleFrame,
						0.07,
						{ TextColor3 = TitleFrameColor.Color, TextTransparency = TitleFrameColor.Transparency }
					)
					:Play()

				if Tab.IconFrame then
					local IconFrameColor =
						Creator.ThemeModule:SetThemeTag(Tab.IconFrame, "ImageColor3", Tab.SelectedIconColor)

					Creator.TweenModule
						:Tween(
							Tab.IconFrame,
							0.07,
							{ ImageColor3 = IconFrameColor.Color, ImageTransparency = IconFrameColor.Transparency }
						)
						:Play()
				end
			end
		end
	end

	function Self:New(Properties)
		local Tab: Types.TabType = {
			Index = Creator:GenerateGUID(),
			Title = Properties.Title or "Tab",
			Icon = Properties.Icon,
			IconSize = Properties.IconSize or 12 * Creator.GlobalScale,
			Selected = Properties.Selected or false,

			IsTopbar = Properties.IsTopbar ~= false,

			SelectedAccentColor = Properties.SelectedAccentColor or "Tab",
			SelectedTitleColor = Properties.SelectedTitleColor or "TabTitle",
			SelectedIconColor = Properties.SelectedIconColor or "TabIcon",
			AccentColor = Properties.AccentColor or "TabHidden",
			TitleColor = Properties.TitleColor or "TabHiddenTitle",
			IconColor = Properties.IconColor or "TabHiddenIcon",

			OnSelect = nil,

			HolderFrame = nil,
			IconFrame = nil,
			TitleFrame = nil,
			TabFrame = nil,
			ContentFrame = nil,

			SetIcon = nil,
			SetTitle = nil,

			TopbarHeight = Properties.Library.Tokens.Size.Header,
			Radius = Properties.Window.UI.hit / 2,

			-- #ELEMENT#1#TAB
			Paragraph = nil,
			Switch = nil,
			Checkbox = nil,
			ButtonGroup = nil,
			Button = nil,
			Slider = nil,
			Input = nil,
			Colorpicker = nil,
			Tag = nil,
			Group = nil,
			Progress = nil,
			Code = nil,
			Dropdown = nil,
			HStack = nil,
			VStack = nil,
			Image = nil,
			Accordion = nil,
			Viewport = nil,
			Label = nil,
			Space = nil,
			Divider = nil,
			Keybind = nil,

			--
		}

		local Title = Creator:New("TextLabel", {
			Text = Properties.Window.SidebarOnlyIcon
					and Tab.Title:sub(1, (utf8.offset(Tab.Title, 3) or #Tab.Title + 1) - 1)
				or Tab.Title,
			ThemeTag = {
				TextColor3 = Tab.TitleColor,
			},
			TextSize = Properties.Library.Tokens.Type.Body,
			FontFace = Properties.Window.SidebarOnlyIcon and Creator:SetFont("SemiBold") or Creator:SetFont("Medium"),
			Size = UDim2.new(1, 0, 1, 0),
			TextXAlignment = Properties.Window.SidebarOnlyIcon and "Center" or "Left",
			TextYAlignment = "Center",
			TextTruncate = not Properties.Window.SidebarOnlyIcon and "AtEnd" or nil,
			BackgroundTransparency = 1,
			Name = "Title",
		})

		local TabFrame = Creator:DynamicShape(Properties.Library.Tokens.Radius.Button, "Squircle", {
			Size = UDim2.new(1, 0, 1, 0),
			ThemeTag = {
				ImageColor3 = Tab.AccentColor,
			},
			Name = "Content",
		}, {
			Creator:New("UIListLayout", {
				FillDirection = "Horizontal",
				Padding = UDim.new(0, -math.round((8 * Creator.GlobalScale))),
				VerticalAlignment = "Center",
				HorizontalAlignment = "Center",
			}),
			Creator:New("Frame", {
				Name = "Left",
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				AutomaticSize = "X",
				Visible = false,
			}, {
				Creator:New("UIListLayout", {
					FillDirection = "Horizontal",
					Padding = UDim.new(0, 0),
					VerticalAlignment = "Center",
				}),
				Creator:New("UIPadding", {
					PaddingLeft = UDim.new(0, 6 * Creator.GlobalScale),
					PaddingRight = UDim.new(0, 6 * Creator.GlobalScale),
				}),
			}),
			Creator:New("Frame", {
				Name = "Center",
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				Visible = not Properties.Window.SidebarOnlyIcon,
				--AutomaticSize = "X",
			}, {
				Creator:New("UIListLayout", {
					FillDirection = "Horizontal",
					Padding = UDim.new(0, 0),
					VerticalAlignment = "Center",
				}),
				Creator:New("UIPadding", {
					PaddingLeft = UDim.new(0, 8 * Creator.GlobalScale),
					PaddingRight = UDim.new(0, 8 * Creator.GlobalScale),
				}),

				Title,
			}),
			Creator:New("Frame", {
				Name = "Right",
				Size = UDim2.new(0, 0, 1, 0),
				BackgroundTransparency = 1,
				AutomaticSize = "X",
				Visible = false,
			}, {
				Creator:New("UIListLayout", {
					FillDirection = "Horizontal",
					Padding = UDim.new(0, 3 * Creator.GlobalScale),
					VerticalAlignment = "Center",
				}),
				Creator:New("UIPadding", {
					PaddingLeft = UDim.new(0, 5 * Creator.GlobalScale),
					PaddingRight = UDim.new(0, 5 * Creator.GlobalScale),
				}),
			}),
		}, true)

		local Highlight = Creator:DynamicShape(Properties.Library.Tokens.Radius.Button, "Squircle", {
			Size = UDim2.new(1, 0, 1, 0),
			Name = "Highlight",
			ImageColor3 = Color3.fromHex("#f7f7ff"),
			ImageTransparency = 1, --0.95
		})

		local HolderFrame = Creator:New("Frame", {
			Size = UDim2.new(1, 0, 0, Tab.Radius * 2),
			Parent = Properties.Parent,
			Name = "Tab",
			BackgroundTransparency = 1,
		}, {
			TabFrame,
			Highlight,
		})

		local ContentContent = Creator:New("ScrollingFrame", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Name = "Content",
			ScrollingDirection = "Y",
			ScrollBarThickness = Properties.Library.Tokens.Size.Scrollbar,
			ScrollBarImageTransparency = 0.58,
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = "Y",
		}, {
			Creator:New("UIListLayout", {
				FillDirection = "Vertical",
				Padding = UDim.new(0, Properties.Window.Compact and 6 or 10),
				HorizontalAlignment = "Center",
				--HorizontalFlex = "Fill",
			}),
			Creator:New("UIPadding", {
				PaddingTop = UDim.new(0, Tab.IsTopbar and 2 or 12),
				PaddingLeft = UDim.new(0, 16),
				PaddingRight = UDim.new(0, 16),
				PaddingBottom = UDim.new(0, 16),
			}),
		})

		local ContentFrame = Creator:New("Frame", {
			Size = UDim2.new(1, 0, 1, 0),
			Parent = Properties.ContentParent,
			BackgroundTransparency = 1,
			Visible = false,
			Name = "Content",
		}, {
			ContentContent,
		})

		Tab.OnSelect = Creator.SignalModule:New(self.OnSelectFuncs, Tab.Index)

		--

		function Tab:SetIcon(NewIcon)
			self.Icon = NewIcon

			if self.Icon then
				if self.IconFrame then
					local Icon = Creator.IconsModule:GetIcon({ Icon = self.Icon })

					if Icon then
						self.IconFrame.Image = Icon
						self.IconFrame.Name = self.Icon
					end
				else
					self.IconFrame = Creator.IconsModule:GetImage({
						Icon = Tab.Icon,
						IconSize = Tab.IconSize,
						Name = self.Icon,
						IconTheme = self.Selected and self.SelectedIconColor or Tab.IconColor,
					})

					self.IconFrame.Parent = TabFrame.Left
				end

				TabFrame.Left.Visible = true
			else
				self.Icon = nil

				if self.IconFrame then
					self.IconFrame:Destroy()
					self.IconFrame = nil
				end

				TabFrame.Left.Visible = false
			end

			if self.UpdateRail then
				self:UpdateRail(self.Window.SidebarOnlyIcon)
			end

			return self
		end

		function Tab:SetTitle(NewTitle)
			self.Title = NewTitle
			if Title then
				Title.Text = NewTitle
			end
			if self.UpdateRail then
				self:UpdateRail(self.Window.SidebarOnlyIcon)
			end
			if self.Selected then
				self.Window.Chrome:select(self)
			end
			if self.Window.Query then
				self.Window:FilterTabs(self.Window.Query)
			end

			return self
		end

		Tab:SetIcon(Tab.Icon)

		local owner = self
		Tab.Window = Properties.Window
		Tab.UI = Tab.Window.UI:child()
		Tab.Page = ContentFrame._Instance
		Tab.Body = ContentContent._Instance
		Tab.Indicator =
			Tab.UI:frame(HolderFrame, "Selected", UDim2.fromOffset(3, 18), UDim2.new(0, 0, 0.5, 0), "Accent", 2)
		Tab.Indicator.AnchorPoint = Vector2.new(0, 0.5)
		Tab.Indicator.ZIndex = 4
		Tab.Indicator.Visible = false
		function Tab:UpdateRail(narrow)
			local maxHeight = Properties.Library.Tokens.Chrome.ShortRow
			local height = self.Window.Chrome.Short and math.min(self.UI.hit, maxHeight) or self.UI.hit
			HolderFrame.Size = UDim2.new(1, 0, 0, height)
			local pad = UDim.new(0, narrow and 9 or 16)
			ContentContent.UIPadding.PaddingLeft = pad
			ContentContent.UIPadding.PaddingRight = pad
			TabFrame.Center.Visible = not narrow or not self.Icon
			TabFrame.Right.Visible = not narrow and self.HasTag == true
			Title.TextXAlignment = narrow and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
			Title.Text = narrow and self.Title:sub(1, (utf8.offset(self.Title, 3) or #self.Title + 1) - 1) or self.Title
		end
		function Tab:Select()
			if owner.Tabs[self.Index] then
				owner:SelectTab(self.Index)
			end
			return self
		end
		function Tab:Destroy()
			if not owner.Tabs[self.Index] then
				return
			end
			self.UI.s:destroy()
			owner.Tabs[self.Index] = nil
			if self.NavigationGroup then
				self.NavigationGroup.Count -= 1
				if self.NavigationGroup.Count == 0 then
					self.Window.TabGroups[self.NavigationGroup.Header.Text] = nil
					self.NavigationGroup.Header:Destroy()
				end
			end
			owner.OnSelectFuncs[self.Index] = nil
			if self.Window.Query then
				self.Window:FilterTabs(self.Window.Query)
			end
			HolderFrame:Destroy()
			ContentFrame:Destroy()
			if self.Selected then
				self.Window.Selected = nil
				self.Window.Chrome:select(nil)
				owner.CurrentTab = nil
				local nextIndex
				for index, other in pairs(owner.Tabs) do
					if
						not nextIndex
						or other.HolderFrame.LayoutOrder < owner.Tabs[nextIndex].HolderFrame.LayoutOrder
					then
						nextIndex = index
					end
				end
				if nextIndex then
					owner:SelectTab(nextIndex)
				end
			end
		end
		Tab:UpdateRail(Tab.Window.SidebarOnlyIcon)

		--

		Tab.HolderFrame = HolderFrame
		Tab.TabFrame = TabFrame
		--Tab.IconFrame = TabFrame
		Tab.TitleFrame = Title
		Tab.ContentFrame = ContentFrame

		self.Tabs[Tab.Index] = Tab

		--print(Properties.Selected, self.CurrentTab, Tab.Index)
		if Tab.Selected or self.CurrentTab == nil then
			self:SelectTab(Tab.Index)
		end

		-- Activated already cancels releases outside the button and includes
		-- touch and gamepad. A separate mouse latch can swallow the next tap.
		Tab.UI.s:on(TabFrame.Activated, function()
			Tab:Select()
		end)
		local function hover(alpha)
			Tab.UI:spring("hover", Highlight.ImageTransparency, alpha, function(t)
				Highlight.ImageTransparency = math.clamp(t, 0, 1)
			end, "Quick")
		end
		Tab.UI.s:on(TabFrame.MouseEnter, function()
			hover(0.93)
		end)
		Tab.UI.s:on(TabFrame.MouseLeave, function()
			hover(1)
		end)

		local function ResetSize()
			local function GetSideWidth(Side)
				if not Side.Visible then
					return 0
				end

				-- The icon has a known size even before the first layout pass.
				local width = Side == TabFrame.Left
						and Tab.IconSize + Side.UIPadding.PaddingLeft.Offset + Side.UIPadding.PaddingRight.Offset
					or Side.AbsoluteSize.X / Creator.UIScale
				return width + TabFrame.UIListLayout.Padding.Offset
				--- math.round(4 * Creator.GlobalScale)
				--- Side.UIPadding.PaddingRight.Offset
				--+ 2 * math.round(8 * Creator.GlobalScale)
			end

			TabFrame.Center.Size = UDim2.new(1, -(GetSideWidth(TabFrame.Left) + GetSideWidth(TabFrame.Right)), 1, 0)
		end

		ResetSize()
		Tab.UI.s:on(TabFrame.Right:GetPropertyChangedSignal("Visible"), ResetSize)
		Tab.UI.s:on(TabFrame.Right:GetPropertyChangedSignal("AbsoluteSize"), ResetSize)
		Tab.UI.s:on(TabFrame.Left:GetPropertyChangedSignal("Visible"), ResetSize)
		Tab.UI.s:on(TabFrame.Left:GetPropertyChangedSignal("AbsoluteSize"), ResetSize)

		function Tab:Topbar(titles)
			assert(not self.Sections, "Tab already has a topbar")
			self.Sections = require(script.Parent.Parent.Parent.modules.Topbar).new(self, titles)
			return self.Sections
		end

		-- #ELEMENTS#0#TAB
		for _, Element in next, script.Parent.Parent.elements:GetChildren() do
			local ElementInfo = require(Element)

			Tab[Element.Name] = function(self, ElementProperties)
				ElementProperties = ElementProperties or {}
				ElementProperties.ScopeUI = Tab.UI
				local parent = self.SectionBody or ContentContent
				ElementProperties.Parent = parent
				ElementProperties.Window = Properties.Window
				ElementProperties.Config = Properties.Window.Config
				ElementProperties.Library = Properties.Library
				ElementProperties.Creator = Creator
				ElementProperties.ScrollFrame = parent
				ElementProperties.ListPadding = parent.UIListLayout.Padding.Offset

				local Element = ElementInfo:New(ElementProperties)

				if ElementProperties.Flag then
					Properties.Window.AllElementsWithFlag[ElementProperties.Flag] = Element
				end
				table.insert(Properties.Window.AllElements, Element)

				return Element
			end
		end

		-- tag
		function Tab:Tag(TagProperties)
			self.HasTag = true
			TagProperties.Parent = TabFrame.Right
			TagProperties.Window = Properties.Window

			if not Properties.Window.SidebarOnlyIcon and not TabFrame.Right.Visible then
				TabFrame.Right.Visible = true
			end

			return TagModule:New(TagProperties)
		end

		return Tab
	end

	return Self
end

return TabModule
