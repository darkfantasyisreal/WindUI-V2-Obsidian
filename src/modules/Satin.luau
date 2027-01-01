-- Procedural source for the navigation glass and the showcase.
-- Only the showcase owns a full screen background.
local Sprites = require(script.Parent.SpriteGlass)
return function(parent, size, name, width, height)
	width = math.clamp(math.round(width), 2, 1024)
	height = math.clamp(math.round(height), 2, 1024)
	local photo = Instance.new("ImageLabel")
	photo.Name = name
	photo.Size = size
	photo.ImageColor3 = Color3.new(1, 1, 1)
	photo.BackgroundColor3 = Color3.fromHex("18191e")
	photo.BorderSizePixel = 0
	photo.Parent = parent
	if Sprites.photo(photo, name) then
		return photo
	end
	local ok, image = pcall(function()
		return game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(width, height) })
	end)
	if not ok or not image then
		photo.BackgroundColor3 = Color3.fromHex("525358")
		local light = Instance.new("UIGradient")
		light.Rotation = 34
		light.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("17181c")),
			ColorSequenceKeypoint.new(0.39, Color3.fromHex("575960")),
			ColorSequenceKeypoint.new(0.61, Color3.fromHex("dedee4")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("0e0f12")),
		})
		light.Parent = photo
		return photo
	end
	local data = buffer.create(width * height * 4)
	local feather = math.max(0.003, 0.8 / height)
	local sample = name == "Satin"
	local exp, sin, cos = math.exp, math.sin, math.cos
	local deadline = os.clock() + 0.006
	for i = 0, width - 1 do
		if width * height > 32768 and os.clock() > deadline then
			task.wait()
			deadline = os.clock() + 0.006
		end
		local x = i / (width - 1)
		local ridge = sample and 0.5 + 0.27 * sin(x * 6.7 - 0.25) or 0.15 + 0.73 * x + 0.27 * sin(6.8 * x + 0.25)
		local fold = sample and 0.52 + 0.32 * sin(x * 7.6 + 1.6) or 0.88 - 0.71 * x + 0.21 * cos(6 * x - 0.9)
		local sweep = sample and 0.57 - 0.24 * sin(x * 5.8 + 1.2) or 0.98 - 0.45 * x + 0.14 * sin(8.6 * x - 0.5)
		local sheen = 0.48 + 0.52 * cos(x * 8.5 - 0.3) ^ 2
		for j = 0, height - 1 do
			local y = j / (height - 1)
			local a, b, c = y - ridge, y - fold, y - sweep
			local grain = (i * 137 + j * 257 + i * j * 23) % 97 / 32 - 1.5
			local l = 6 + 12 * (1 - y) + 6 * sin(4 * x - 2 * y)
			-- Blend across roughly one source pixel rather than rounding a fold to a row.
			local u = math.clamp(0.5 + a / (2 * feather), 0, 1)
			local v = math.clamp(0.5 + b / (2 * feather), 0, 1)
			local w = math.clamp(0.5 + c / (2 * feather), 0, 1)
			l += sheen * (146 - 119 * u) * exp(-math.abs(a) * 12)
			l += 53 * exp(-math.abs(a) * 112)
			l = l * (1 - 0.81 * v) + v * (8 + 32 * exp(-10 * math.abs(b)))
			l += sheen * (1 - v) * 122 * exp(-11 * math.abs(b)) + 63 * exp(-math.abs(b) * 145)
			l = l * (1 - 0.74 * w) + w * (4 + 112 * sheen * exp(-12 * math.abs(c)))
			l += 83 * exp(-math.abs(c) * 115)
			local value = math.clamp(math.floor(l + grain), 5, 244)
			local cool = math.floor(math.min(11, value * 0.12))
			buffer.writeu32(
				data,
				(j * width + i) * 4,
				0xff000000 + (value + cool) * 65536 + (value + math.floor(cool / 3)) * 256 + value
			)
		end
	end
	image:WritePixelsBuffer(Vector2.zero, image.Size, data)
	photo.ImageContent = Content.fromObject(image)
	photo.Destroying:Connect(function()
		image:Destroy()
	end)
	return photo
end
