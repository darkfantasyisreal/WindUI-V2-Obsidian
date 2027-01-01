local fs = require("@lune/fs")
local r = require("@lune/roblox")
local luau = require("@lune/luau")
local place = r.deserializePlace(fs.readFile("dist/MatrixShowcase.rbxl"))
local storage = place:GetService("ReplicatedStorage")
local model = r.deserializeModel(fs.readFile("dist/WindUI.rbxm"))[1]
assert(model.Name == "WindUI" and model:IsA("ModuleScript"))
assert(not model:FindFirstChild("matrix"))
assert(model.Source:find("require(script.components.ui.Window):New", 1, true))
assert(storage.V2Sliders.Source == fs.readFile("examples/V2Sliders.luau"))
assert(storage.Showcase.Source == fs.readFile("examples/Showcase.luau"))
assert(place:GetService("StarterPlayer").StarterPlayerScripts.Matrix.Source == fs.readFile("examples/Boot.client.luau"))
local n = 0
for _, item in ipairs(place:GetDescendants()) do
	if item:IsA("LuaSourceContainer") then
		luau.compile(item.Source)
		n += 1
	end
end
local verified = 0
local function verify(path, a, b)
	for _, file in ipairs(fs.readDir(path)) do
		local f = path .. "/" .. file
		if file == "Icons" then
			continue
		end
		if fs.isDir(f) then
			verify(f, a[file], b[file])
		elseif file:match("%.luau$") then
			local name = file:sub(1, -6)
			local x, y = a, b
			if name ~= "init" then
				x, y = a[name], b[name]
			end
			assert(x.Source == fs.readFile(f) and x.Source == y.Source, f)
			verified += 1
		end
	end
end
verify("src", model, storage.WindUI)
local bundled = fs.readFile("dist/main.luau")
assert(bundled:find("EffortSlider") and bundled:find("OpticalSurface") and bundled:find("Chatbox"))
luau.compile(bundled)
print("Artifacts OK", n, "scripts", verified, "matched source files", #bundled, "bundle bytes")
