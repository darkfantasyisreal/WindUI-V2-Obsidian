-- One scheduler for all windows. Channels are identified by owner and semantic key.
local Motion = { active = {}, frames = {}, clock = 0 }
local connection
local function wake()
	if not connection then
		connection = game:GetService("RunService").Heartbeat:Connect(Motion.step)
	end
end
function Motion.watch(fn)
	Motion.frames[fn] = true
	wake()
	return function()
		Motion.frames[fn] = nil
	end
end
export type Spring = {
	Stiffness: number?,
	Damping: number?,
	Mass: number?,
	Delay: number?,
	Velocity: number?,
	Blend: number?,
}
-- Exact solution of m x'' + c x' + k (x-target) = 0, including critical damping.
function Motion.solve(x: number, v: number, target: number, dt: number, s: Spring): (number, number)
	local mass = math.max(0.001, s.Mass or 1)
	local a = math.max(0, s.Damping or 44) / (2 * mass)
	local k = math.max(0.001, s.Stiffness or 690) / mass
	local d = a * a - k
	local y = x - target
	local u, w
	if d > 1e-6 then
		local b = math.sqrt(d)
		local p = math.exp((-a + b) * dt)
		local q = math.exp((-a - b) * dt)
		u = (p + q) * 0.5
		w = (p - q) * 0.5 / b
	else
		local e = math.exp(-a * dt)
		local b = math.sqrt(-math.min(0, d))
		u = e * math.cos(b * dt)
		w = if b < 1e-5 then dt * e else e * math.sin(b * dt) / b
	end
	return target + y * u + (v + a * y) * w, v * u - (a * v + k * y) * w
end
function Motion.cancel(owner, key)
	local tracks = Motion.active[owner]
	if not tracks then
		return
	end
	if key then
		tracks[key] = nil
	end
	if not key or not next(tracks) then
		Motion.active[owner] = nil
	end
end
function Motion.to(owner, key, from: number, target: number, apply, s: Spring?, finish)
	local tracks = Motion.active[owner] or {}
	local old = tracks[key]
	local p = s or {}
	local blend = math.clamp(p.Blend or 1, 0, 1)
	local x = if old then old.x else from
	tracks[key] = {
		x = x,
		v = p.Velocity or (old and old.v or 0),
		goal = x + (target - x) * blend,
		apply = apply,
		finish = finish,
		p = p,
		delay = p.Delay or 0,
	}
	Motion.active[owner] = tracks
	wake()
end
function Motion.step(dt: number)
	Motion.clock += dt
	for owner, tracks in pairs(Motion.active) do
		for key, t in pairs(tracks) do
			local delta = dt - math.max(t.delay, 0)
			t.delay -= dt
			if delta <= 0 then
				continue
			end
			t.x, t.v = Motion.solve(t.x, t.v, t.goal, delta, t.p)
			local done = math.abs(t.x - t.goal) < 0.0005 and math.abs(t.v) < 0.005
			if done then
				Motion.cancel(owner, key)
			end
			local ok, err = pcall(t.apply, if done then t.goal else t.x)
			if not ok then
				Motion.cancel(owner, key)
				warn(err)
			elseif done and t.finish then
				t.finish()
			end
		end
	end
	for fn in pairs(Motion.frames) do
		fn(dt)
	end
	if not next(Motion.active) and not next(Motion.frames) and connection then
		connection:Disconnect()
		connection = nil
	end
end
return Motion
