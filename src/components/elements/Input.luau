local InputElement = {}

function InputElement:New(Properties)
	local Input = require(script.Parent).Element:New(Properties)

	if Input and Input.Frame then
		if
			Properties.CompactInput
			or Properties.Multiline
			or Properties.AutoResize
			or Properties.Password
			or Properties.Validate
			or Properties.Clearable
			or Properties.Counter
			or Properties.MaxLength
			or Properties.LeadingIcon
			or Properties.TrailingIcon
			or Properties.OnSubmit
		then
			require(script.Parent.Parent.Parent.modules.Fields).input(Input, Properties)
			return Input
		end
		Input.Frame.Right.Visible = true

		if
			not (
				Properties.InputIcon
				or Properties.AccentColor
				or Properties.StrokeColor
				or Properties.PlaceholderColor
				or Properties.TitleColor
				or Properties.IconColor
				or Properties.IsBlur
				or Properties.FullWidth
			)
		then
			require(script.Parent.Parent.Parent.modules.Fields).inlineInput(Input, Properties)
			return Input
		end
		Properties.Parent = Input.Frame.Right
		Properties.AutoTitleSize = true
		Properties.FullWidth = true
		Properties.Radius = Properties.Window.ElementRadius - 6

		local OnChangeCopy = Properties.OnChange
		Properties.OnChange = function(...)
			Input.Value = ...

			if OnChangeCopy then
				OnChangeCopy(...)
			end
		end

		local Component = require(script.Parent.Parent.ui.Input):New(Properties)

		-- Fixed text width avoids measuring the string and relaying out the row on every keystroke.
		local field = Component.InputFrame.Highlight.TextBox
		Input.Control = field
		local function resize()
			local width = Input.Frame.AbsoluteSize.X / math.max(Properties.Creator.UIScale, 0.1)
			Component.HolderFrame.Size = UDim2.fromOffset(math.clamp(math.floor(width * 0.48), 98, 244), 32)
		end
		Input.UI.s:on(Input.Frame:GetPropertyChangedSignal("AbsoluteSize"), resize)
		resize()

		Input.AccentColor = Component.AccentColor
		Input.SecondaryColor = Component.SecondaryColor
		Input.BarColor = Component.BarColor
		Input.IsLabel = Component.IsLabel
		Input.Thickness = Component.Thickness
		Input.OnChange = Component.OnChange
		Input.Value = Component.Value

		--Input.Set = Component.Set
		--Input.SetMin = Component.SetMin
		--Input.SetMax = Component.SetMax

		function Input:Set(...)
			Component:Set(...)
			Input.Value = Component.Value

			return self
		end
	end

	return Input
end
return InputElement
