local DropdownElement = {}
local U, F = UDim2.new, UDim2.fromOffset

function DropdownElement:New(p)
	local el = require(script.Parent).Element:New(p)
	if not el or not el.Frame then
		return el
	end
	local ui = el.UI
	local menu
	el.Frame.Right.Visible = true
	local field = ui:frame(el.Frame.Right, "Value", F(120, 30), nil, "Selected", 7)
	local value = ui:text(field, "", U(1, -34, 1, 0), F(10, 0), "Label", "Ink")
	local arrow = ui:icon(field, "chevron-down", 14, U(1, -22, 0.5, -7), "Muted")
	local function fit()
		local available = el.Frame.AbsoluteSize.X / math.max(0.1, p.Creator.UIScale)
		local width =
			math.clamp(math.floor(available * 0.48), math.min(80, p.MaxButtonWidth or 180), p.MaxButtonWidth or 180)
		field.Size = F(math.min(p.ButtonWidth or width, math.max(80, available - 78)), 30)
	end
	ui.s:on(el.Frame:GetPropertyChangedSignal("AbsoluteSize"), fit)
	fit()
	-- One full-row activation, independent of automatic text measurements.
	local trigger = ui:button(el.Frame, "Dropdown", U(1, 0, 1, 0), nil, function()
		if menu and not el.Disabled then
			menu:Open()
		end
	end)
	trigger.Active = true
	trigger.ZIndex = 6
	el.Control = trigger
	local function display(v)
		el.Value = v
		el.Selected = v
		local text = type(v) == "table" and table.concat(v, ", ") or tostring(v or "")
		value.Text = p.ButtonTitle or (text ~= "" and text or "--")
	end
	local function tilt(angle)
		ui:spring("chevron", arrow.Rotation, angle, function(x)
			arrow.Rotation = x
		end, "Quick")
	end
	local callbacks = table.clone(p)
	callbacks.HoldFrame = field
	callbacks.OnChange2 = display
	callbacks.OnRefresh = display
	callbacks.OnOpen = function()
		tilt(180)
		if p.OnOpen then
			p.OnOpen()
		end
	end
	callbacks.OnFullClose = function()
		tilt(0)
		if p.OnFullClose then
			p.OnFullClose()
		end
	end
	menu = require(script.Parent.Parent.ui.Dropdown):New(callbacks)
	el.Options = menu.Options
	local disable = el.SetDisabled
	function el:SetDisabled(disabled)
		if disabled then
			menu:Close(true)
		end
		callbacks.Disabled = disabled == true
		return disable(self, disabled)
	end
	function el:Open()
		if not self.Disabled then
			menu:Open()
		end
		return self
	end
	function el:Close()
		menu:Close()
		return self
	end
	function el:Set(...)
		menu:Set(...)
		return self
	end
	function el:Refresh(options)
		menu:Refresh(options)
		self.Options = menu.Options
		return self
	end
	el.Select = el.Set
	el.SetOptions = el.Refresh
	ui.s:own(function()
		menu:Close(true)
	end)
	return el
end
return DropdownElement
