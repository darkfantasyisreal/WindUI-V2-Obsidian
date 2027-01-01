local Optics = require(script.Parent.refraction)
local Motion = require(script.Parent.Motion)
local Scope = require(script.Parent.Scope)
local Sprites = require(script.Parent.SpriteGlass)
local T = require(script.Parent.Tokens)
local Glass = { Stats = { Rendered = 0, Failed = 0, LastMs = 0, Active = 0 } }
Glass.satin = require(script.Parent.Satin)
export type Options = {
	ImageRefresh: number?,
	Enabled: boolean?,
	Quality: ("Performance" | "Balanced" | "HD" | "Ultra")?,
	Mode: ("Normal" | "Reflection" | "Oil" | "Morph")?,
	StaticPhoto: boolean?,
	IOR: number?,
	Curvature: number?,
	Roughness: number?,
	BlurRadius: number?,
	EdgeResponse: number?,
	GlassThickness: number?,
	RefractionIntensity: number?,
	DispersionIntensity: number?,
	FrostIntensity: number?,
	SurfaceTint: Color3?,
	EdgeHighlight: number?,
	ReflectionIntensity: number?,
	BackgroundOpacity: number?,
	UpdateRate: number?,
	AdaptiveQuality: boolean?,
	Radius: number?,
	Capsule: boolean?,
	Continuous: boolean?,
}
-- Presets only own the material. User refraction, tint and quality survive changes.
local materials = {
	Normal = T.Glass,
	Reflection = {
		IOR = 1.55,
		Curvature = 1.1,
		Roughness = 0.04,
		GlassThickness = 12,
		DispersionIntensity = 0.022,
		FrostIntensity = 0.03,
		EdgeHighlight = 0.74,
		ReflectionIntensity = 0.79,
		BackgroundOpacity = 0.23,
	},
	Oil = {
		IOR = 1.46,
		Curvature = 1.32,
		Roughness = 0.075,
		GlassThickness = 15,
		DispersionIntensity = 0.13,
		FrostIntensity = 0.10,
		EdgeHighlight = 0.53,
		ReflectionIntensity = 0.56,
		BackgroundOpacity = 0.27,
	},
	Morph = {
		IOR = 1.35,
		Curvature = -0.78,
		Roughness = 0.32,
		GlassThickness = 17,
		DispersionIntensity = 0.045,
		FrostIntensity = 0.55,
		EdgeHighlight = 0.44,
		ReflectionIntensity = 0.22,
		BackgroundOpacity = 0.4,
	},
}
function Glass.configure(state, patch)
	if patch.Mode then
		local material = assert(materials[patch.Mode], "Invalid glass mode")
		for key in pairs(materials.Reflection) do
			state[key] = material[key]
		end
	end
	for key, value in pairs(patch) do
		state[key] = value
	end
end

local levels = { Performance = 1, Balanced = 2, HD = 3, Ultra = 4 }
-- Long edge, sampling scale, refresh cap, area budget, CPU slice in seconds.
local profiles = {
	{ 128, 0.5, 12, 2500, 0.002 },
	{ 288, 1, 30, 14000, 0.0035 },
	{ 576, 1.5, 45, 72000, 0.004 },
	{ 1024, 2, 60, 160000, 0.005 },
}
local queue = {}
-- Show a newly pressed lens before continuing a large background pass.
-- After its first texture, it returns to the normal round-robin schedule.
local function enqueue(g)
	g.queued = true
	if g.options.HeldOnly and g.held and not g.target and g.nextTime <= Motion.clock then
		table.insert(queue, 1, g)
	else
		table.insert(queue, g)
	end
end
local stop
local function visible(frame)
	local node = frame
	local p, s = frame.AbsolutePosition, frame.AbsoluteSize
	if s.X < 2 or s.Y < 2 then
		return false
	end
	while node do
		if node:IsA("ScreenGui") then
			return node.Enabled
		end
		if node:IsA("GuiObject") then
			if not node.Visible then
				return false
			end
			if node.ClipsDescendants then
				local a, b = node.AbsolutePosition, node.AbsoluteSize
				if p.X + s.X <= a.X or p.Y + s.Y <= a.Y or p.X >= a.X + b.X or p.Y >= a.Y + b.Y then
					return false
				end
			end
		end
		node = node.Parent
	end
	return false
