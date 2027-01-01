local Fields = require(script.Parent.Fields)
local UIS = game:GetService("UserInputService")
local U, F = UDim2.new, UDim2.fromOffset
local Chat = {}
export type Message = { Role: string, Text: string, Timestamp: string?, Avatar: string?, Name: string? }
local function markup(str)
	local s = str:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	s = s:gsub("%*%*(.-)%*%*", "<b>%1</b>"):gsub("`([^`]+)`", '<font face="Code">%1</font>')
	return s
end
local function renderBlocks(ui, holder, text)
	local first = 1
	local code = false
	repeat
		local left, right = text:find("```", first, true)
		local part = text:sub(first, left and left - 1 or -1)
		if code then
			part = part:gsub("^[%w_%-]*\n", "")
		end
		part = part:gsub("^\n", ""):gsub("\n$", "")
		if #part > 0 then
			local label =
				ui:text(holder, "", U(1, 0, 0, 0), nil, code and "Label" or "Body", code and "Accent" or "Ink")
			label.AutomaticSize = Enum.AutomaticSize.Y
			label.TextTruncate = Enum.TextTruncate.None
			label.TextWrapped = true
			label.RichText = not code
			label.Text = code and part or markup(part)
			if code then
				label.Font = Enum.Font.Code
				label.BackgroundTransparency = 0
				ui:paint(label, "BackgroundColor3", "Base")
				local pad = Instance.new("UIPadding")
				pad.PaddingTop = UDim.new(0, 8)
				pad.PaddingBottom = pad.PaddingTop
				pad.PaddingLeft = pad.PaddingTop
				pad.PaddingRight = pad.PaddingTop
				pad.Parent = label
			end
		end
		code = not code
		if right then
			first = right + 1
		end
	until not left
