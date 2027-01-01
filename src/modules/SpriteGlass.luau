-- Geometry and image rectangles are shared with tools/glass/render.mts.
-- Only known opaque photo sources may use the baked displacement map.
local Sprites = {}
local photos = setmetatable({}, { __mode = "k" })
local uris = {}
local V = Vector2.new
local function asset(name)
	if type(getcustomasset) ~= "function" then
		return nil
	end
	if uris[name] ~= nil then
		return uris[name] or nil
	end
	local path = "WindUI/" .. name .. ".png"
	if type(isfile) == "function" and not isfile(path) then
		return nil
	end
	local ok, uri = pcall(getcustomasset, path)
	uris[name] = ok and type(uri) == "string" and uri ~= "" and uri or false
	return uris[name] or nil
end

function Sprites.light(index)
	local uri = asset("WindowControls")
	if uri then
		return uri, V((index - 1) * 96, 0), V(96, 96)
	end
end
function Sprites.photo(photo, name)
	local sample = name == "Satin"
	local uri = asset(sample and "Satin" or "Desktop")
	if not uri or not asset(sample and "GlassReflection" or "Veil") then
		return false
	end
	photo.Image = uri
	photos[photo] = name
	return true
end
local function layer(parent, name, z, kind)
	local frame = Instance.new(kind or "ImageLabel")
	frame.Name = name
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.ZIndex = z
	frame.Parent = parent
	return frame
end
local function round(frame, r)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, r)
	corner.Parent = frame
end
local function slice(image, radius, uri)
	image.Image = uri
	image.ScaleType = Enum.ScaleType.Slice
	image.SliceCenter = Rect.new(88, 88, 296, 296)
	image.SliceScale = radius / 72
end
local function tile(image, i)
	image.ImageRectOffset = V((i % 6) * 168 + 2, math.floor(i / 6) * 168 + 2)
end
local function sample(g, photo)
	local image = g.image
	local blend = layer(image, "NextSample", 1)
	-- Beyond nominal strength increase optical convergence in the centre.
	-- The perimeter retains the full-resolution caustic from the sheet.
	local centre = layer(image, "Convergence", 2)
	centre.Image = photo.Image
	round(centre, 22)
	local tint = layer(image, "GlassTint", 3, "Frame")
	round(tint, g.options.Radius or 22)
	local last
	image.ImageRectSize = V(164, 164)
	blend.ImageRectSize = image.ImageRectSize
	return function(o)
		local host = g.host
		if not o.Enabled then
			return
		end
		local wide = host.Size.X.Offset <= 44
		local key = "Glass" .. o.Mode .. (wide and "Wide" or "")
		if last ~= key then
			local uri = asset(key) or asset("GlassReflection")
			image.Image = uri
			blend.Image = uri
			tint.UICorner.CornerRadius = UDim.new(0, o.Radius or 22)
			centre.UICorner.CornerRadius = tint.UICorner.CornerRadius
			last = key
		end
		local size = math.max(1, photo.AbsoluteSize.X)
		local scale = host.AbsoluteSize.X / math.max(1, host.Size.X.Offset)
		local edge = math.min(0.49, (host.AbsoluteSize.X * 0.5 + 8 * scale) / size)
		local x = math.clamp((host.Position.X.Scale - edge) / (1 - 2 * edge), 0, 1)
		local f = x * 34
		if o.Quality == "Performance" then
			f = math.round(f)
		end
		local i = math.floor(f)
		tile(image, i)
		tile(blend, math.min(34, i + 1))
		local visibility = math.clamp(o.RefractionIntensity, 0, 1)
		image.ImageTransparency = 1 - visibility
		blend.Visible = visibility > 0
		blend.ImageTransparency = 1 - (f - i) * visibility
		local power = math.clamp(o.RefractionIntensity - 1, 0, 2)
		centre.Visible = power > 0
		if power > 0 then
			local optical = host.AbsoluteSize.X / (1 + power * 0.34)
			local w = math.clamp(math.round(optical * 960 / size), 1, 960)
			local h = math.clamp(math.round(optical * 194 / math.max(1, photo.AbsoluteSize.Y)), 1, 194)
			centre.ImageRectSize = V(w, h)
			centre.ImageRectOffset = V(
				math.clamp(math.round(host.Position.X.Scale * 960 - w * 0.5), 0, 960 - w),
				math.floor((194 - h) * 0.5)
			)
			centre.ImageTransparency = 1 - 0.21 * power
		end
		tint.BackgroundColor3 = o.SurfaceTint or Color3.fromRGB(11, 12, 15)
		tint.BackgroundTransparency = 1 - math.clamp((o.SurfaceTint and 0.26 or 0) + o.FrostIntensity * 0.12, 0, 0.65)
	end
