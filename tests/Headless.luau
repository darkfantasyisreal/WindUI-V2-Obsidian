-- Lightweight adapter for running the original WindUI V2 entry point, constructors and optical kernel in Lune.
-- No Roblox layout engine, network, GPU or engine input dispatch.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local r = require("@lune/roblox")
local serde = require("@lune/serde")
local task = require("@lune/task")
local V, U = r.Vector2, r.UDim2
local E = r.Enum
local env = table.clone(r)
local viewport = V.new(1366, 768)
local mockBlur = require("@lune/process").args[3] == "blur"
local count = 0
local function signal()
	local handlers = {}
	local sig = {}
	function sig:Connect(fn)
		local c = {}
		count += 1
		handlers[c] = fn
		function c:Disconnect()
			if handlers[c] then
				count -= 1
				handlers[c] = nil
			end
		end
		return c
	end
	function sig:Wait()
		return 1 / 60
	end
	function sig:Once(fn)
		local c
		c = self:Connect(function(...)
			c:Disconnect()
			fn(...)
		end)
		return c
	end
	function sig:fire(...)
		for _, fn in pairs(handlers) do
			fn(...)
		end
	end
	return sig
end
local events = {}
for name in
	("InputChanged InputBegan InputEnded Destroying MouseEnter MouseLeave Activated SelectionGained SelectionLost Focused FocusLost TouchPinch WindowFocusReleased Heartbeat Changed RenderStepped PreRender MouseButton1Click MouseButton1Down MouseButton1Up MouseMoved AncestryChanged ChildAdded ChildRemoved TouchTap MouseButton2Click DescendantAdded MouseWheelForward MouseWheelBackward CharacterAdded"):gmatch(
		"%w+"
	)
do
	events[name] = true
end
local methods = {}
local objmt = {}
local checked = {}
local function verify(obj, k, v)
	if type(v) == "string" or k == "UserId" or k == "Enabled" then
		return
	end
	local c = obj.props.ClassName
	if c == "UIBlur" or c == "Players" or c == "GuiService" or c == "UserInputService" or c == "AssetService" then
		return
	end
	if v == nil or type(v) == "table" or type(v) == "function" or k == "dead" or k == "pixels" then
		return
	end
	local id = c .. "." .. k
	if checked[id] then
		return
	end
	local test = r.Instance.new(c)
	pcall(function()
		test[k] = v
	end)
	test:Destroy()
	checked[id] = true
end
function methods:JSONEncode(t)
	return serde.encode("json", t)
end
function methods:JSONDecode(t)
	return serde.decode("json", t)
end
function methods:WaitForChild(name)
	return self:FindFirstChild(name)
end
function methods:FindFirstChild(name)
	for _, child in ipairs(self.children) do
		if child.Name == name then
			return child
		end
	end
end
function methods:GetChildren()
	return table.clone(self.children)
end
function methods:FindFirstChildOfClass(class)
	for _, c in ipairs(self.children) do
		if c.ClassName == class then
			return c
		end
	end
end
function methods:IsDescendantOf(p)
	return self.Parent and (self.Parent == p or self.Parent:IsDescendantOf(p)) or false
end
function methods:IsA(name)
	return name == self.ClassName
		or (name == "BasePart" and self.ClassName == "Part")
		or name == "GuiObject" and self.Size and self.ClassName ~= "ScreenGui"
end
function methods:GetPropertyChangedSignal(k)
	self.signals[k] = self.signals[k] or signal()
	return self.signals[k]
end
function methods:Destroy()
	if self.dead then
		return
	end
	self.dead = true
	self.Destroying:fire()
	for _, c in ipairs(self:GetChildren()) do
		c:Destroy()
	end
	self.Parent = nil
end
function methods:IsFocused()
	return false
end
function methods:GetLastInputType()
	return E.UserInputType.Keyboard
end
function methods:IsKeyDown()
	return false
end
function methods:GetFocusedTextBox()
	return nil
end
function methods:WritePixelsBuffer(_, _, buf)
	self.pixels = buf
end
function methods:CreateEditableImage(opts)
	if self.fail then
		return nil
	end
	return setmetatable({ Size = opts.Size }, {
		__index = {
			WritePixelsBuffer = methods.WritePixelsBuffer,
			ReadPixelsBuffer = function(self)
				return self.pixels
			end,
			Destroy = function(t)
				t.pixels = nil
			end,
		},
	})
end
local function resolve(u, b)
	return V.new(u.X.Scale * b.X + u.X.Offset, u.Y.Scale * b.Y + u.Y.Offset)
end
function objmt:__index(k)
	if self.props[k] ~= nil then
		return self.props[k]
	end
	if methods[k] then
		return methods[k]
	end
	if events[k] then
		return self:GetPropertyChangedSignal("event" .. k)
	end
	if k == "AbsoluteSize" then
		return self.Parent and self.Size and resolve(self.Size, self.Parent.AbsoluteSize) or viewport
	end
	if k == "AbsolutePosition" then
		return self.Parent
				and self.Position
				and self.Parent.AbsolutePosition + resolve(self.Position, self.Parent.AbsoluteSize) - self.AnchorPoint * self.AbsoluteSize
			or V.zero
	end
	for _, child in ipairs(self.children) do
		if child.props.Name == k then
			return child
		end
	end
	return self.props[k]
end
function objmt:__newindex(k, v)
	verify(self, k, v)
	local old = self.props[k]
	if old == v then
		return
	end
	if k == "Parent" then
		if old then
			table.remove(old.children, table.find(old.children, self))
		end
		if v then
			table.insert(v.children, self)
		end
	end
	self.props[k] = v
	if self.signals[k] then
		self.signals[k]:fire()
	end
end
local function new(name)
	if (name == "UIBlur" and not mockBlur) or name == "UIShadow" then
		error("effect unavailable")
	end
	local props = {
		Interactable = true,
		ClassName = name,
		Name = name,
		Visible = true,
		TextBounds = V.new(0, 16),
		Text = "",
		AbsoluteCanvasSize = V.zero,
		AbsoluteContentSize = V.zero,
		GroupTransparency = 0,
		BackgroundColor3 = r.Color3.new(1, 1, 1),
		Enabled = true,
		CanvasPosition = V.zero,
		AnchorPoint = V.zero,
		Position = U.new(),
		ZIndex = 1,
		BackgroundTransparency = 0,
		ImageTransparency = 0,
		TextTransparency = 0,
		Rotation = 0,
	}
	return setmetatable({ props = props, signals = {}, children = {} }, objmt)
end
function methods:GetPivot()
	return r.CFrame.new()
end
function methods:Clone()
	local c = new(self.ClassName)
	c.Size = self.Size
	return c
end
env.Content = {
	fromObject = function(o)
		return { Object = o, SourceType = E.ContentSourceType.Object }
	end,
}
env.Instance = { new = new }
-- Keep delayed jobs in a local queue so teardown can be checked without wall-clock races.
local callbacks = {}
local function advance(seconds)
	for job, remaining in pairs(callbacks) do
		if remaining <= seconds then
			callbacks[job] = nil
			job()
		else
			callbacks[job] = remaining - seconds
		end
	end
end
env.task = table.clone(task)
env.task.delay = function(seconds, fn, ...)
	local args = table.pack(...)
	local job = function()
		fn(table.unpack(args, 1, args.n))
	end
	callbacks[job] = seconds
	return job
end
env.task.cancel = function(job)
	if type(job) == "function" then
		callbacks[job] = nil
	else
		task.cancel(job)
	end
end
local services = {}
env.game = {
	GetService = function(_, name)
		if not services[name] then
			services[name] = new(name)
		end
		return services[name]
	end,
}
local player = new("Player")
player.UserId = 1
function player:WaitForChild()
	return new("PlayerGui")
end
env.game:GetService("Players").LocalPlayer = player
env.game:GetService("GuiService").PreferredTransparency = 1
local serial = 0
function methods:GenerateGUID()
	serial += 1
	return "id" .. serial
end
function methods:GetMouse()
	return new("Mouse")
end
function methods:GetMouseLocation()
	return V.zero
end
function methods:IsStudio()
	return true
end
function methods:IsClient()
	return true
end
function methods:GetGuiInset()
	return V.zero, V.zero
end
function methods:GetUserThumbnailAsync()
	return "", true
