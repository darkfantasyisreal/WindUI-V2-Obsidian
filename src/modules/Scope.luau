-- Nested resource lifetime independent of the engine's deferred Destroying event.
local Motion = require(script.Parent.Motion)
local Scope = {}
Scope.__index = Scope
function Scope.new(parent)
	local self = setmetatable({ jobs = {}, parent = parent, dead = false }, Scope)
	if parent then
		parent:own(function()
			self:destroy()
		end, self)
	end
	return self
end
function Scope:own(fn, key)
	if self.dead then
		fn()
		return
	end
	key = key or fn
	self:clear(key)
	self.jobs[key] = fn
end
function Scope:clear(k)
	local fn = self.jobs[k]
	self.jobs[k] = nil
	if fn then
		fn()
	end
end
function Scope:on(signal, fn)
	local c = signal:Connect(function(...)
		if not self.dead then
			fn(...)
		end
	end)
	self:own(function()
		c:Disconnect()
	end)
	return c
end
function Scope:after(key, delay, fn)
	self:clear(key)
	if self.dead then
		return
	end
	local thread = task.delay(delay, function()
		self.jobs[key] = nil
		if not self.dead then
			fn()
		end
	end)
	self:own(function()
		task.cancel(thread)
	end, key)
end
function Scope:destroy()
	if self.dead then
		return
	end
	self.dead = true
	if self.parent then
		self.parent.jobs[self] = nil
	end
	Motion.cancel(self)
	for key in pairs(self.jobs) do
		local ok, err = pcall(self.clear, self, key)
		if not ok then
			warn(err)
		end
	end
end
return Scope