end
local function render(g, dt)
	local o = g.options
	local quality = g.level
	local requested = levels[o.Quality]
	-- Render a coarser frame while moving. Always resolve the requested level at rest.
	if o.AdaptiveQuality and not o.Continuous and not o.HeldOnly and Motion.clock - g.changedAt >= 0.14 then
		quality = requested
	end
	local profile = profiles[quality]
	local color = o.SurfaceTint or g.host.BackgroundColor3
	local opacity = math.clamp(o.BackgroundOpacity, 0, 1)
	for _, layer in ipairs(g.layers) do
		if layer.Visible and layer.BackgroundTransparency < 0.8 then
			local c = layer.BackgroundColor3
			if math.abs((c.R - color.R) * 0.21 + (c.G - color.G) * 0.72 + (c.B - color.B) * 0.07) > 0.42 then
				opacity = math.max(opacity, 0.67)
			end
		end
	end
	local last, used = os.clock(), 0
	local budget = profile[5]
	local function checkpoint()
		local elapsed = os.clock() - last
		if elapsed >= budget then
			used += elapsed
			coroutine.yield()
			last = os.clock()
		end
	end
	local size = g.host.AbsoluteSize
	local pos = g.host.AbsolutePosition
	local pressure = g.pressure or 0
	local radius = o.Capsule and math.min(size.X, size.Y) * 0.5 or o.Radius or T.Radius.Button
	local roughness = math.clamp(o.Roughness, 0, 1)
	local blur = o.BlurRadius or math.clamp(o.FrostIntensity, 0, 1) * (quality == 1 and 2 or 8)
	local target = Optics.Render(g.host, g.layers, {
		Scale = o.HeldOnly and math.min(1, profile[2]) or profile[2],
		Checkpoint = checkpoint,
		StaticPhoto = o.StaticPhoto,
		Oil = o.Mode == "Oil",
		FrostMip = (quality >= 3 or (quality == 2 and not o.Capsule and not o.HeldOnly)) and "Fine" or "Fast",
		MinSize = o.Capsule and ({ 24, 40, 54, 64 })[quality] or 16,
		MaxSize = math.min(
			o.HeldOnly and math.min(profile[1], 128) or profile[1],
			math.sqrt(profile[4] * math.max(size.X, size.Y) / math.max(1, math.min(size.X, size.Y)))
		),
		Radius = radius,
		Bezel = math.clamp(math.min(size.X, size.Y) * 0.32, 2, 18),
		IOR = math.clamp(o.IOR, 1, 2.5),
		Curvature = math.clamp(o.Curvature, -2, 2),
		EdgeResponse = math.clamp(o.EdgeResponse, 0.25, 3),
		Roughness = roughness,
		Thickness = math.clamp(o.GlassThickness * (1 + 0.2 * pressure), 0, 40),
		Capsule = o.Capsule,
		Strength = math.clamp(o.RefractionIntensity, 0, 3),
		Dispersion = quality == 1 and 0 or math.clamp(o.DispersionIntensity, 0, 0.25),
		Blur = math.clamp(blur + roughness * roughness * 5, 0, 24),
		Specular = math.clamp(o.EdgeHighlight, 0, 1),
		Reflection = math.clamp(o.ReflectionIntensity, 0, 1),
		SpecularAngle = -0.9 + 0.4 * math.sin((pos.X + pos.Y) / 220) + g.light,
		Tint = color,
		TintAlpha = opacity * (1 - 0.3 * pressure),
		Saturation = 1.04,
		CacheScene = false,
		ImageRefresh = o.ImageRefresh or 0,
	}, g.target)
	if not target then
		error("EditableImage unavailable")
	end
	if target ~= g.target then
		local firstFrame = not g.target
		g.target = target
		g.image.ImageContent = Content.fromObject(target)
		if o.HeldOnly then
			-- Match the current gesture when a new texture arrives after a resize.
			g.image.ImageTransparency = o.Capsule and 1 - (o.HeldOpacity or T.Slider.Opacity) * (g.pressure or 0)
				or 0.22
		elseif o.Capsule then
			-- Resizing during a grab must not restart the texture fade every frame.
			g.image.ImageTransparency = 0.28 * (1 - (g.pressure or 0))
		elseif firstFrame then
			-- Preserve the reveal when an existing window changes resolution.
			g.image.ImageTransparency = 1
			Motion.to(g.scope, "reveal", 0, 1, function(x)
				g.image.ImageTransparency = 1 - math.clamp(x, 0, 1)
			end, T.Motion.Quick)
		end
	end
	g.image.Visible = true
	local cost = used + os.clock() - last
	Glass.Stats.LastMs = cost * 1000
	Glass.Stats.Rendered += 1
	if o.AdaptiveQuality then
		if quality < requested and not o.Continuous and not o.HeldOnly then
			g.dirty = true
		end
		if cost > 0.008 or dt > 0.038 then
			g.level = math.max(requested >= 3 and not o.WindowSurface and 2 or 1, g.level - 1)
			g.stable = 0
		elseif cost < 0.003 and dt < 0.022 then
			g.stable += 1
			if g.stable > 50 then
				g.level = math.min(levels[o.Quality], g.level + 1)
				g.stable = 0
			end
		end
	end
	g.nextTime = Motion.clock
		+ math.max(1 / math.clamp(o.UpdateRate, 1, profile[3]), o.AdaptiveQuality and math.min(cost * 3, 0.3) or 0)