end
function methods:GetTextSize(text, size)
	return V.new(#text * size / 2, size)
end
function methods:Create(obj, _, props)
	local completed = signal()
	return {
		Completed = completed,
		Cancel = function() end,
		Play = function()
			for k, v in pairs(props) do
				obj[k] = v
			end
			completed:fire(E.PlaybackState.Completed)
		end,
	}
end
env.typeof = function(t)
	if getmetatable(t) == objmt then
		return "Instance"
	end
	return typeof(t)
end
env.TweenInfo = {
	new = function(...)
		return { ... }
	end,
}
env.tick = os.clock
env.workspace = env.game:GetService("Workspace")
env.workspace.CurrentCamera = new("Camera")
env.workspace.CurrentCamera.props.ViewportSize = viewport
env.game.Players = services.Players
env.game.Workspace = env.workspace
env.game:GetService("AssetService").fail = require("@lune/process").args[2] ~= "editable"
env.game:GetService("RunService")
local root = r.deserializeModel(fs.readFile("dist/WindUI.rbxm"))[1]
local cache = {}
env.require = function(script)
	local path = type(script) == "table" and script.path or script:GetFullName()
	if cache[path] then
		return cache[path]
	end
	local e = table.clone(env)
	e.script = script
	local source = type(script) == "table" and fs.readFile(path) or script.Source
	local result = luau.load(source, { environment = e, debugName = path })()
	cache[path] = result
	return result
end
local web = require("@lune/process").args[4] == "web"
local fallback = require("@lune/process").args[2] == "sprites" or web
if fallback then
	env.getcustomasset = function(file)
		assert(
			fs.isFile(
				(require("@lune/process").args[1] == "installed" and "/sdcard/kawaiilua/workspace/" or "dist/") .. file
			),
			file
		)
		return "local://" .. file
	end
end
local M = env.require(root)
local fields = env.require(root.modules.Fields)
local showcase = env.require({ path = "examples/Showcase.luau" })
local function step(n)
	for _ = 1, n do
		services.RunService.Heartbeat:fire(1 / 60)
		advance(1 / 60)
	end
end
local function hex(c)
	return typeof(c) == "Color3" and "#" .. c:ToHex() or nil
end
local function dim(u)
	return typeof(u) == "UDim2" and { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset } or nil
end
local mode = require("@lune/process").args[1]
local recording = mode == "motion" or mode == "controls" or mode == "showcase"
local out = (mode == "polish" or mode == "installed" or recording or mode == "landscape" or mode == "v2")
		and "tests/out/" .. mode
	or "tests/out"
if fallback then
	out = web and "tests/out/web" or "tests/out/sprites"
end
local images = 0
local function stops(sequence)
	if typeof(sequence) ~= "ColorSequence" and typeof(sequence) ~= "NumberSequence" then
		return nil
	end
	local values = {}
	for _, point in ipairs(sequence.Keypoints) do
		table.insert(values, { point.Time, hex(point.Value) or point.Value })
	end
	return values
end
local function tree(o)
	local node = {
		class = o.ClassName,
		scale = o.ClassName == "UIScale" and o.Scale or nil,
		name = o.Name,
		sz = dim(o.Size) or (o.AutomaticSize and { 0, 0, 0, 0 } or nil),
		pos = dim(o.Position),
		a = { o.AnchorPoint.X, o.AnchorPoint.Y },
		z = o.ZIndex,
		bg = hex(o.BackgroundColor3),
		alpha = o.BackgroundTransparency,
		color = hex(o.TextColor3 or o.ImageColor3 or o.Color),
		text = tostring(o.Text or ""),
		ts = o.TextSize or 14,
		align = type(o.TextXAlignment) == "string" and o.TextXAlignment or o.TextXAlignment and o.TextXAlignment.Name,
		bold = o.Font == E.Font.BuilderSansBold,
		medium = o.Font == E.Font.BuilderSansMedium or o.FontFace and o.FontFace.Weight == E.FontWeight.Medium,
		angle = o.Rotation,
		colors = stops(o.Color),
		fade = stops(o.Transparency),
		center = o.HorizontalAlignment == "Center" or o.HorizontalAlignment == E.HorizontalAlignment.Center,
		endAlign = o.HorizontalAlignment == "Right" or o.HorizontalAlignment == E.HorizontalAlignment.Right,
		wrap = o.TextWrapped,
		auto = o.AutomaticSize == "Y"
			or o.AutomaticSize == "XY"
			or o.AutomaticSize == E.AutomaticSize.Y
			or o.AutomaticSize == E.AutomaticSize.XY,
		order = o.LayoutOrder or 0,
		pad = o.Padding and o.Padding.Offset or 0,
		radius = o.CornerRadius and o.CornerRadius.Offset,
		radiusScale = o.CornerRadius and o.CornerRadius.Scale,
		corners = o.TopLeftRadius and o.BottomRightRadius and {
			o.TopLeftRadius.Offset,
			o.TopRightRadius.Offset,
			o.BottomRightRadius.Offset,
			o.BottomLeftRadius.Offset,
		} or nil,
		autoX = o.AutomaticSize == "X"
			or o.AutomaticSize == "XY"
			or o.AutomaticSize == E.AutomaticSize.X
			or o.AutomaticSize == E.AutomaticSize.XY,
		middle = o.VerticalAlignment == "Center" or o.VerticalAlignment == E.VerticalAlignment.Center,
		imageAlpha = o.ImageTransparency,
		opacity = type(o.Transparency) == "number" and o.Transparency or 0,
		clip = o.ClipsDescendants or o.ClassName == "ScrollingFrame",
		left = o.PaddingLeft and o.PaddingLeft.Offset,
		top = o.PaddingTop and o.PaddingTop.Offset,
		children = {},
	}
	node.horizontal = o.FillDirection == "Horizontal" or o.FillDirection == E.FillDirection.Horizontal
	node.placeholder = o.PlaceholderText
	if o.TextTransparency == 1 then
		node.text = ""
		node.placeholder = ""
	end
	node.right = o.PaddingRight and o.PaddingRight.Offset
	node.bottom = o.PaddingBottom and o.PaddingBottom.Offset
	if type(o.Image) == "string" and o.Image:match("^local://WindUI/") then
		node.sprite = o.Image:match("([%w]+)%.png$")
		if o.ImageRectSize then
			local origin = o.ImageRectOffset or V.zero
			node.crop = { origin.X, origin.Y, o.ImageRectSize.X, o.ImageRectSize.Y }
		end
		if o.ScaleType == E.ScaleType.Slice and o.SliceScale then
			node.slice = o.SliceScale
		end
	end
	if o.ImageContent and o.ImageContent.Object and o.ImageContent.Object.pixels then
		local tex = o.ImageContent.Object
		images += 1
		node.tex = { images, tex.Size.X, tex.Size.Y }
		fs.writeFile(out .. "/tex" .. images .. ".rgba", tex.pixels)
	end
	if o.ClassName == "ImageLabel" and o.Image == "" and not o.ImageContent then
		print("missing", o.Name)
	end
	for _, child in ipairs(o.children) do
		if
			child.Visible
			and child.Enabled ~= false
			and child.GroupTransparency < 1
			and child.ClassName ~= "Camera"
			and child.ClassName ~= "Part"
		then
			table.insert(node.children, tree(child))
		end
	end
	return node
end
-- Export the visible window and its backdrop. The adapter cannot compute AutomaticSize.
local function descendant(root, name)
	for _, child in ipairs(root:GetChildren()) do
		if child.Name == name then
			return child
		end
		local result = descendant(child, name)
		if result then
			return result
		end
	end
end
local anchors
if web and require("@lune/process").args[5] == "layout" then
	anchors = serde.decode("json", fs.readFile(out .. "/anchors.layout"))
end
local function placeField(trigger, key)
	if not anchors then
		return
	end
	local rect = assert(anchors[key])
	local field = trigger.Parent.Right:FindFirstChild("Value")
	field.props.AbsolutePosition = V.new(rect[1], rect[2])
	field.props.AbsoluteSize = V.new(rect[3], rect[4])
end
local function snapshot(win, key, background)
	-- The optical scheduler yields by elapsed time. On a busy host the first
	-- large surface can still be pending after a fixed number of heartbeats.
	if M.Creator.EditableSupported and win.UI:glassAllowed() then
		local surface = win.Chrome.Material.OpticalSurface
		for _ = 1, 100 do
			if surface.Visible and surface.ImageTransparency < 0.001 then
				break
			end
			step(20)
		end
		assert(surface.Visible and surface.ImageTransparency < 0.001, key .. " missing glass")
	end
	-- AutomaticSize.Y isn't evaluated by the mock. Resolve group height
	-- before the native nine-slice mask requests its image.
	for _, frame in ipairs(win.Selected.Body:GetChildren()) do
		if frame.Name == "Group" then
			local height = 0
			for _, row in ipairs(frame:GetChildren()) do
				if row.Name == "Element" then
					height += row.Static.ElementFrame.Size.Y.Offset
				else
					height += 1
				end
			end
			frame.props.AbsoluteSize = V.new(win.Size.X - win.SidebarWidth - 24, height)
			frame:GetPropertyChangedSignal("AbsoluteSize"):fire()
		end
	end
	local shell = tree(win.Chrome.Pages.Parent.Parent.Parent.Parent)
	shell.pos = dim(win.Holder.Position)
	if win.ShowingSomething and win.DarkeningFrame.Visible then
		-- Roblox moves the content under a fading CanvasGroup for dialogs.
		shell.contentFade = win.Chrome.Pages.Parent.Parent.Parent.Parent.Parent.Parent.GroupTransparency
		table.insert(shell.children, tree(win.DarkeningFrame._Instance))
	end
	if win.FocusRoot and win.FocusRoot.Parent then
		table.insert(shell.children, tree(win.FocusRoot.Parent))
	end
	local scene = {
		class = "ScreenGui",
		name = "WindUI",
		sz = { 0, viewport.X, 0, viewport.Y },
		pos = { 0, 0, 0, 0 },
		a = { 0, 0 },
		children = { shell },
	}
	fs.writeFile(out .. "/" .. key .. ".json", serde.encode("json", scene))
end
if not fs.isDir("tests/out") then
	fs.writeDir("tests/out")
end
if not fs.isDir(out) then
	fs.writeDir(out)
end
if mode == "atlas" then
	-- Pre-render the draggable sample using the same optics as the live UI.
	local side, cols = 72, 13
	local atlas = buffer.create(side * cols * side * 8 * 4)
	local satin = M.Glass.satin(M.ScreenGui._Instance, U.fromOffset(350, 50), "Satin", 960, 194)
	local host = new("Frame")
	host.BackgroundColor3 = r.Color3.fromHex("09090b")
	host.Parent = satin
	local lens = M.Glass.bind(
		host,
		{ satin },
		{ Enabled = false, StaticPhoto = true, ImageRefresh = math.huge, AdaptiveQuality = false }
	)
	for k, geometry in ipairs({ { 350, 50, 44, 13 }, { 576, 116, 78, 22 } }) do
		local width, height, size, radius = table.unpack(geometry)
		satin.Size = U.fromOffset(width, height)
		host.Size = U.fromOffset(size, size)
		for row, material in ipairs({ "Normal", "Reflection", "Oil", "Morph" }) do
			lens:SetOptions({ Enabled = true, Mode = material, Radius = radius, Quality = "Ultra" })
			for col = 0, cols - 1 do
				host.Position = U.fromOffset(8 + col * (width - size - 16) / (cols - 1), (height - size) * 0.5)
				lens:Invalidate()
				repeat
					step(16)
				until not lens.queued
				assert(lens.target and not lens.failed)
				local src = lens.target
				local stride = src.Size.X
				local offset = ((k - 1) * 4 + row - 1) * side * cols * side + col * side
				for j = 0, side - 1 do
					local srcY = math.floor((j + 0.5) * stride / side)
					for i = 0, side - 1 do
						local srcX = math.floor((i + 0.5) * stride / side)
						buffer.writeu32(
							atlas,
							4 * (offset + j * cols * side + i),
							buffer.readu32(src.pixels, 4 * (srcY * stride + srcX))
						)
					end
				end
			end
		end
	end
	fs.writeFile("tests/out/Glass.rgba", atlas)
	lens:Destroy()
	satin:Destroy()
	print("Optical atlas", side * cols, side * 8)
	return
end
if mode == "polish" or mode == "installed" then
	local failures = {}
	local function expect(ok, label)
		if not ok then
			print("FAILED", label)
			table.insert(failures, label)
		end
	end
	for _, size in ipairs({ { 606, 338 }, { 844, 390 }, { 390, 760 }, { 320, 540 }, { 1366, 768 } }) do
		viewport = V.new(size[1], size[2])
		services.UserInputService.TouchEnabled = size[1] < 1000
		local w, home, background, sample
		if mode == "installed" then
			local installed = "/sdcard/kawaiilua/"
			local file = fs.readFile(installed .. "scripts/WindUI Usage.luau")
			local code = fs.readFile("dist/main.luau")
			local private = size[1] == 390 or size[1] == 606
			local fallback = size[1] == 320
			local calls = 0
			env.game.HttpGet = function(_, url)
				calls += 1
				assert(url == "https://raw.githubusercontent.com/darkfantasyisreal/WindUI-V2-Obsidian/main/dist/main.luau")
				return fallback and "404: Not Found" or code
			end
			env.syn = {
				request = function(req)
					calls += 1
					assert(req.Method == "GET" and req.Url == "https://api.github.com/repos/darkfantasyisreal/WindUI-V2-Obsidian/contents/dist/main.luau?ref=main")
					assert(req.Headers.Accept == "application/vnd.github.raw+json")
					assert(req.Headers.Authorization == (private and "Bearer test-only" or nil))
					return { StatusCode = 200, Body = code }
				end,
			}
			env.loadstring = function(source)
				if source ~= code then
					return nil, "Invalid response"
				end
				return luau.load(source, { environment = env, debugName = "main.luau" })
			end
			local usage = luau.load(file, { environment = env, debugName = "Usage" })
			w, home, background, sample, M = usage(private and { GitHubToken = "test-only" } or nil)
			assert(calls == (fallback and 2 or 1), "Unexpected number of HTTP requests")
			assert(
				w.Selected.Title == "Workspace" and background and background.Parent == w.Chrome.Material,
				"Usage must keep the background inside the window"
			)
		else
			local chat
			w, home, chat, background, sample = showcase(M)
			env.require({ path = "examples/V2Sliders.luau" })(w)
		end
		step(180)
		expect(
			background
				and background.Parent == w.Chrome.Material
				and background.AbsoluteSize == w.Chrome.Material.AbsoluteSize,
			"Window-bound backdrop"
		)
		expect(
			w.Chrome.Brand.Visible
				and w.Chrome.Title.Text == "WindUI"
				and w.Chrome.Description.Text == "Obsidian"
				and w.Chrome.Brand:FindFirstChild("lucide:wind"),
			"Compact hub identity"
		)
		local function settle()
			for _ = 1, 240 do
				step(16)
				local busy = false
				for l in pairs(w.UI.ctx.lenses) do
					if l.queued or l.worker then
						busy = true
						break
					end
				end
				if not busy then
					step(36)
					return
				end
			end
			error("Optical queue did not settle")
		end
		if web then
			sample.props.AbsoluteSize =
				V.new(home.Page.AbsoluteSize.X - 2 * home.Body.UIPadding.PaddingLeft.Offset, sample.Size.Y.Offset)
			sample:GetPropertyChangedSignal("AbsoluteSize"):fire()
			local knob = w.AllElementsWithFlag.Optics
			local finger = {
				UserInputType = E.UserInputType.Touch,
				Position = knob.Control.AbsolutePosition + knob.Control.AbsoluteSize / 2,
			}
			expect(not knob.BarFrame.Refraction.OpticalSurface.Visible, "Toggle idle")
			knob.Control.InputBegan:fire(finger)
			step(48)
			expect(math.abs(knob.BarFrame.UIScale.Scale - 1.67) < 0.01, "V2 thumb expansion")
			if size[1] == 606 then
				snapshot(w, "toggle606", background)
			end
			services.UserInputService.WindowFocusReleased:fire()
			step(50)
			expect(
				knob.Value and home.Body.ScrollingEnabled and not knob.BarFrame.Refraction.OpticalSurface.Visible,
				"Cancel toggle"
			)
			knob.Control.InputBegan:fire(finger)
			services.UserInputService.InputEnded:fire(finger)
			step(45)
			expect(not knob.Value and not w.Chrome.Material.Visible, "Tap off")
			knob.Control.InputBegan:fire(finger)
			finger.Position += V.new(80, 0)
			services.UserInputService.InputChanged:fire(finger)
			services.UserInputService.InputEnded:fire(finger)
			step(45)
			expect(knob.Value and w.Chrome.Material.Visible and knob.BarFrame.Position.X.Scale == 1, "Drag back on")
			local tile = sample["Move glass"]
			local surface = tile.OpticalSurface
			local origin = surface.ImageRectOffset
			local drag =
				{ UserInputType = E.UserInputType.Touch, Position = tile.AbsolutePosition + tile.AbsoluteSize / 2 }
			tile.InputBegan:fire(drag)
			drag.Position += V.new(57, 0)
			services.UserInputService.InputChanged:fire(drag)
			expect(surface.ImageRectOffset ~= origin and not home.Body.ScrollingEnabled, "Native atlas follows pointer")
			drag.Position -= V.new(57, 0)
			services.UserInputService.InputChanged:fire(drag)
			services.UserInputService.InputEnded:fire(drag)
			expect(surface.ImageRectOffset == origin and home.Body.ScrollingEnabled, "Photo drag releases scrolling")
			expect(
				background.Image == "local://WindUI/Desktop.png" and w.Chrome.Material:FindFirstChild("ReturnLight"),
				"Native image-backed window"
			)
			local boxPage = w:Tab({ Title = "Typing" })
			local count, save, submit = 0, 0, ""
			local config = w.Config
			w.Config = {
				SaveChanges = function()
					save += 1
				end,
			}
			local field = boxPage:Textbox({
				Title = "Text",
				Flag = "Typing",
				Clearable = true,
				MaxLength = 4,
				OnChange = function()
					count += 1
				end,
				OnSubmit = function(v)
					submit = v
				end,
			})
			w.Config = config
			expect(not field.Control.Parent.Clear.Visible, "Clear hidden on empty input")
			field.Control.Focused:fire()
			for _, v in ipairs({ "Đ", "Đi", "Điệ", "Điện", "Điện!" }) do
				field.Control.Text = v
			end
			expect(field.Value == "Điện" and count == 4 and save == 0, "Instant input without write per key")
			field.Control.FocusLost:fire(true)
			expect(submit == "Điện" and save == 1, "Flush once on submit")
			local changes = {}
			local basic = boxPage:Input({
				Title = "Project",
				Placeholder = "Name",
				OnChange = function(value, enter)
					table.insert(changes, { value, enter })
				end,
			})
			local fieldBox = basic.Control
			expect(
				fieldBox.TextSize == field.Control.TextSize and fieldBox.Parent.Name == "Field",
				"Shared text metrics"
			)
			fieldBox.Text = "Bản thử"
			expect(#changes == 0, "Plain V2 input commits on blur")
			fieldBox.FocusLost:fire(true)
			expect(
				#changes == 1
					and changes[1][1] == "Bản thử"
					and changes[1][2] == true
					and basic.Value == "Bản thử",
				"Enter commits once"
			)
			basic:Set("Tên")
			expect(#changes == 2 and changes[2][2] == false and fieldBox.Text == "Tên", "Plain setter callback")
			local changed, clicked = 0, 0
			local multi = boxPage:Dropdown({
				Title = "Set",
				Options = { "A", "B", "C" },
				Selected = { "A" },
				IsMulti = true,
				AllowNone = false,
				OnChange = function()
					changed += 1
				end,
			})
			multi.Control.Activated:fire()
			step(38)
			local menu = w.FocusRoot.Menu
			menu.A.Activated:fire()
			expect(multi.Value[1] == "A" and changed == 0, "Guard last selected item")
			menu.B.Activated:fire()
			expect(multi.Value[2] == "B" and changed == 1 and menu.B.check.Visible, "Multi-select stays open")
			multi:Refresh({ {
				Title = "B",
				OnClick = function()
					clicked += 1
				end,
			}, "C" })
			w.FocusRoot.Menu.C.Activated:fire()
			w.FocusRoot.Menu.B.Activated:fire()
			expect(multi.Value[1] == "C" and clicked == 1, "Refresh and item callback")
			multi:SetDisabled(true)
			multi.Control.Activated:fire()
			expect(not w.FocusRoot, "Disabled dropdown")
			multi:SetDisabled(false)
			multi:Open()
			step(3)
			w:Dismiss()
			multi:Open()
			step(45)
			expect(w.FocusRoot and w.FocusRoot.Menu, "Interrupt and reopen dropdown")
			multi:Close()
			boxPage:Destroy()
			if size[1] == 390 or size[1] == 320 then
				local button = w.Chrome.Bar.Sidebar
				button.Activated:fire()
				local panel = w.FocusRoot
				expect(
					panel and panel.Size.X.Offset == panel.Size.Y.Offset and panel.Size.X.Offset <= 44,
					"Round sidebar origin"
				)
				if size[1] == 390 then
					snapshot(w, "sidebarStart", background)
				end
				local frames = {}
				local function capture(n)
					for _ = 1, n do
						step(1)
						if size[1] == 390 then
							table.insert(frames, tree(panel.Parent))
						end
					end
				end
				capture(4)
				expect(panel.Size.X.Offset < 34, "Menu pinches before unfolding")
				capture(5)
				local mid = panel.Size.X.Offset
				if size[1] == 390 then
					snapshot(w, "sidebarOpening", background)
				end
				capture(28)
				if size[1] == 390 then
					fs.writeFile(out .. "/sidebar.frames", serde.encode("json", frames))
				end
				step(20)
				expect(
					mid > 44
						and mid < panel.Size.X.Offset
						and panel.Position.Y.Offset >= 0
						and panel.Size.Y.Offset + panel.Position.Y.Offset <= w.Size.Y,
					"Sidebar grows into bounds"
				)
				expect(
					panel.WindowControls.Minimize.Light and panel.WindowControls.Close.Light,
					"Window actions stay outside scroll"
				)
				if size[1] == 390 then
					local last = panel.WindowControls.Close
					expect(
						last
							and last.AbsolutePosition.Y + last.AbsoluteSize.Y
								<= panel.AbsolutePosition.Y + panel.AbsoluteSize.Y,
						"Sidebar fits the final action without clipping"
					)
					snapshot(w, "sidebarOpen", background)
				end
				w:Dismiss()
				step(3)
				button.Activated:fire()
				step(40)
				expect(w.FocusRoot and w.FocusRoot.Menu, "Interruptible sidebar")
				panel = w.FocusRoot
				w.FocusRoot.Menu.Workspace.Activated:fire()
				if size[1] == 390 then
					frames = {}
					for _ = 1, 35 do
						step(1)
						if not panel.Parent then
							break
						end
						table.insert(frames, tree(panel.Parent))
					end
					fs.writeFile(out .. "/sidebar-close.frames", serde.encode("json", frames))
				end
				step(50)
				expect(not w.FocusRoot and w.Selected == home, "Select from sidebar")
				w:SetReducedMotion(true)
				button.Activated:fire()
				expect(w.FocusRoot.Size.X.Offset > 44, "Instant reduced motion")
				w:Dismiss()
				w:SetReducedMotion(false)
			end
		end
		local function rowCorners(control, top, bottom)
			local bar = control.Frame
			local corner = bar:FindFirstChildOfClass("UICorner")
			local function rounded(v)
				return v and v.Offset > 0
			end
			expect(
				corner
					and corner.TopLeftRadius
					and rounded(corner.TopLeftRadius) == top
					and rounded(corner.TopRightRadius) == top
					and rounded(corner.BottomLeftRadius) == bottom
					and rounded(corner.BottomRightRadius) == bottom,
				"Joined corners " .. control.Title
			)
		end
		rowCorners(w.AllElementsWithFlag.Optics, true, false)
		rowCorners(w.AllElementsWithFlag.Bend, false, false)
		rowCorners(w.AllElementsWithFlag.Quality, false, true)
		local selector = w.AllElementsWithFlag.Quality.Control
		local tap = {
			UserInputType = E.UserInputType.Touch,
			Position = selector.Track.AbsolutePosition + selector.Track.AbsoluteSize * 0.5,
			KeyCode = E.KeyCode.Unknown,
		}
		selector.InputBegan:fire(tap)
		services.UserInputService.InputEnded:fire(tap)
		expect(services.GuiService.SelectedObject ~= selector, "Touch should not add keyboard focus ring")
		local tabs = {}
		for _, v in pairs(w.Tabs) do
			tabs[v.Title] = v
		end
		local elements = tabs.Elements
		expect(elements and elements.Sections, "Elements topbar")
		if elements and elements.Sections then
			elements:Select()
			local bar = elements.Sections
			step(50)
			for i, section in ipairs(bar.Pages) do
				bar.Buttons[i].Activated:fire()
				step(45)
				expect(
					section.Body.Visible
						and bar.Selected == i
						and section.Body.AbsolutePosition.Y
							>= bar.Frame.AbsolutePosition.Y + bar.Frame.AbsoluteSize.Y,
					"Content under fixed tabs"
				)
				for j, other in ipairs(bar.Pages) do
					assert(other.Body.Visible == (i == j))
				end
				if i == 1 then
					snapshot(w, "elements" .. size[1], background)
				elseif size[1] == 606 then
					snapshot(w, (i == 2 and "choices" or "actions") .. size[1], background)
				end
			end
			home:Select()
			step(50)
		end
		expect(w.UI.ctx.glass.Quality == "HD", "HD by default")
		if w.AllElementsWithFlag.GlassMode then
			local chooser = w.AllElementsWithFlag.GlassMode
			local seen = {}
			for i, name in ipairs({ "Normal", "Reflection", "Oil", "Morph" }) do
				chooser:Set(i)
				expect(w.UI.ctx.glass.Mode == name, "Glass mode " .. name)
				if fallback then
					local atlas = sample["Move glass"].OpticalSurface
					expect(
						background.Image == "local://WindUI/Desktop.png" and sample.Image == "local://WindUI/Satin.png",
						"Bundled images"
					)
					expect(
						atlas.Visible
							and string.find(atlas.Image, "Glass" .. name, 1, true)
							and atlas.ImageRectSize.X >= 156,
						"Atlas " .. name
					)
				end
				local opts
				for l in pairs(w.UI.ctx.lenses) do
					if l.host == sample["Move glass"] then
						opts = l.options
					end
				end
				local key = tostring(opts.Curvature)
					.. "/"
					.. tostring(opts.ReflectionIntensity)
					.. "/"
					.. tostring(opts.FrostIntensity)
				expect(not seen[key], "Distinct optical response " .. name)
				seen[key] = true
				if (web or (mode == "installed" and M.Creator.EditableSupported)) and size[1] == 606 then
					settle()
					snapshot(w, "glass" .. name, background)
				end
			end
			chooser:Set(2)
			if (web or mode == "installed") and size[1] ~= 606 then
				tabs.Appearance:Select()
				step(50)
				snapshot(w, "appearance" .. size[1], background)
				tabs.Chat:Select()
				step(50)
				snapshot(w, "chat" .. size[1], background)
				home:Select()
				step(50)
			end
		else
			expect(false, "Four live materials")
		end
		if M.Creator.EditableSupported and not fallback then
			local lens = sample["Move glass"].OpticalSurface
			settle()
			print(
				"Settled layers",
				size[1],
				lens.ImageContent.Object.Size,
				w.Chrome.Material.OpticalSurface.ImageContent.Object.Size
			)
			expect(
				lens.Visible and lens.ImageContent.Object.Size.X >= sample["Move glass"].Size.X.Offset * 1.5,
				"HD lens samples"
			)
		end
		snapshot(w, "workspace" .. size[1], background)
		if web then
			expect(M.Glass.Stats.Rendered == 0, "No queued optical updates on atlas path")
			tabs.Controls:Select()
			step(40)
			snapshot(w, "inputs" .. size[1], background)
			local lang = w.AllElementsWithFlag.Language
			placeField(lang.Control, "inputs" .. size[1])
			lang.Control.Activated:fire()
			step(42)
			local pop = w.FocusRoot
			expect(pop and pop.Parent.ZIndex > w.DarkeningFrame.ZIndex, "Popup clears the dialog shield")
			expect(
				pop.Position.Y.Offset >= 0 and pop.Position.Y.Offset + pop.Size.Y.Offset <= w.Size.Y,
				"Menu stays within window"
			)
			snapshot(w, "dropdown" .. size[1], background)
			pop.Menu["Tiếng Việt"].Activated:fire()
			expect(
				lang.Value == "Tiếng Việt" and lang.Selected == lang.Value and not w.FocusRoot,
				"Language dropdown selects once"
			)
			lang.Control.Activated:fire()
			step(12)
			w.FocusRoot.Parent.Outside.Activated:fire()
			expect(not w.FocusRoot and lang.Value == "Tiếng Việt", "Outside dismiss preserves value")
			step(24)
			lang:Select("English", true)
			home:Select()
			step(40)
		end
		w:OpenSettings()
		step(100)
		for _, modal in pairs(w.ActiveDialogs) do
			local frame = modal.ModalFrame
			local body = frame:FindFirstChild("SettingsBody")
			expect(
				modal.HolderFrame.AbsoluteSize.Y <= w.Size.Y - 32 and body and body.ClipsDescendants,
				"Compact settings"
			)
			if body then
				local scroll = body.ScrollingFrame
				expect(
					scroll.AbsolutePosition.Y >= frame.Header.AbsolutePosition.Y + frame.Header.AbsoluteSize.Y
						and scroll.AbsolutePosition.Y + scroll.AbsoluteSize.Y <= frame.Footer.AbsolutePosition.Y,
					"Settings scroll bounds"
				)
				snapshot(w, "settings" .. size[1], background)
				if web then
					local theme = assert(descendant(body, "Dropdown"), "Theme trigger")
					placeField(theme, "settings" .. size[1])
					theme.Activated:fire()
					step(42)
					local popup = assert(w.FocusRoot, "Theme dropdown failed to open")
					expect(
						popup.Parent.ZIndex > w.DarkeningFrame.ZIndex and w.ShowingSomething,
						"Settings dropdown above modal"
					)
					snapshot(w, "themeMenu" .. size[1], background)
					local target
					for _, b in ipairs(popup.Menu:GetChildren()) do
						if b.ClassName == "TextButton" and not b.check.Visible then
							target = b
							break
						end
					end
					local before = M.Creator.ThemeModule.CurrentTheme
					assert(target, "Need a second theme").Activated:fire()
					step(38)
					expect(
						not w.FocusRoot and w.ShowingSomething and M.Creator.ThemeModule.CurrentTheme ~= before,
						"Theme changes, Settings stays open"
					)
					theme.Activated:fire()
					step(42)
					local original = M.Creator.ThemeModule.AllThemes[before]
					w.FocusRoot.Menu[original.Name or before].Activated:fire()
					step(40)
					expect(M.Creator.ThemeModule.CurrentTheme == before, "Restore previous theme")
				end
			end
			if body then
				frame.Footer.Done.Activated:fire()
			else
				modal:Close()
			end
		end
		step(60)
		expect(not w.ShowingSomething, "Done closes compact dialog")
		if web and w.SidebarOnlyIcon then
			w.Chrome.Bar.Sidebar.Activated:fire()
			step(40)
			w.FocusRoot.WindowControls.Minimize.Activated:fire()
			step(60)
			expect(not w.Opened and not w.Holder.Visible and not w.FocusRoot, "Compact minimize hides entire surface")
			w:Restore()
			step(80)
			expect(
				w.Opened and w.Holder.Visible and background:IsDescendantOf(w.Holder._Instance),
				"Restore keeps glass inside window"
			)
			w.Chrome.Bar.Sidebar.Activated:fire()
			step(40)
			w.FocusRoot.WindowControls.Close.Activated:fire()
		else
			w:Destroy()
		end
		step(120)
		expect(M.Glass.Stats.Active == 0 and M.Glass.Stats.Failed == 0, "Material cleanup")
		if #failures > 0 then
			break
		end
		print("Polish OK", size[1])
	end
	assert(#failures == 0, table.concat(failures, ", "))
	return
end
if mode == "v2" then
	local makeSliders = env.require({ path = "examples/V2Sliders.luau" })
	local input = services.UserInputService
	for _, size in ipairs({ { 390, 760 }, { 1366, 768 }, { 320, 540 } }) do
		viewport = V.new(size[1], size[2])
		input.TouchEnabled = size[1] < 1000
		local w, home, _, background = showcase(M)
		step(90)
		local page, basic, full, tip, auto, direct, thick = makeSliders(w)
		assert(w.Selected == home)
		page:Select()
		page.Body.ScrollingEnabled = true
		step(90)
		assert(page == w.Selected and basic.ValueBox.Visible and basic.ValueBox:IsA("TextBox"))
		assert(basic.BarFrame.Size.X.Offset > basic.BarFrame.Size.Y.Offset * 1.5)
		assert(full.FullWidth and not full.Frame.Left.Visible and not full.ValueBox.Visible)
		assert(full.Control.Size.X.Scale == 1 and full.LineFrame.Size.X.Scale == 1)
		assert(tip.IsTooltip and tip.IsTooltipOnBottom and not tip.ValueBox.Visible)
		assert(auto.AutoSensitivity and not direct.AutoSensitivity and thick.Thickness == 20)
		local width = page.Page.AbsoluteSize.X - 2 * page.Body.UIPadding.PaddingLeft.Offset
		for _, c in ipairs({ basic, full, tip, auto, direct, thick }) do
			-- Resolve the mock layout before sampling the moving optical layer.
			local frame, bar = c.Frame._Instance, c.BarFrame
			frame.props.AbsoluteSize = V.new(width, frame.Size.Y.Offset)
			frame:GetPropertyChangedSignal("AbsoluteSize"):fire()
			c.Control.props.AbsoluteSize = V.new(c.FullWidth and width - 24 or c.LineFrame.Size.X.Offset, c.UI.hit)
			c.Control.props.AbsolutePosition = page.Page.AbsolutePosition
			local function resize()
				bar.props.AbsoluteSize = V.new(bar.Size.X.Offset, bar.Size.Y.Offset) * bar.UIScale.Scale
				bar.Refraction:GetPropertyChangedSignal("AbsoluteSize"):fire()
			end
			w.UI.s:on(bar:GetPropertyChangedSignal("Size"), resize)
			w.UI.s:on(bar.UIScale:GetPropertyChangedSignal("Scale"), resize)
			resize()
		end
		assert(full.LineFrame.AbsoluteSize.X > basic.LineFrame.AbsoluteSize.X)
		snapshot(w, "rest" .. size[1], background)
		local function point(c, ratio)
			local span = c.LineFrame.BarHolder
			return span.AbsolutePosition + span.AbsoluteSize * V.new(ratio, 0.5)
		end
		local function touch(c, ratio)
			return {
				UserInputType = E.UserInputType.Touch,
				KeyCode = E.KeyCode.Unknown,
				Position = point(c, ratio),
			}
		end
		if size[1] ~= 320 and require("@lune/process").args[4] == "motion" then
			local frames = {}
			local controls = { basic, full, tip, auto, direct, thick }
			local movement = { 0.36, -0.46, 0.36, 0.80, 0.84, 0.55 }
			for index, c in ipairs(controls) do
				local initial = c.Value / c.Max
				local finger = touch(c, initial)
				for i = 0, 59 do
					if i == 5 then
						c.Control.InputBegan:fire(finger)
					elseif i >= 12 and i <= 43 then
						local t = (i - 12) / 31
						local delta = movement[index]
						finger.Position = point(c, initial + delta * (1 - math.cos(t * math.pi)) / 2)
						input.InputChanged:fire(finger)
					elseif i == 49 then
						input.InputEnded:fire(finger)
					end
					step(2)
					local surface = c.BarFrame.Refraction.OpticalSurface
					if c.IsLabelOnBar and surface.Visible then
						assert(surface.ImageTransparency >= 0.65, "Glass opacity jumped after thumb resize")
					end
					table.insert(frames, { index = index, slider = tree(c.Control) })
				end
				step(60)
				assert(page.Body.ScrollingEnabled and c.BarFrame.UIScale.Scale == 1)
			end
			local name = size[1] == 390 and "/v2.frames" or "/v2-desktop.frames"
			fs.writeFile(out .. name, serde.encode("json", frames))
			basic:Set(50, true)
			full:Set(64, true)
			tip:Set(40, true)
			for _, c in ipairs({ auto, direct, thick }) do
				c:Set(50, true)
			end
		end
		local function checkInset(c)
			local bar, line = c.BarFrame, c.LineFrame
			local offset = bar.AbsolutePosition - line.AbsolutePosition
			local opposite = line.AbsoluteSize - offset - bar.AbsoluteSize
			assert(math.min(offset.X, offset.Y, opposite.X, opposite.Y) >= 1, "Thumb escaped " .. c.Title)
			assert(math.abs(offset.Y - opposite.Y) <= 1 and bar.UIScale.Scale == 1)
			assert(not bar.Refraction:FindFirstChildOfClass("UIStroke"))
		end
		local function press(c, ratio)
			local initial = c.BarFrame.Size.X.Offset
			local finger = touch(c, ratio)
			c.Control.InputBegan:fire(finger)
			step(60)
			assert(c.BarFrame.Size.X.Offset > initial and not page.Body.ScrollingEnabled)
			if c.IsLabelOnBar then
				checkInset(c)
			else
				assert(c.BarFrame.UIScale.Scale > 1)
			end
			return finger
		end
		local function release(c, finger)
			input.InputEnded:fire(finger)
			step(60)
			assert(page.Body.ScrollingEnabled and c.BarFrame.UIScale.Scale == 1)
		end
		local grab = touch(basic, 0.5)
		grab.Position += V.new(12, 0)
		basic.Control.InputBegan:fire(grab)
		step(20)
		assert(basic.Value == 50, "Grabbing the end of a capsule must not change its value")
		release(basic, grab)
		local finger = press(tip, 0.4)
		-- V2's auto sensitivity moves one step per pixel on a short rail.
		local distance = math.max(20, tip.LineFrame.BarHolder.AbsoluteSize.X * 0.2)
		finger.Position += V.new(distance, 0)
		input.InputChanged:fire(finger)
		step(65)
		local popup = tip.BarFrame.TooltipHolder.Tooltip
		assert(tip.Value == 60 and popup.Transparency.GroupTransparency == 0)
		assert(tip.BarFrame.Size.X.Offset > basic.BarFrame.Size.X.Offset, "Press must widen the capsule")
		assert(tip.BarFrame.Refraction.OpticalSurface.Visible == M.Creator.EditableSupported)
		snapshot(w, "sliders" .. size[1], background)
		local held = tip.BarFrame.Size.X.Offset
		finger.Position -= V.new(1, 0)
		input.InputChanged:fire(finger)
		step(1)
		finger.Position = point(tip, 0.42)
		input.InputChanged:fire(finger)
		step(3)
		assert(tip.BarFrame.Size.X.Offset > held, "Drag must stretch beyond the held width")
		release(tip, finger)
		assert(tip.BarFrame.Size.X.Offset == basic.BarFrame.Size.X.Offset)
		assert(popup.Transparency.GroupTransparency == 1)
		for _, c in ipairs({ auto, direct, thick }) do
			local rest = c.BarFrame.Size
			checkInset(c)
			c:Set(500, true)
			checkInset(c)
			finger = press(c, 0.5)
			assert(c.Value == 500 and c.ValueBox.Visible and c.ValueBox.Text == "500")
			finger.Position += V.new(10, 0)
			input.InputChanged:fire(finger)
			assert(c == auto and c.Value == 510 or c ~= auto and c.Value > 510)
			step(4)
			checkInset(c)
			if c == direct then
				step(42)
				snapshot(w, "drag" .. size[1], background)
			end
			for _, endRatio in ipairs({ 0, 1 }) do
				finger.Position = point(c, endRatio)
				input.InputChanged:fire(finger)
				step(4)
				assert(c.Value == endRatio * 1000 and c.ValueBox.Text == tostring(c.Value))
				checkInset(c)
			end
			release(c, finger)
			assert(c.ValueBox.Visible and c.ValueBox.Text == "1000" and c.BarFrame.Size == rest)
			checkInset(c)
			c:Set(0, true)
			checkInset(c)
		end
		-- Explicit tooltip + value-on-bar remains available to existing callers.
		local combined = page:Slider({
			Title = "Custom",
			IsLabelOnBar = true,
			BarSize = V.new(46, 24),
			Thickness = 20,
			IsTooltip = true,
		})
		local hold = press(combined, 0.5)
		assert(not combined.ValueBox.Visible and combined.BarFrame.Size.Y.Offset == 16)
		release(combined, hold)
		assert(combined.ValueBox.Visible)
		local edit = press(full, 1)
		assert(full.Value == 100)
		release(full, edit)
		local editorTap = {
			UserInputType = E.UserInputType.Touch,
			KeyCode = E.KeyCode.Unknown,
			Position = basic.LineFrame.AbsolutePosition - V.new(18, 0),
		}
		basic.Control.InputBegan:fire(editorTap)
		assert(basic.Value == 50 and page.Body.ScrollingEnabled)
		basic.ValueBox.Text = "72"
		basic.ValueBox.FocusLost:fire(true)
		assert(basic.Value == 72)
		w:Destroy()
		step(90)
		assert(M.Glass.Stats.Active == 0 and M.Glass.Stats.Failed == 0)
		print("V2 sliders OK", size[1])
	end
	return
end
local fast = mode == "quick"
for _, s in
	ipairs(
		(mode == "bench" or mode == "baseline") and {}
			or mode == "showcase" and { { 1366, 768 } }
			or recording and { { 390, 760 } }
			or mode == "landscape" and { { 844, 390 } }
			or fast and { { 1366, 768 }, { 390, 760 } }
			or {
				{ 1920, 1080 },
				{ 1366, 768 },
				{ 1024, 600 },
				{ 932, 430 },
				{ 844, 390 },
				{ 667, 375 },
				{ 390, 760 },
				{
					320,
					540,
				},
			}
	)
do
	viewport = V.new(s[1], s[2])
	services.UserInputService.TouchEnabled = s[1] < 1000
	local w, home, chat, background, sample, style = showcase(M)
	env.require({ path = "examples/V2Sliders.luau" })(w)
	step(120)
	assert(w.Opened and w.Flags.Effort == 3)
	assert(w.Holder.AbsoluteSize.X <= viewport.X and w.Holder.AbsoluteSize.Y <= viewport.Y)
	assert(w.Tabs[home.Index] == home and home.Window == w and home.ContentFrame.Visible)
	local chrome = w.Chrome
	local panel = chrome.Pages.Parent
	local divider = panel.Parent.Divider
	local rootFrame = panel.Parent.Parent.Parent
	assert(not rootFrame:FindFirstChild("Rim") and panel.BackgroundTransparency == 1)
	assert(chrome.Material.Parent == rootFrame and chrome.Material.ZIndex < rootFrame.Content.ZIndex)
	assert(chrome.Material.AbsoluteSize == rootFrame.AbsoluteSize)
	assert(rootFrame.BackgroundTransparency > 0 and chrome.Material.Visible)
	assert(not panel:FindFirstChildOfClass("UICorner") and not panel:FindFirstChild("Rim"))
	assert(
		panel.AbsolutePosition.Y == rootFrame.AbsolutePosition.Y and panel.AbsoluteSize.Y == rootFrame.AbsoluteSize.Y
	)
	assert(divider.AbsoluteSize.Y == rootFrame.AbsoluteSize.Y and divider.AbsoluteSize.X == 1)
	assert(panel.AbsolutePosition.X + panel.AbsoluteSize.X == rootFrame.AbsolutePosition.X + rootFrame.AbsoluteSize.X)
	assert(chrome.Heading.AbsolutePosition.Y == chrome.Bar.AbsolutePosition.Y)
	assert(chrome.Heading.AbsoluteSize.Y == chrome.Bar.AbsoluteSize.Y)
	sample.props.AbsoluteSize =
		V.new(home.Page.AbsoluteSize.X - 2 * home.Body.UIPadding.PaddingLeft.Offset, sample.Size.Y.Offset)
	sample:GetPropertyChangedSignal("AbsoluteSize"):fire()
	assert(chrome.Heading.Text == home.Title and not w.Flags.Missing)
	assert(chrome.Bar.WindowControls.Visible == not w.SidebarOnlyIcon)
	assert(chrome.Pages.AbsolutePosition.Y >= chrome.Heading.AbsolutePosition.Y + chrome.Heading.AbsoluteSize.Y)
	assert(M.Glass.Stats.Failed == 0, "A visible lens failed")
	local effort, bend, switch = w.AllElementsWithFlag.Effort, w.AllElementsWithFlag.Bend, w.AllElementsWithFlag.Optics
	-- Give the layout adapter explicit bounds for the native control test.
	local contentWidth = w.Size.X - w.SidebarWidth - 48
	local function place(control, parentSize)
		local bar = control.BarFrame
		local mount = bar.Refraction
		assert(mount.OpticalSurface and mount.ZIndex > bar.Background.ZIndex)
		if control ~= switch then
			assert(bar.Size.X.Offset > 1.5 * bar.Size.Y.Offset, "Expected an elongated resting handle")
			assert(bar.Background.BackgroundColor3.R < 0.6 and bar.Background.BackgroundTransparency == 0)
		end
		control.Control.props.AbsoluteSize = parentSize
		control.Control.props.AbsolutePosition = home.Page.AbsolutePosition
		-- Simulate the local scale used by the handle around its center.
		local function resize()
			bar.props.AbsoluteSize = V.new(bar.Size.X.Offset, bar.Size.Y.Offset) * bar.UIScale.Scale
			mount:GetPropertyChangedSignal("AbsoluteSize"):fire()
		end
		w.UI.s:on(bar:GetPropertyChangedSignal("Size"), resize)
		w.UI.s:on(bar.UIScale:GetPropertyChangedSignal("Scale"), resize)
		resize()
		mount:GetPropertyChangedSignal("AbsoluteSize"):fire()
	end
	place(effort, V.new(contentWidth, 34))
	place(bend, V.new(contentWidth, 34))
	place(switch, V.new(55, 24))
	local restWidth = effort.BarFrame.Size.X.Offset
	local quality = w.AllElementsWithFlag.Quality
	local area = quality.Control
	local track = area.Track
	local selection = track.Selection
	local uis = services.UserInputService
	local function pointAt(rail, ratio)
		return rail.AbsolutePosition + V.new(rail.AbsoluteSize.X * ratio, rail.AbsoluteSize.Y / 2)
	end
	local function fingerOn(rail, ratio)
		return { UserInputType = E.UserInputType.Touch, KeyCode = E.KeyCode.Unknown, Position = pointAt(rail, ratio) }
	end
	assert(selection.UICorner and area.UICorner and selection.UIBlur:IsA(mockBlur and "UIBlur" or "UIStroke"))
	assert(not selection.UIBlur.Enabled and not selection.OpticalSurface.Visible)
	assert(bend.ValueBox:IsA("TextBox") and bend.ValueBox.Visible)
	assert(effort.LineFrame.BarHolder.Bar == effort.BarFrame._Instance)
	assert(switch.Control.BarHolder.Bar == switch.BarFrame._Instance)
	step(120)
	if M.Creator.EditableSupported then
		assert(
			not switch.BarFrame.Refraction.OpticalSurface.Visible
				and not effort.BarFrame.Refraction.OpticalSurface.Visible,
			"Sliders must hide the optical pass at rest"
		)
	end
	if s[1] == 390 or s[1] == 1366 or s[1] == 320 or s[1] == 844 then
		snapshot(w, "workspace" .. s[1], background)
		if mode == "landscape" then
			-- Same window and value as the resting capture. Only pressure changes.
			local handle = bend.LineFrame.BarHolder
			local touch = fingerOn(handle, 1 / 3)
			local bar = bend.BarFrame
			bend.Control.InputBegan:fire(touch)
			step(120)
			assert(bend.Value == 1 and bar.Size.X.Offset > restWidth)
			assert(bar.Refraction.OpticalSurface.Visible == M.Creator.EditableSupported)
			snapshot(w, "slider844", background)
			uis.WindowFocusReleased:fire()
			step(60)
			assert(bar.Size.X.Offset == restWidth and not bar.Refraction.OpticalSurface.Visible)
			assert(bend.Value == 1 and bar.Background.BackgroundTransparency == 0)
		end
		if mode == "motion" or mode == "showcase" then
			local tile = sample["Move glass"]
			local input = {
				UserInputType = E.UserInputType.Touch,
				KeyCode = E.KeyCode.Unknown,
				Position = tile.AbsolutePosition + tile.AbsoluteSize / 2,
			}
			local center = input.Position
			local frames = {}
			w:SetGlass({ AdaptiveQuality = false, Quality = "Balanced" })
			tile.InputBegan:fire(input)
			for i = 0, 119 do
				local phase = math.pi * 2 * i / 120
				input.Position = center + V.new((mode == "showcase" and 174 or 90) * math.sin(phase), 0)
				services.UserInputService.InputChanged:fire(input)
				step(150)
				assert(tile.OpticalSurface.Visible)
				table.insert(frames, tree(tile))
			end
			services.UserInputService.InputEnded:fire(input)
			fs.writeFile(out .. "/motion.frames", serde.encode("json", frames))
			w:SetGlass({ AdaptiveQuality = true })
			print("Optical motion captured", s[1])
		end
		if mode == "controls" or mode == "showcase" then
			local finger = fingerOn(track, 0.5)
			local sliderRail = bend.LineFrame.BarHolder
			local dragSlider = fingerOn(sliderRail, 1 / 3)
			local frames = {}
			for i = 0, 119 do
				if i == 6 then
					area.InputBegan:fire(finger)
				end
				if i >= 20 and i <= 53 then
					local t = (i - 20) / 33
					finger.Position = pointAt(track, 0.5 - 0.34 * math.sin(t * math.pi * 1.5))
					uis.InputChanged:fire(finger)
				end
				if i == 61 then
					area.InputEnded:fire(finger)
					uis.InputEnded:fire(finger)
				end
				if i == 70 then
					bend.Control.InputBegan:fire(dragSlider)
				end
				if i >= 80 and i <= 107 then
					dragSlider.Position = pointAt(sliderRail, 1 / 3 + 0.5 * math.sin(math.pi * (i - 80) / 27))
					uis.InputChanged:fire(dragSlider)
				end
				if i == 109 then
					uis.InputEnded:fire(dragSlider)
				end
				step(2)
				table.insert(frames, { selection = tree(area), slider = tree(bend.Slot) })
			end
			fs.writeFile(out .. "/controls.frames", serde.encode("json", frames))
			assert(quality.Value == 3 and bend.Value == 1 and not selection.UIBlur.Enabled)
			quality:Set(2)
			step(100)
		end
		chat:Select()
		step(50)
		snapshot(w, "chat" .. s[1], background)
		style:Select()
		step(90)
		snapshot(w, "appearance" .. s[1], background)
		home:Select()
	end
	if s[1] == 1366 or s[1] == 390 then
		local tile = sample["Move glass"]
		local focus = tile.OpticalSurface
		local editable = M.Creator.EditableSupported
		step(210)
		local previous
		if editable then
			assert(focus.Visible and chrome.Material.OpticalSurface.Visible)
			previous = buffer.tostring(focus.ImageContent.Object.pixels)
		end
		local touch = {
			UserInputType = E.UserInputType.Touch,
			KeyCode = E.KeyCode.Unknown,
			Position = tile.AbsolutePosition + tile.AbsoluteSize / 2,
		}
		home.Body.ScrollingEnabled = true
		tile.InputBegan:fire(touch)
		touch.Position = touch.Position + V.new(72, 0)
		services.UserInputService.InputChanged:fire(touch)
		services.UserInputService.InputEnded:fire(touch)
		step(200)
		assert(tile.Position.X.Scale > 0.5 and home.Body.ScrollingEnabled)
		if editable then
			assert(previous ~= buffer.tostring(focus.ImageContent.Object.pixels), "No backdrop change")
		end
		w:SetGlass({ Enabled = false })
		assert(not focus.Visible and not switch.BarFrame.Refraction.OpticalSurface.Visible)
		w:SetGlass({ Enabled = true })
		chrome.Input.Text = "ppea"
		assert(style.HolderFrame.Visible and not chat.HolderFrame.Visible and not w.TabGroups.Examples.Header.Visible)
		chrome.Input.FocusLost:fire(true)
		assert(w.Selected == style and chrome.Heading.Text == style.Title and chrome.Input.Text == "")
		style:SetTitle("Options")
		assert(chrome.Heading.Text == "Options")
		style:SetTitle("Appearance")
		home.TabFrame.Activated:fire()
		assert(w.Selected == home)
		chrome.Bar.Sidebar.Activated:fire()
		if s[1] == 1366 then
			assert(w.SidebarOnlyIcon)
			chrome.Bar.Sidebar.Activated:fire()
			assert(not w.SidebarOnlyIcon)
			local controls = chrome.Bar.WindowControls
			controls.Zoom.Activated:fire()
			assert(w.Maximized)
			controls.Zoom.Activated:fire()
			assert(not w.Maximized)
			controls.Minimize.Activated:fire()
			assert(not w.Opened)
			w:Restore()
		else
			assert(w.FocusRoot)
			w:Dismiss()
		end
		assert(w.Opened)
	end
	-- A single fill follows the thumb, including interruptions, and never hides the rest of the rail.
	local function checkTrack(slider, ratio)
		local line = slider.LineFrame
		assert(
			line:IsA("Frame") and line.UICorner and line.Fill.UICorner and not line:FindFirstChildOfClass("CanvasGroup")
		)
		assert(line.BackgroundColor3.R < 0.4 and line.Fill.BackgroundColor3.R < 0.85)
		assert(line.Fill.Visible == (ratio > 0) and line.Fill.Size.X.Scale == slider.BarFrame.Position.X.Scale)
		assert(math.abs(slider.BarFrame.Position.X.Scale - ratio) < 0.0001)
		local endX = line.Fill.AbsolutePosition.X + line.Fill.AbsoluteSize.X
		local mid = slider.BarFrame.AbsolutePosition.X + slider.BarFrame.AbsoluteSize.X / 2
		assert(ratio == 0 and line.Fill.AbsoluteSize.X == 0 or math.abs(endX - mid) <= 1)
	end
	checkTrack(bend, 1 / 3)
	checkTrack(effort, 2 / 3)
	local press = fingerOn(track, 0.5)
	home.Body.ScrollingEnabled = true
	area.InputBegan:fire(press)
	step(130)
	assert(quality.Value == 2 and not home.Body.ScrollingEnabled, "Segment did not capture drag")
	assert(selection.Size.Y.Offset > 0 and selection.Size.X.Offset > 0, "Held segment did not expand")
	assert(selection.UIBlur.Enabled == mockBlur, "Segment backdrop blur")
	assert(selection.OpticalSurface.Visible == M.Creator.EditableSupported, "First segment texture on press")
	if not recording and (s[1] == 390 or s[1] == 1366) then
		snapshot(w, "hold" .. s[1], background)
	end
	local heldWidth = selection.Size.X.Offset
	press.Position = pointAt(track, 0.92)
	uis.InputChanged:fire(press)
	step(2)
	assert(quality.Value == 3 and selection.Size.X.Offset > heldWidth, "Segment did not stretch")
	uis.InputEnded:fire(press)
	step(60)
	assert(home.Body.ScrollingEnabled and selection.Size.Y.Offset == 0 and selection.Size.X.Offset == -2)
	assert(not selection.OpticalSurface.Visible and not selection.UIBlur.Enabled)
	assert(math.abs(selection.Position.X.Scale - 5 / 6) < 0.0001)
	press.Position = pointAt(track, 0.5)
	area.InputBegan:fire(press)
	step(6)
	uis.WindowFocusReleased:fire()
	step(60)
	assert(quality.Value == 2 and home.Body.ScrollingEnabled and selection.Size.Y.Offset == 0)
	if s[1] == 390 then
		-- A disabled control ignores the pointer. With reduced motion it only changes tint.
		quality:SetDisabled(true)
		area.InputBegan:fire(fingerOn(track, 0))
		step(5)
		assert(quality.Value == 2 and home.Body.ScrollingEnabled)
		quality:SetDisabled(false)
		w:SetReducedMotion(true)
		local mouse = fingerOn(track, 0.9)
		mouse.UserInputType = E.UserInputType.MouseButton1
		area.InputBegan:fire(mouse)
		assert(quality.Value == 3 and selection.Size.Y.Offset == 0)
		uis.InputChanged:fire({ UserInputType = E.UserInputType.MouseMovement, Position = pointAt(track, 0.5) })
		uis.InputEnded:fire(mouse)
		assert(quality.Value == 2 and not selection.UIBlur.Enabled)
		w:SetReducedMotion(false)
	end
	local function gesture(control, x1, x2)
		local uis = services.UserInputService
		local finger = {
			UserInputType = E.UserInputType.Touch,
			Position = home.Page.AbsolutePosition + V.new(x1, 14),
			KeyCode = E.KeyCode.Unknown,
		}
		control.Control.InputBegan:fire(finger)
		step(20)
		assert(control.BarFrame.UIScale.Scale > 1.1, "No lift on press")
		if control == effort then
			assert(control.BarFrame.UIBlur.Enabled == mockBlur)
			assert(control.BarFrame.Size.X.Offset > restWidth)
			step(90)
			assert(control.BarFrame.Refraction.OpticalSurface.Visible == M.Creator.EditableSupported)
			checkTrack(control, 0)
		end
		finger.Position = home.Page.AbsolutePosition + V.new(x2, 14)
		uis.InputChanged:fire(finger)
		step(25)
		uis.InputEnded:fire(finger)
		step(50)
		assert(math.abs(control.BarFrame.UIScale.Scale - 1) < 0.001)
		if control == effort then
			assert(control.BarFrame.Size.X.Offset == restWidth)
			assert(not control.BarFrame.Refraction.OpticalSurface.Visible)
			checkTrack(control, 1)
			assert(not control.BarFrame.UIBlur.Enabled)
		end
		assert(home.Body.ScrollingEnabled)
	end
	gesture(effort, 10, contentWidth)
	assert(w.Flags.Effort == 4 and services.GuiService.SelectedObject ~= effort.Control)
	services.GuiService.SelectedObject = effort.Control
	services.UserInputService.InputBegan:fire({ KeyCode = E.KeyCode.Left, UserInputType = E.UserInputType.Keyboard })
	assert(w.Flags.Effort == 3)
	gesture(switch, 38, 38)
	assert(not w.Flags.Optics and not switch.BarFrame.Refraction.OpticalSurface.Visible)
	gesture(switch, 16, 44)
	assert(w.Flags.Optics)
	local activeTouch = {
		UserInputType = E.UserInputType.Touch,
		Position = home.Page.AbsolutePosition + V.new(38, 14),
		KeyCode = E.KeyCode.Unknown,
	}
	switch.Control.InputBegan:fire(activeTouch)
	services.UserInputService.WindowFocusReleased:fire()
	step(60)
	assert(w.Flags.Optics and home.Body.ScrollingEnabled and math.abs(switch.BarFrame.UIScale.Scale - 1) < 0.001)
	bend.ValueBox.Text = "2.125"
	bend.ValueBox.FocusLost:fire(true)
	assert(math.abs(w.Flags.Bend - 2.15) < 0.001)
	w.Flags.Effort = 20
	task.wait()
	assert(w.Flags.Effort == 4)
	w.Flags.Effort = "Medium"
	task.wait()
	assert(w.Flags.Effort == 2)
	local old = home:Slider({ Title = "Legacy", Min = 0, Max = 10, Step = 1, Value = 4 })
	old:SetMax(8):Set(50)
	step(50)
	checkTrack(old, 1)
	old:Set(0, true)
	checkTrack(old, 0)
	old:Set(8, true)
	local progress = home:Progress({ Title = "Render", Min = 0, Max = 100, Value = 40 })
	progress:Set(100, true)
	assert(progress.Value == 100 and progress.Frame.Right.Slider.Line.Fill.Size.X.Scale == 1)
	progress:Set(0, true)
	assert(progress.Value == 0 and not progress.Frame.Right.Slider.Line.Fill.Visible)
	assert(old.Value == 8 and old.Min == 0)
	chat:Select()
	assert(w.Selected == chat and chat.Page.Visible and not home.Page.Visible)
	local msgs = {}
	for i = 1, 400 do
		msgs[i] = { Role = "system", Text = tostring(i) }
	end
	chat:SetHistory(msgs)
	assert(#chat.Body:GetChildren() < 55)
	chat:LoadEarlier()
	assert(#chat.Body:GetChildren() < 100)
	chat:Send("Hello")
	chat:Stop()
	w:SetTheme("HighContrast")
	assert(not chrome.Material.Visible and not w.Holder.Blur.UIBlur.Enabled)
	w:SetTheme("Obsidian")
	assert(chrome.Material.Visible and w.Holder.Blur.UIBlur.Enabled == mockBlur)
	local disposable = w:Tab({ Title = "Temporary", Group = "Tests" })
	local box = disposable:Textbox({ Title = "Short", MaxLength = 3, Flag = "Name" })
	box:Set("Mùa hè")
	assert(w.Flags.Name == "Mùa")
	local switch = disposable:Switch({ Title = "Toggle", Value = false })
	switch:Set(true)
	switch:Set(false)
	assert(switch.Value == false)
	local check = disposable:Checkbox({ Title = "Check" })
	check:Set(true)
	assert(check.Value == true)
	local legacy = disposable:Input({ Title = "Legacy input" })
	legacy:Set("Text")
	assert(legacy.Value == "Text")
	disposable:Destroy()
	assert(w.Tabs[disposable.Index] == nil and not w.AllElementsWithFlag.Name)
	w:Close()
	w:Open()
	w:SkipIntro()
	w:Maximize(true):Restore()
	local origin = w.Holder.Position
	w:ReplayIntro()
	assert(w.Holder.UIScale.Scale < 1)
	step(4)
	w:SkipIntro()
	assert(w.Holder.Position == origin and w.Holder.UIScale.Scale == 1)
	if w.Size.X >= M.Tokens.Chrome.MinSplit then
		local expanded = chrome.Bar.Parent.Size.X.Offset
		w:Collapse(true)
		step(4)
		assert(chrome.Bar.Parent.Size.X.Offset < expanded and chrome.Bar.Parent.Size.X.Offset > w.SidebarWidth)
		w:Collapse(false)
		step(60)
		assert(chrome.Bar.Parent.Size.X.Offset == expanded)
	end
	home:Select()
	step(3)
	assert(home.ContentFrame.Position.Y.Offset ~= 0)
	chat:Select()
	step(50)
	assert(chat.ContentFrame.Position.Y.Offset == 0 and chrome.Heading.TextTransparency == 0)
	w:SetReducedMotion(true)
	home:Select()
	assert(home.ContentFrame.Position.Y.Offset == 0 and chrome.Heading.TextTransparency == 0)
	chrome.Bar.WindowControls.Close.Activated:fire()
	task.wait(0.02)
	step(120)
	assert(w.UI.s.dead and #M.Windows == 0 and M.Glass.Stats.Active == 0)
	assert(not next(M.Motion.active) and not next(M.Motion.frames))
	print("Native WindUI OK", s[1], s[2])
end
if mode ~= "bench" and mode ~= "baseline" then
	local simple = M:Window({ Intro = false })
	local page = simple:Tab({ Title = "Default" })
	simple:Open()
	step(220)
	if M.Creator.EditableSupported then
		for _ = 1, 100 do
			if simple.Chrome.Material.OpticalSurface.Visible then
				break
			end
			step(20)
		end
	end
	local material = simple.Chrome.Material
	if M.Creator.EditableSupported then
		assert(material.Fold.Visible and material.OpticalSurface.Visible)
		simple:SetGlass({ Enabled = false })
		assert(not material.Fold.Visible and not material.OpticalSurface.Visible)
		assert(not material.Visible and material.Parent.BackgroundTransparency == 0)
		simple:SetGlass({ Enabled = true })
		assert(material.Fold.Visible)
	end
	assert(simple.Selected == page and simple.Chrome.Title.Text == "WindUI")
	simple:OpenSettings()
	assert(simple.ShowingSomething and next(simple.ActiveDialogs))
	for _, dialog in pairs(simple.ActiveDialogs) do
		assert(
			dialog.HolderFrame.AbsoluteSize.X <= simple.Size.X and dialog.HolderFrame.AbsoluteSize.Y <= simple.Size.Y
		)
		dialog:Close()
	end
	step(45)
	simple:Destroy()
	step(60)
	assert(M.Glass.Stats.Failed == 0 and M.Glass.Stats.Active == 0)
end
assert(fields.snap(4.2, 1, 5, 0.5) == 4 and fields.snap(9, 1, 5, 1) == 5)
assert(fields.limit("á😄b", 2) == "á😄")
local v, x = 0, 0
for i = 1, 90 do
	x, v = M.Motion.solve(x, v, 1, 1 / 60, {})
end
assert(math.abs(x - 1) < 0.0001)
services.AssetService.fail = false
-- Separate kernel timings exclude mock GUI construction and engine texture upload.
local optics = env.require(root.modules.refraction)
local host = new("Frame")
host.Size = U.fromOffset(112, 48)
local layer = new("Frame")
layer.Size = U.fromOffset(64, 50)
layer.BackgroundColor3 = r.Color3.fromHex("ff4444")
local opts = {
	Radius = 15,
	Thickness = 12,
	Bezel = 10,
	Blur = 2,
	Specular = 0.3,
	Reflection = 0.4,
	Dispersion = 0.04,
	TintAlpha = 0.2,
	CacheScene = false,
	MinSize = 4,
}
local bench = new("ScreenGui")
bench.Enabled = true
host.Parent = bench
layer.Parent = bench
for _, scale in ipairs({ 0.5, 1, 1.5 }) do
	opts.Scale = scale
	opts.FrostMip = if mode == "baseline" then nil else "Fast"
	layer.Position = U.new()
	local image = optics.Render(host, { layer }, opts)
	local px = image.pixels
	local costs = {}
	for i = 1, 12 do
		layer.Position = U.fromOffset(i * 3, 0)
		local start = os.clock()
		image = optics.Render(host, { layer }, opts, image)
		table.insert(costs, 1000 * (os.clock() - start))
	end
	assert(buffer.tostring(px) ~= buffer.tostring(image.pixels))
	table.sort(costs)
	print(
		"Kernel",
		image.Size,
		scale,
		"median ms",
		string.format("%.3f", (costs[6] + costs[7]) / 2),
		"max",
		string.format("%.3f", costs[12])
	)
	image:Destroy()
end
-- Changing lens parameters must invalidate the geometry cache, including
-- concave displacement. Use a sharp edge as a reproducible sample.
layer.Position = U.fromOffset(6, 0)
opts.Scale, opts.Blur, opts.Dispersion, opts.Specular, opts.Reflection = 1, 0, 0, 0, 0
local function opticalSignature(ior, curvature)
	opts.IOR, opts.Curvature = ior, curvature
	local image = optics.Render(host, { layer }, opts)
	local data = buffer.tostring(image.pixels)
	image:Destroy()
	return data
end
local flat = opticalSignature(1, 1)
local convex = opticalSignature(1.48, 1)
local concave = opticalSignature(1.48, -1)
assert(flat ~= convex and convex ~= concave and flat == opticalSignature(1.48, 0))
print("Optical map and curvature OK")
host.BackgroundColor3 = layer.BackgroundColor3
services.AssetService.fail = true
local before = count
local lens = M.Glass.bind(host, { layer })
step(160)
assert(lens.failed and not lens.image.Visible)
services.AssetService.fail = false
lens:SetOptions({ Quality = "Ultra" })
step(450)
assert(lens.image.Visible)
lens:Destroy()
step(2)
assert(count == before)
assert(not next(callbacks))
print("Allocation fallback and recovery OK")