end
local function window(g, photo, radius)
	local host, image = g.host, g.image
	local soft = layer(image, "Diffusion", 1)
	soft.Image = asset("Veil")
	image.Image = photo.Image
	round(soft, radius)
	local tint = layer(image, "GlassTint", 2, "Frame")
	round(tint, radius)
	local rim = layer(host, "ReturnLight", 3)
	slice(rim, radius, asset("ReturnLight"))
	g.scope:own(function()
		rim:Destroy()
	end)
	-- The compositor tracks the desktop beneath the window. Offset and size
	-- are in source texels, so a drag never rebuilds or uploads the texture.
	return function(o)
		rim.Visible = o.Enabled
		if not o.Enabled then
			return
		end
		local p = host.AbsolutePosition - photo.AbsolutePosition
		local size, bounds = host.AbsoluteSize, photo.AbsoluteSize
		local function axis(origin, span, total, res)
			local ratio = res / math.max(1, total)
			local length = math.clamp(math.round(span * ratio), 1, res)
			local shift = math.round(origin * ratio)
			local inset = math.clamp(math.round(o.RefractionIntensity * ratio * 2), 0, math.floor((length - 1) / 2))
			return math.clamp(shift, 0, res - length) + inset, length - 2 * inset
		end
		local x, w = axis(p.X, size.X, bounds.X, 1024)
		local y, h = axis(p.Y, size.Y, bounds.Y, 640)
		image.ImageRectOffset = V(x, y)
		image.ImageRectSize = V(w, h)
		soft.ImageRectOffset = image.ImageRectOffset
		soft.ImageRectSize = image.ImageRectSize
		soft.ImageTransparency = 1 - math.clamp(o.FrostIntensity + o.Roughness * 0.6, 0, 1)
		tint.BackgroundColor3 = o.SurfaceTint or host.BackgroundColor3
		tint.BackgroundTransparency = 1 - math.clamp(o.BackgroundOpacity, 0, 1)
		rim.ImageTransparency = 1 - math.clamp(0.18 + o.ReflectionIntensity * 0.48 + o.EdgeHighlight * 0.42, 0, 1)
	end
end
local rows = { Normal = 0, Reflection = 1, Oil = 2, Morph = 3 }
function Sprites.attach(g, opts)
	if not opts or type(getcustomasset) ~= "function" then
		return nil
	end
	local photo = g.layers[1]
	local name = photos[photo]
	if #g.layers == 1 and name == "Satin" and opts.StaticPhoto then
		return sample(g, photo)
	elseif #g.layers == 1 and (name == "Desktop" or name == "Fold") and opts.WindowSurface and asset("ReturnLight") then
		return window(g, photo, opts.Radius or 18)
	elseif opts.Capsule and asset("Contact") then
		g.image.Image = asset("Contact")
		g.image.ImageRectSize = V(248, 124)
		return function(o)
			local tilt = math.clamp(
				g.light + ((g.host.Parent and g.host.Parent.Position.X.Scale or 0.5) - 0.5) * 0.55,
				-0.5,
				0.5
			)
			local i = math.round((tilt + 0.5) * 7)
			g.image.ImageRectOffset = V((i % 4) * 252 + 2, (2 * rows[o.Mode] + math.floor(i / 4)) * 128 + 2)
		end
	elseif opts.HeldOnly and asset("ReturnLight") then
		slice(g.image, opts.Radius or 7, asset("ReturnLight"))
		return function() end
	end
end
return Sprites
