local storage = game:GetService("ReplicatedStorage")
local WindUI = require(storage:WaitForChild("WindUI"))
local window = require(storage:WaitForChild("Showcase"))(WindUI)
require(storage:WaitForChild("V2Sliders"))(window)