end
function Chat.new(win, p)
	local tab = win:Tab({
		Title = p.Title or "Chat",
		Icon = p.Icon or "message-square-text",
		Group = p.Group,
		IsTopbar = true,
		Selected = p.Selected,
	})
	local ui = tab.UI
	local s = ui.s
	local page = tab.Page
	local history = tab.Body
	local hit = ui.hit
	local limit = p.MaxLength or 4000
	local log = {}
	local rows = {}

	local batch = math.max(1, p.PageSize or 40)
	local firstIndex = 1
	local follow = true
	local pending, failed
	local files = {}
	local empty = ui:text(
		page,
		p.EmptyText or "Start a conversation",
		U(1, -32, 0, 38),
		U(0, 16, 0.36, 0),
		"Heading",
		"Muted",
		true
	)
	local more = ui:button(history, "Earlier", U(1, 0, 0, hit), nil, function()
		tab:LoadEarlier()
	end, "Field")
	more.LayoutOrder = -1
	more.Visible = false
	ui:text(more, "Load earlier messages", U(1, 0, 1, 0), nil, "Label", "Ink", true)
	local composer = ui:frame(page, "Composer", U(1, -28, 0, hit + 12), U(0, 14, 1, -12), "Base", 12)
	composer.AnchorPoint = Vector2.new(0, 1)
	local outline = ui:line(composer, "Accent", 1)
	local box = ui:text(composer, "", U(1, -hit * 2 - 36, 1, -18), F(hit + 18, 9), "Body", "Ink", false, "TextBox")
	box.MultiLine = true
	box.TextWrapped = true
	box.PlaceholderText = p.Placeholder or "Message"
	box.ClipsDescendants = true
	box.TextYAlignment = Enum.TextYAlignment.Center
	tab.Composer = box
	local plus
	plus = ui:button(composer, "Actions", F(hit, hit), U(0, 6, 1, -hit - 6), function()
		local actions = {}
		for _, action in ipairs(p.Actions or {}) do
			table.insert(actions, {
				Title = action.Title,
				Icon = action.Icon,
				OnClick = function()
					action.OnClick(tab)
				end,
			})
		end
		if #files > 0 then
			table.insert(actions, {
				Title = "Clear attachments",
				Icon = "x",
				OnClick = function()
					tab:ClearAttachments()
				end,
			})
		end
		win:Popover({ Anchor = plus, Actions = actions })
	end, nil, "plus")
	plus.Visible = p.Actions ~= nil and #p.Actions > 0
	if not plus.Visible then
		box.Position = F(12, 9)
		box.Size = U(1, -hit - 28, 1, -18)
	end
	local send = ui:button(composer, "Send", F(hit, hit), U(1, -hit - 6, 1, -hit - 6), function()
		if pending then
			tab:Stop()
		else
			tab:Send()
		end
	end, "Accent")
	local glyph = ui:icon(send, "arrow-up", 19, U(0.5, -9, 0.5, -9), "OnAccent")
	local status = ui:text(page, "", U(1, -116, 0, 24), nil, "Caption", "Muted")
	local retry = ui:button(page, "Retry", F(74, hit), nil, function()
		tab:Retry()
	end, "Field")
	ui:text(retry, "Retry", U(1, 0, 1, 0), nil, "Label", "Ink", true)
	retry.Visible = false
	local function resize()
		local h =
			math.clamp(box.TextBounds.Y + 22, hit + 12, math.max(hit + 12, math.min(144, page.AbsoluteSize.Y * 0.42)))
		local extra = retry.Visible and hit or (status.Text ~= "" and 26 or 0)
		composer.Size = U(1, -28, 0, h)
		history.Size = U(1, 0, 1, -h - extra - 20)
		status.Position = U(0, 18, 1, -h - extra - 15)
		retry.Position = U(1, -90, 1, -h - hit - 16)
	end
	function tab:SetStatus(state, text)
		status.Text = text
			or ({ Typing = "Typing…", Loading = "Loading…", Sending = "Sending…", Error = "Could not send" })[state]
			or ""
		ui:paint(status, "TextColor3", state == "Error" and "Danger" or "Muted")
		retry.Visible = state == "Error" and failed ~= nil
		resize()
	end
	function tab:Attach(attachment)
		table.insert(files, attachment)
		self:SetStatus("Attachment", table.concat(files, "  ·  "))
	end
	function tab:ClearAttachments()
		files = {}
		self:SetStatus("Ready")
	end
	s:on(page:GetPropertyChangedSignal("AbsoluteSize"), resize)
	s:on(box:GetPropertyChangedSignal("TextBounds"), resize)
	s:on(box:GetPropertyChangedSignal("Text"), function()
		local value = Fields.limit(box.Text, limit)
		if value ~= box.Text then
			box.Text = value
		end
		box.MultiLine = UIS:GetLastInputType() == Enum.UserInputType.Touch
			or UIS:IsKeyDown(Enum.KeyCode.LeftShift)
			or UIS:IsKeyDown(Enum.KeyCode.RightShift)
			or not box:IsFocused()
	end)
	local function shift()
		if box:IsFocused() then
			box.MultiLine = UIS:GetLastInputType() == Enum.UserInputType.Touch
				or UIS:IsKeyDown(Enum.KeyCode.LeftShift)
				or UIS:IsKeyDown(Enum.KeyCode.RightShift)
		end
	end
	s:on(UIS.InputBegan, shift)
	s:on(UIS.InputEnded, shift)
	s:on(box.Focused, function()
		shift()
		outline.Transparency = 0
	end)
	s:on(box.FocusLost, function(enter)
		outline.Transparency = 1
		if enter and not pending then
			tab:Send()
		end
	end)
	local function bottom()
		return math.max(0, history.AbsoluteCanvasSize.Y - history.AbsoluteSize.Y)
	end
	function tab:ScrollToEnd()
		follow = true
		history.CanvasPosition = Vector2.new(0, bottom())
	end
	s:on(history:GetPropertyChangedSignal("CanvasPosition"), function()
		follow = history.CanvasPosition.Y >= bottom() - 30
	end)
	s:on(history:GetPropertyChangedSignal("AbsoluteCanvasSize"), function()
		if follow then
			tab:ScrollToEnd()
		end
	end)
	local function build(i)
		local msg = log[i]
		local user = msg.Role == "user"
		local system = msg.Role == "system"
		local grouped = i > firstIndex and log[i - 1].Role == msg.Role and log[i - 1].Name == msg.Name
		local t = ui:child()
		local root = t:frame(history, msg.Role, U(1, 0, 0, 0))
		root.AutomaticSize = Enum.AutomaticSize.Y
		root.LayoutOrder = i
		local block = t:frame(
			root,
			"Message",
			U(user and 0.86 or 1, 0, 0, 0),
			U(user and 0.14 or 0, 0, 0, 0),
			user and "Selected" or nil,
			10
		)
		block.AutomaticSize = Enum.AutomaticSize.Y
		local header = grouped and 0 or hit
		local pad = user and 10 or 2
		if not grouped then
			if msg.Avatar then
				t:icon(block, msg.Avatar, 22, F(pad, (hit - 22) / 2))
			end
			local dx = msg.Avatar and pad + 30 or pad
			local who = msg.Name or (user and "You" or system and "System" or p.AssistantName or "Assistant")
			t:text(
				block,
				who .. (msg.Timestamp and "    " .. msg.Timestamp or ""),
				U(1, -dx - hit - 4, 0, hit),
				F(dx, 0),
				"Caption",
				system and "Muted" or "Accent"
			)
		end
		local copy = t:button(block, "Copy", F(hit, hit), U(1, -hit, 0, 0), function()
			if p.OnCopy then
				p.OnCopy(msg.Text)
			else
				local selection = t:child()
				local selected =
					selection:text(block, msg.Text, U(1, -8, 1, -4), F(4, 2), "Body", "Ink", false, "TextBox")
				selected.MultiLine = true
				selected.TextWrapped = true
				selected.TextEditable = false
				selected.ZIndex = 5
				selected.BackgroundTransparency = 0
				selection:paint(selected, "BackgroundColor3", "Field")
				selected:CaptureFocus()
				selected.CursorPosition = #msg.Text + 1
				selected.SelectionStart = 1
				selection.s:on(selected.FocusLost, function()
					selection.s:destroy()
					selected:Destroy()
				end)
			end
		end, nil, "copy")
		copy.ZIndex = 2
		local holder =
			t:frame(block, "Blocks", U(1, -pad * 2 - (grouped and hit or 0), 0, grouped and hit or 0), F(pad, header))
		holder.AutomaticSize = Enum.AutomaticSize.Y
		t:list(holder, 6)
		local inset = Instance.new("UIPadding")
		inset.PaddingBottom = UDim.new(0, 10)
		inset.Parent = holder
		local row = { root = root, ui = t }
		function row:refresh()
			if self.fragment then
				self.fragment.s:destroy()
			end
			for _, child in ipairs(holder:GetChildren()) do
				if child:IsA("GuiObject") then
					child:Destroy()
				end
			end
			self.fragment = t:child()
			renderBlocks(self.fragment, holder, msg.Text)
		end
		rows[i] = row
		row:refresh()
	end
	local function rebuild()
		for _, row in pairs(rows) do
			row.ui.s:destroy()
			row.root:Destroy()
		end
		table.clear(rows)
		for i = firstIndex, #log do
			build(i)
		end
		more.Visible = firstIndex > 1
		empty.Visible = #log == 0
	end
	function tab:LoadEarlier()
		if firstIndex <= 1 then
			return
		end
		local old = bottom()
		local y = history.CanvasPosition.Y
		follow = false
		local previous = firstIndex
		firstIndex = math.max(1, firstIndex - batch)
		if firstIndex == previous then
			return
		end
		local row = rows[previous]
		if row then
			row.ui.s:destroy()
			row.root:Destroy()
		end
		for i = firstIndex, previous do
			build(i)
		end
		more.Visible = firstIndex > 1
		s:after("anchor", 0.05, function()
			history.CanvasPosition = Vector2.new(0, y + bottom() - old)
		end)
	end
	function tab:SetHistory(data)
		s:clear("anchor")
		log = {}
		for i, msg in ipairs(data) do
			log[i] = table.clone(msg)
		end
		firstIndex = math.max(1, #log - batch + 1)
		rebuild()
		self:ScrollToEnd()
	end
	function tab:AddMessage(msg: Message)
		if s.dead then
			return
		end
		table.insert(log, table.clone(msg))
		local i = #log
		empty.Visible = false
		if i - firstIndex >= batch * 2 and follow then
			firstIndex = i - batch + 1
			rebuild()
		else
			build(i)
		end
		if follow then
			self:ScrollToEnd()
		end
		return i
	end
	function tab:Stream(i, delta)
		if s.dead then
			return
		end
		local item = assert(log[i], "Invalid message")
		item.Text ..= delta
		local row = rows[i]
		if row and not row.queued then
			row.queued = true
			row.ui.s:after("tokens", 1 / 30, function()
				row.queued = false
				row:refresh()
			end)
		end
	end
	local function transmit(req)
		pending = req
		failed = nil
		tab:SetStatus("Sending")
		glyph.Image = ui.asset("square")
		local function done(err)
			if s.dead or pending ~= req then
				return
			end
			pending = nil
			glyph.Image = ui.asset("arrow-up")
			failed = err and req or nil
			tab:SetStatus(err and "Error" or "Ready", err and tostring(err) or "")
		end
		if p.OnSend then
			local ok, err = pcall(p.OnSend, req.text, req.files, done, tab)
			if not ok then
				done(err)
			end
		else
			done()
		end
	end
	function tab:Send(text)
		text = Fields.limit(text or box.Text, limit)
		if s.dead or pending or (not text:match("%S") and #files == 0) then
			return
		end
		local req = { text = text, files = files }
		box.Text = ""
		files = {}
		self:ScrollToEnd()
		self:AddMessage({
			Role = "user",
			Text = text .. (#req.files > 0 and "\n" .. table.concat(req.files, ", ") or ""),
		})
		transmit(req)
	end
	function tab:Retry()
		if failed and not pending then
			transmit({ text = failed.text, files = failed.files })
		end
	end
	function tab:Stop()
		if not pending then
			return
		end
		pending = nil
		glyph.Image = ui.asset("arrow-up")
		self:SetStatus("Ready")
		if p.OnStop then
			p.OnStop(self)
		end
	end
	s:own(function()
		if pending and p.OnStop then
			p.OnStop(tab)
		end
		pending = nil
	end)
	tab:SetHistory(p.Messages or {})
	resize()
	return tab
end
return Chat
