local Creator = require(script.Parent.Parent.Parent.modules.creator)
local Types = require(script.Parent.Parent.Parent.types)

export type DropdownModuleType = {
	New: (self: DropdownModuleType, Properties: Types.DropdownComponentPropertiesType) -> Types.DropdownComponentType,
}

local DropdownModule = {}

-- Keep selection independent from the popup. There is no screen-level input
-- listener or second dialog to intercept a tap in an existing Settings panel.
function DropdownModule:New(p)
	local window = p.Window
	local menu = {
		Index = Creator:GenerateGUID(),
		Options = p.Options or {},
		Selected = p.Selected,
		Advanced = p.Advanced or false,
		IsSearchBar = p.IsSearchBar or false,
		IsMulti = p.IsMulti or false,
		AllowNone = p.AllowNone ~= false,
		Width = p.Width or 240,
		MenuColor = p.MenuColor or "Dropdown",
		IsTween = p.IsTween ~= false,
		Padding = 4,
		Radius = window.ElementRadius + 4,
	}
	local openMenu
	local selected = {}
	local options = {}
	local function sync()
		if openMenu then
			for i, row in ipairs(openMenu.Rows) do
				row.Select(options[i] ~= nil and selected[options[i].Title] == true)
			end
		end
		if p.OnChange2 then
			p.OnChange2(menu.Value)
		end
	end

	function menu:Set(value, silent)
		if self.Advanced or (not self.IsMulti and type(value) == "table") then
			return self
		end
		local nextSet = {}
		if self.IsMulti then
			local wanted = {}
			if type(value) == "string" then
				wanted[value] = true
			else
				for _, v in pairs(value or {}) do
					wanted[v] = true
				end
			end
			local values = {}
			for _, opt in ipairs(options) do
				if wanted[opt.Title] and not nextSet[opt.Title] then
					nextSet[opt.Title] = true
					table.insert(values, opt.Title)
				end
			end
			value = values
		else
			if not self.AllowNone and (value == nil or value == "") then
				value = self.Selected
			end
			value = value or ""
			nextSet[value] = true
		end
		selected = nextSet
		self.Selected = value
		self.Value = value
		sync()
		if not silent then
			if p.OnChange then
				p.OnChange(value)
			end
			if p.Config then
				p.Config:SaveChanges(p)
			end
		end
		return self
	end

	local function choose(opt)
		if not menu.Advanced then
			if menu.IsMulti then
				local values = table.clone(menu.Value)
				local index = table.find(values, opt.Title)
				if index then
					if not menu.AllowNone and #values == 1 then
						return
					end
					table.remove(values, index)
				else
					table.insert(values, opt.Title)
				end
				menu:Set(values)
			else
				menu:Set(if menu.AllowNone and menu.Selected == opt.Title then "" else opt.Title)
			end
		end
		if opt.OnClick then
			opt.OnClick(menu)
		end
	end

	function menu:Close(immediate)
		if openMenu then
			openMenu:Close(immediate)
		end
		return self
	end
	function menu:Open()
		if openMenu or p.Disabled or not p.HoldFrame.Parent or not window.Opened then
			return self
		end
		local rows = {}
		for _, opt in ipairs(options) do
			table.insert(rows, {
				Title = opt.Title,
				Icon = opt.Icon,
				Style = opt,
				Color = opt.Color,
				Content = opt.Content,
				Disabled = opt.Disabled,
				Selected = selected[opt.Title],
				KeepOpen = self.IsMulti,
				OnClick = function()
					choose(opt)
				end,
			})
		end
		if #rows == 0 then
			table.insert(rows, { Title = "No options", Disabled = true })
		end
		openMenu = window:Popover({
			Anchor = p.HoldFrame,
			Width = self.Width,
			Actions = rows,
			Dropdown = true,
			MenuColor = p.MenuColor,
			IsTween = self.IsTween,
			OnClose = function()
				openMenu = nil
				if p.OnFullClose then
					p.OnFullClose()
				end
			end,
		})
		if p.OnOpen then
			p.OnOpen()
		end
		return self
	end
	function menu:SetOptions(list)
		local reopen = openMenu ~= nil
		self:Close(true)
		self.Options = list or {}
		options = {}
		for _, raw in ipairs(self.Options) do
			local item = type(raw) == "table" and table.clone(raw) or { Title = raw }
			item.Title = tostring(item.Title or "")
			table.insert(options, item)
		end
		self:Set(self.Selected, true)
		if p.OnRefresh then
			p.OnRefresh(self.Selected)
		end
		if reopen then
			self:Open()
		end
		return self
	end
	menu.Select = menu.Set
	menu.Refresh = menu.SetOptions
	menu:SetOptions(menu.Options)
	return menu
end
return DropdownModule
