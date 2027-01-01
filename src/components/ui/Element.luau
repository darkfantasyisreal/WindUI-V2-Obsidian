local Types = require(script.Parent.Parent.Parent.types)
local Creator = require(script.Parent.Parent.Parent.modules.creator)

--[[
type ElementType = {
	Icon: string?,
	Title: string,
	Content: string?,
	Index: string,

	IconColor: string,
	IconSize: number,

	Frame: Frame,

	SetShape: (self: ElementType, Shape: string) -> ElementType,
	SetIcon: (self: ElementType, Icon: string?, IconSize: number?) -> ElementType,
}

type ElementPropertiesType = {
	Icon: string?,
	Title: string,
	Content: string?,
	Parent: Instance,

	IconColor: string?,
	IconSize: number?,
}
	]]

type ElementModuleType = {
	New: (self: ElementModuleType, Properties: Types.ElementDefaultPropertiesType) -> Types.ElementDefaultType,
	Radius: number,
	HoldingElement: { Types.ElementDefaultType },
}

local Tokens = require(script.Parent.Parent.Parent.modules.Tokens)
local ElementModule: ElementModuleType = {
	New = nil,

	Height = math.round(13 * Creator.GlobalScale) * 2,
	Radius = math.round(13 * Creator.GlobalScale), -- deprecated

	HoldingElement = nil,
}