end
local function pump(dt)
	for _ = 1, #queue do
		local g = table.remove(queue, 1)
		g.queued = false
		if g.scope.dead or not g.options.Enabled or not visible(g.host) then
			if g.worker then
				coroutine.close(g.worker)
				g.worker = nil
			end
			continue
		end
		if Motion.clock < g.nextTime then
			g:Invalidate(true)
			continue
		end
		local worker = g.worker or coroutine.create(render)
		g.worker = worker
		local ok, err = coroutine.resume(worker, g, dt)
		if ok and coroutine.status(worker) == "suspended" then
			enqueue(g)
			break
		end
		g.worker = nil
		if not ok then
			g.image.Visible = false
			g.failed = true
			Glass.Stats.Failed += 1
			if Glass.Stats.Failed == 1 then
				warn("Matrix glass fallback", err)
			end
		elseif g.options.Continuous or g.dirty then
			g.dirty = false
			g:Invalidate(true)
		end
		break
	end
	if #queue == 0 then
		stop()
		stop = nil
	end
end
function Glass.bind(host: GuiObject, layers: { GuiObject }, options: Options?)
	local scope = Scope.new()
	local image = Instance.new("ImageLabel")
	image.Name = "OpticalSurface"
	image.BackgroundTransparency = 1
	image.Size = UDim2.fromScale(1, 1)
	image.Visible = false
	image.ZIndex = 0
	image.Parent = host
	local g = {
		scope = scope,
		image = image,
		host = host,
		layers = layers,
		options = table.clone(T.Glass),
		stable = 0,
		nextTime = 0,
		light = 0,
	}
	g.sprite = Sprites.attach(g, options)
	Glass.Stats.Active += 1
	function g:Invalidate(internal)
		if scope.dead then
			return
		end
		if self.sprite then
			self.image.Visible = self.options.Enabled
			self.sprite(self.options)
			return
		end
		if not internal then
			self.changedAt = Motion.clock
		end
		if self.worker then
			self.dirty = true
			return
		end
		if self.queued or scope.dead or self.failed or not self.options.Enabled then
			return
		end
		enqueue(self)
		if not stop then
			stop = Motion.watch(pump)
		end
	end
	function g:SetOptions(patch)
		Glass.configure(self.options, patch)
		self.level = assert(levels[self.options.Quality], "Invalid glass quality")
		self.failed = false
		if self.sprite then
			self:Invalidate()
			return
		end
		if not self.options.Enabled then
			if self.worker then
				coroutine.close(self.worker)
				self.worker = nil
			end
			self.nextTime = 0
			self.dirty = false
			Motion.cancel(scope, "reveal")
			image.Visible = false
			if self.target then
				self.target:Destroy()
				self.target = nil
			end
		else
			self:Invalidate()
		end
	end
	function g:Destroy()
		scope:destroy()
	end
	scope:own(function()
		if g.worker then
			coroutine.close(g.worker)
			g.worker = nil
		end
		local i = table.find(queue, g)
		if i then
			table.remove(queue, i)
		end
		if g.target then
			g.target:Destroy()
		end
		image:Destroy()
		Glass.Stats.Active -= 1
	end)
	scope:on(host.Destroying, function()
		g:Destroy()
	end)
	local function dirty()
		g:Invalidate()
	end
	-- Sprites never read pixels. Only track geometry that affects their crop.
	-- A moving window otherwise wakes every hidden control on each frame.
	if g.sprite then
		if options.WindowSurface then
			for _, obj in ipairs({ host, layers[1] }) do
				scope:on(obj:GetPropertyChangedSignal("AbsoluteSize"), dirty)
				scope:on(obj:GetPropertyChangedSignal("AbsolutePosition"), dirty)
			end
		elseif options.StaticPhoto then
			scope:on(host:GetPropertyChangedSignal("Position"), dirty)
			scope:on(host:GetPropertyChangedSignal("AbsoluteSize"), dirty)
			scope:on(layers[1]:GetPropertyChangedSignal("AbsoluteSize"), dirty)
		end
		g:SetOptions(options)
		return g
	end
	local node = host
	while node do
		if node:IsA("GuiObject") then
			scope:on(node:GetPropertyChangedSignal("Visible"), dirty)
		elseif node:IsA("ScreenGui") then
			scope:on(node:GetPropertyChangedSignal("Enabled"), dirty)
		end
		node = node.Parent
	end
	local function watch(layer)
		for _, key in ipairs({
			"AbsoluteSize",
			"AbsolutePosition",
			"BackgroundColor3",
			"BackgroundTransparency",
			"Visible",
		}) do
			scope:on(layer:GetPropertyChangedSignal(key), dirty)
		end
		if layer:IsA("ImageLabel") or layer:IsA("ImageButton") then
			for _, key in ipairs({
				"ImageColor3",
				"ImageContent",
				"ImageTransparency",
				"ScaleType",
				"SliceCenter",
				"SliceScale",
			}) do
				scope:on(layer:GetPropertyChangedSignal(key), dirty)
			end
		end
	end
	watch(host)
	for _, layer in ipairs(layers) do
		watch(layer)
	end
	scope:on(host.InputChanged, function(input)
		if not g.sprite and input.UserInputType == Enum.UserInputType.MouseMovement then
			g.light = math.clamp((input.Position.X - host.AbsolutePosition.X) / math.max(1, host.AbsoluteSize.X), 0, 1)
				- 0.5
			dirty()
		end
	end)
	g:SetOptions(options or {})
	return g
end
return Glass