function ElementModule:New(Properties)
	local Element: Types.ElementDefaultType = {
		Index = Creator:GenerateGUID(),
		--Icon = Properties.Icon,
		--Title = Properties.Title or "Title",
		Title = "Title",
		--Content = Properties.Content,

		--IsClick = Properties.IsClick or false,
		--IsHover = Properties.IsHover or false,
		IsClick = false,
		IsHover = false,

		--BackgroundColor = Properties.BackgroundColor or "Element",
		--HoverBackgroundColor = Properties.HoverBackgroundColor or "Element",
		BackgroundColor = "Element",
		--HoverBackgroundColor = "Element",

		--IconColor = Properties.IconColor or "SecondaryForeground",
		--IconSize = Properties.IconSize or 20,
		IconColor = "SecondaryForeground",
		IconSize = 20,

		TitleColor = "ElementTitle",
		ContentColor = "ElementContent",

		IsTextFullWidth = true,

		Radius = Properties.Window.ElementRadius,

		Destroyed = false,

		SetShape = nil,
		SetIcon = nil,
		SetTitle = nil,
		SetContent = nil,
		Destroy = nil,

		Holder = nil,
		Frame = nil,
		TitleFrame = nil,
		ContentFrame = nil,
		HighlightFrame = nil,
	}

	for Property, Value in next, Properties or {} do
		Element[Property] = Value
	end

	local ui = (Properties.ScopeUI or Properties.Window.UI):child()
	Element.UI = ui
	Properties.ScopeUI = ui
	--local IconSize = 20

	local Icon = Element.Icon
			and Creator.IconsModule:GetImage({
				Icon = Element.Icon,
				Name = Element.Icon,
				IconTheme = Element.IconColor,
				IconSize = Element.IconSize,
			})
		or nil

	if Icon then
		Icon.AnchorPoint = Vector2.new(0.5, 0.5)
		Icon.Position = UDim2.new(0.5, 0, 0.5, 0)
	end

	local Title = Creator:New("TextLabel", {
		Text = Element.Title,
		TextSize = Tokens.Type.Body,
		FontFace = Creator:SetFont("Medium"),
		ThemeTag = {
			TextColor3 = Element.TitleColor or "ElementTitle",
		},
		AutomaticSize = not Element.IsTextFullWidth and "XY" or "Y",
		TextWrapped = true,
		BackgroundTransparency = 1,
		Size = not Element.IsTextFullWidth and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0),
		TextXAlignment = "Left",
	})

	local Content = Element.Content
			and Creator:New("TextLabel", {
				Text = Element.Content,
				TextSize = Tokens.Type.Caption,
				FontFace = Creator:SetFont("Regular"),
				ThemeTag = {
					TextColor3 = Element.ContentColor or "ElementContent",
				},
				AutomaticSize = not Element.IsTextFullWidth and "XY" or "Y",
				TextWrapped = true,
				BackgroundTransparency = 1,
				Size = not Element.IsTextFullWidth and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0),
				TextXAlignment = "Left",
			})
		or nil

	local Frame, FrameWrapper = Creator:DynamicShape(Element.Radius, "Squircle", {
		Size = UDim2.new(1, 0, 0, ElementModule.Radius * 2),
		ThemeTag = {
			ImageColor3 = Element.BackgroundColor,
		},
		Name = "ElementFrame",
		--Parent = Properties.Parent,
		AutomaticSize = "Y",
	}, {
		--[[Creator:New("UIListLayout", {
			FillDirection = "Horizontal",
			Padding = UDim.new(0, 0),
			VerticalAlignment = "Center",
		}),]]
		Creator:New("UIPadding", {
			--PaddingTop = UDim.new(0, 2.5 * Creator.GlobalScale),
			PaddingLeft = UDim.new(0, 2.5 * Creator.GlobalScale),
			PaddingRight = UDim.new(0, 2.5 * Creator.GlobalScale),
			--PaddingBottom = UDim.new(0, 2.5 * Creator.GlobalScale),
		}),
		Creator:New(Properties.IsClickOnLeftFrame and "TextButton" or "Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = "Y",
			BackgroundTransparency = 1,
			Text = Properties.IsClickOnLeftFrame and "" or nil,
			Name = "Left",
			Visible = not Properties.FullWidth,
		}, {
			Creator:New("UIListLayout", {
				FillDirection = "Vertical",
				Padding = UDim.new(0, 3),
				VerticalAlignment = "Center",
			}),
			Creator:New("UIPadding", {
				PaddingTop = UDim.new(0, Properties.RowInset or (Properties.Window.Compact and Tokens.Space.sm or Tokens.Space.md)),
				PaddingLeft = UDim.new(0, math.round(6 * Creator.GlobalScale)),
				PaddingRight = UDim.new(0, math.round(6 * Creator.GlobalScale)),
				PaddingBottom = UDim.new(0, Properties.RowInset or (Properties.Window.Compact and Tokens.Space.sm or Tokens.Space.md)),
			}),

			Creator:New("Frame", {
				Name = "HStack",
				BackgroundTransparency = 1,
				AutomaticSize = not Element.IsTextFullWidth and "XY" or "Y",
				Size = not Element.IsTextFullWidth and UDim2.new(0, 0, 0, 0) or UDim2.new(1, 0, 0, 0),
			}, {
				Creator:New("Frame", {
					Size = UDim2.new(0, math.round(11 * Creator.GlobalScale), 0, 0),
					BackgroundTransparency = 1,
					Name = "Icon",
					Visible = Icon and true or false,
				}, {
					Icon,
				}),
				Title,
				Creator:New("UIListLayout", {
					FillDirection = "Horizontal",
					Padding = UDim.new(0, math.round(5 * Creator.GlobalScale)),
					VerticalAlignment = "Center",
				}),
			}),
			Content,
		}),
		Creator:New("Frame", {
			Size = UDim2.new((Properties.FullWidth and 1 or 0), 0, 0, math.round(17 * Creator.GlobalScale)),
			AutomaticSize = "X",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, 0, 0.5, 0),
			Name = "Right",
			Visible = false,
		}, {
			Creator:New("UIListLayout", {
				FillDirection = "Horizontal",
				Padding = UDim.new(0, 4 * Creator.GlobalScale),
				VerticalAlignment = "Center",
				HorizontalAlignment = "Right",
			}),
			Creator:New("UIPadding", {
				PaddingTop = UDim.new(0, 3 * Creator.GlobalScale),
				PaddingLeft = UDim.new(0, 3 * Creator.GlobalScale),
				PaddingRight = UDim.new(0, 3 * Creator.GlobalScale),
				PaddingBottom = UDim.new(0, 3 * Creator.GlobalScale),
			}),
		}),
	}, Element.IsClick)

	local Highlight, HighlightWrapper = Creator:DynamicShape(Element.Radius, "Squircle", {
		Size = UDim2.new(1, 0, 1, 0),
		Name = "Highlight",
		ImageTransparency = 1,
		ZIndex = 5,
	})

	local Holder = Creator:New("Frame", {
		Size = UDim2.new(1, 0, 0, Element.Radius * 2),
		Name = "Element",
		Parent = Properties.Parent,
		AutomaticSize = "Y",
		BackgroundTransparency = 1,
	}, {
		Creator:New("CanvasGroup", {
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			AutomaticSize = "Y",
			Name = "Transparency",
		}, {}),
		Creator:New("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			BackgroundTransparency = 1,
			AutomaticSize = "Y",
			Name = "Static",
		}, {
			Frame,
			Highlight,
		}),
	})

	local Allowed = false

	if Element.IsHover then
		local function SetHover()
			--[[local ElementHoverBackgroundColor =
					Creator.ThemeModule:SetThemeTag(Frame, "ImageColor3", Element.HoverBackgroundColor)

				Creator.TweenModule
					:Tween(Frame, 0.08, {
						ImageColor3 = ElementHoverBackgroundColor.Color,
						ImageTransparency = ElementHoverBackgroundColor.Transparency,
					})
					:Play()]]

			Highlight.ImageColor3 = Creator.ThemeModule:GetProperty(Element.BackgroundColor).Transparency < 0.5
					and (Creator.ColorModule:GetPerceivedBrightness(
						Creator.ThemeModule:GetProperty(Element.BackgroundColor).Color
					) > 0.45 and Color3.fromHex("#000000") or Color3.fromHex("#ffffff"))
				or Creator.ThemeModule:GetProperty("Hover").Color

			Creator.TweenModule:Tween(Highlight, 0.09, { ImageTransparency = 0.94 }):Play()
		end

		local function ClearHover()
			--[[local ElementBackgroundColor =
				Creator.ThemeModule:SetThemeTag(Frame, "ImageColor3", Element.BackgroundColor)
				
				Creator.TweenModule
				:Tween(Frame, 0.08, {
					ImageColor3 = ElementBackgroundColor.Color,
					ImageTransparency = ElementBackgroundColor.Transparency,
					})
					:Play()]]

			Creator.TweenModule:Tween(Highlight, 0.09, { ImageTransparency = 1 }):Play()
		end

		--ui.s:on(Frame.MouseEnter, SetHover)
		--ui.s:on(Frame.MouseLeave, ClearHover)

		local HoldInput
		ui.s:on(Frame.InputBegan, function(Input: InputObject)
			if Creator:IsInputClick(Input) and not Creator:IsInputExist(Input) and not HoldInput then
				Allowed = true

				HoldInput = Creator:AddInput(Input)
				--SetHover()
			end
			if Creator:IsInputMove(Input) and not Creator:IsInputExist(Input) then
				SetHover()
			end
		end)

		ui.s:on(Frame.InputEnded, function(Input: InputObject)
			if
				Creator:IsInputClick(Input)
				and Creator:IsInputExist(Input)
				and Creator:CompareInputs(HoldInput, Input)
			then
				--Allowed = false
				HoldInput = Creator:RemoveInput(Input)
				--ClearHover()
			end
			if Creator:IsInputMove(Input) then
				ClearHover()
			end
		end)
	end
	if Element.IsClick and Properties.OnClick then
		ui.s:on(Frame.Activated, function(input)
			if input and input.KeyCode == Enum.KeyCode.ButtonA then
				Allowed = true
			end
			if Allowed and not Element.Disabled then
				Properties.OnClick(Element)
				Allowed = false
			end
		end)
	end

	--

	--local IsElementHolding = false
	local ElementHoldInput

	ui.s:on(Frame.InputBegan, function(Input)
		if Creator:IsInputClick(Input) and not ElementHoldInput then
			if not self.HoldingElement then
				ElementHoldInput = Input

				self.HoldingElement = Element
				Holder.ZIndex = 9999999
			else
				Holder.ZIndex = 0
			end
		end
	end)

	ui.s:on(Creator.Services.UserInputService.InputEnded, function(Input)
		if Creator:IsInputClick(Input) and ElementHoldInput == Input then
			if self.HoldingElement == Element then
				ElementHoldInput = nil

				self.HoldingElement = nil
				Holder.ZIndex = 0
			end
		end
	end)

	if not Properties.FullWidth then
		local RightWidthBeforeUpdate = Frame.Right.UIListLayout.AbsoluteContentSize.X / Creator.UIScale

		local function GetIsWrap()
			local RightWidth = RightWidthBeforeUpdate
			local ElementWidth = (Frame.AbsoluteSize.X / Creator.UIScale)

			if (Frame.Right.UIListLayout.AbsoluteContentSize.X / Creator.UIScale) < RightWidth then
				RightWidth = Frame.Right.UIListLayout.AbsoluteContentSize.X / Creator.UIScale
			end

			local LeftSize = Title.TextBounds.X / Creator.UIScale

			if Icon then
				LeftSize += Element.IconSize + math.round(5 * Creator.GlobalScale)
			end

			if Frame.Right.Visible and RightWidth > (math.max(ElementWidth - (LeftSize + 42), ElementWidth / 2)) then
				return true
			else
				RightWidthBeforeUpdate = Frame.Right.UIListLayout.AbsoluteContentSize.X / Creator.UIScale
				return false
			end
		end

		local function ResetSize()
			if Element.Slot then return end
			local IsWrap = GetIsWrap()

			if not IsWrap then
				Frame.Left.Size = UDim2.new(1, -(Frame.Right.AbsoluteSize.X / Creator.UIScale), 0, 0)
				Frame.Right.Size = UDim2.new(0, 0, 0, Frame.Right.Size.Y.Offset)
				Frame.Right.AnchorPoint = Vector2.new(1, 0.5)
				Frame.Right.Position = UDim2.new(1, 0, 0.5, 0)
				Frame.Right.AutomaticSize = "X"

				Title.Size =
					UDim2.new(1, -(Element.Icon and Element.IconSize + math.round(5 * Creator.GlobalScale) or 0), 0, 0)
			else
				Frame.Left.Size = UDim2.new(1, 0, 0, 0)
				Frame.Right.Size = UDim2.new(1, 0, 0, Frame.Right.Size.Y.Offset)
				Frame.Right.AnchorPoint = Vector2.new(1, 0)
				Frame.Right.Position = UDim2.new(1, 0, 0, Frame.Left.AbsoluteSize.Y / Creator.UIScale)
				Frame.Right.AutomaticSize = "None"
			end
		end

		ui.s:on(Frame.Right.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"), ResetSize)
		ui.s:on(Frame:GetPropertyChangedSignal("AbsoluteSize"), ResetSize)
		if Frame.Left.HStack.Icon then
			ui.s:on(Frame.Left.HStack.Icon:GetPropertyChangedSignal("AbsoluteSize"), ResetSize)
		end
	end

	if Element.BackgroundColor == "Element" then ui:finish(Frame._Instance, Element.Radius, "Field") end
	Element.Holder = Holder
	Element.Frame = Frame
	Element.TitleFrame = Title
	Element.ContentFrame = Content
	Element.HighlightFrame = Highlight

	ui.s:on(Holder.Destroying, function()
		ui.s:destroy()
	end)
	ui.s:own(function()
		if self.HoldingElement == Element then
			self.HoldingElement = nil
		end
		local win = Properties.Window
		if Properties.Flag and win.AllElementsWithFlag[Properties.Flag] == Element then
			win.AllElementsWithFlag[Properties.Flag] = nil
		end
		local index = table.find(win.AllElements, Element)
		if index then
			table.remove(win.AllElements, index)
		end
	end)
	function Element:SetDisabled(value)
		self.Disabled = value == true
		Properties.Disabled = self.Disabled
		Frame.Interactable = not self.Disabled
		Title.TextTransparency = self.Disabled and 0.5 or 0
		return self
	end
	if Properties.Disabled then
		Element:SetDisabled(true)
	end
	-- Keep flags and callbacks synchronous. Persist only after editing pauses.
	local pending=false
	local function flush()
		if pending then
			pending=false
			ui.s:clear("save")
			Properties.Config:SaveChanges(Properties)
		end
	end
	ui.s:own(flush)
	Element.flush = flush
	function Element:commit(value, silent, label, editing)
		local changed = self.Value ~= value
		self.Value = value
		if changed and not silent then
			if Properties.OnChange then
				Properties.OnChange(value, label)
			end
			if Properties.Config then
				pending=true
				if editing then
					ui.s:after("save",0.26,flush)
				else
					flush()
				end
			end
		end
	end
	function Element:height(h)
		self.Slot.Size = UDim2.new(1, -16, 0, h)
		Frame.Size = UDim2.new(1, 0, 0, h + 42)
	end
	function Element:wide(height)
		Frame.Left.Visible = false
		Frame.Right.Visible = false
		Frame.AutomaticSize = Enum.AutomaticSize.None
		Title.Parent = Frame
		Title.AutomaticSize = Enum.AutomaticSize.None
		Title.TextWrapped = false
		Title.TextTruncate = Enum.TextTruncate.AtEnd
		Title.Size = UDim2.new(1, -112, 0, 24)
		Title.Position = UDim2.fromOffset(8, 6)
		self.Slot = ui:frame(Frame, "Control", nil, UDim2.fromOffset(8, 34))
		self:height(height)
		return self.Slot
	end
	function Element:responsive(fn)
		local function update()
			fn(self.Slot.AbsoluteSize.X < 320)
		end
		ui.s:on(self.Slot:GetPropertyChangedSignal("AbsoluteSize"), update)
		update()
	end

	function Element:SetShape(Shape)
		FrameWrapper:SetType(Shape)
		HighlightWrapper:SetType(Shape)

		return Element
	end

	function Element:SetIcon(NewIcon, NewIconSize)
		task.spawn(function()
			self.Icon = NewIcon
			self.IconSize = NewIconSize or self.IconSize

			local LastIcon = Icon

			if not NewIcon then
				task.spawn(function()
					--task.wait(0.07)
					Creator.TweenModule
						:Tween(Frame.Left.HStack.Icon, 0.35, {
							Size = UDim2.new(0, -math.round(5 * Creator.GlobalScale), 0, 0),
						}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						:Play()
				end)

				task.spawn(function()
					task.wait(0.3)

					if not self.Icon then
						Frame.Left.HStack.Icon.Visible = false
					end
				end)
			else
				Frame.Left.HStack.Icon.Visible = true

				Creator.TweenModule
					:Tween(Frame.Left.HStack.Icon, 0.35, {
						Size = UDim2.new(0, math.round(11 * Creator.GlobalScale), 0, 0),
					}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
					:Play()
			end

			if LastIcon then
				Creator.TweenModule
					:Tween(
						LastIcon,
						0.3,
						{ Size = UDim2.new(0, 0, 0, 0) },
						Enum.EasingStyle.Quint,
						Enum.EasingDirection.Out
					)
					:Play()

				task.spawn(function()
					task.wait(0.3)

					LastIcon:Destroy()
				end)
			end

			if NewIcon then
				task.spawn(function()
					Icon = Creator.IconsModule:GetImage({
						Icon = NewIcon,
						IconSize = 0,
						IconTheme = Element.IconColor,
					}) :: ImageLabel

					Icon.AnchorPoint = Vector2.new(0.5, 0.5)
					Icon.Position = UDim2.fromScale(0.5, 0.5)
					Icon.Parent = Frame.Left.HStack.Icon
					Icon.Name = "Icon"

					task.wait(0.08)

					Creator.TweenModule
						:Tween(Icon, 0.2, {
							Size = UDim2.new(0, self.IconSize, 0, self.IconSize),
						}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
						:Play()
				end)
			end
		end)

		return self
	end

	function Element:SetTitle(NewTitle)
		self.Title = NewTitle
		if Title then
			Title.Text = NewTitle
		end

		return self
	end

	function Element:SetContent(NewContent)
		self.Content = NewContent
		if Content then
			Content.Text = NewContent
		end

		return self
	end

	function Element:Destroy(IsForce)
		self.Destroyed = true

		if IsForce then
			Holder:Destroy()
		else
			for _, Child in next, Holder:FindFirstChild("Static"):GetChildren() do
				Child.Parent = Holder:FindFirstChild("Transparency")
			end

			Creator.TweenModule
				:Tween(Holder:FindFirstChild("Transparency"), 0.3, {
					GroupTransparency = 1,
				}, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
				:Play()

			task.spawn(function()
				task.wait(0.05)

				local Height = Holder.AbsoluteSize.Y / Creator.UIScale
				Frame.Size = UDim2.new(Frame.Size.X.Scale, Frame.Size.X.Offset, 1, 0)
				Frame.AutomaticSize = "None"
				Holder.Size = UDim2.new(Holder.Size.X.Scale, Holder.Size.X.Offset, 0, Height)
				--Holder.Size = UDim2.new(1, 0, 0, Height)
				Holder.AutomaticSize = "None"

				Creator.TweenModule
					:Tween(Holder, 0.35, {
						Size = UDim2.new(Holder.Size.X.Scale, Holder.Size.X.Offset, 0, -(Properties.ListPadding or 0)),
					}, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out)
					:Play()

				task.wait(0.35)

				Holder:Destroy()
			end)
		end

		return self
	end

	return Element
end

return ElementModule
