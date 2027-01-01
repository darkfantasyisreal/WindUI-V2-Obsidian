-- Run on a client in Studio using require(game.ReplicatedStorage.MatrixChecks)()
return function()
	local storage = game:GetService("ReplicatedStorage")
	local WindUI = require(storage.WindUI)
	local gui = game:GetService("GuiService")
	local run = game:GetService("RunService")
	assert(run:IsStudio() and run:IsClient(), "Run on the Studio play client")
	local before = WindUI.Glass.Stats.Active
	local window = WindUI:Window({ Title = "Matrix checks", Intro = false })
	local ok, err = pcall(function()
		local page = window:Tab({ Title = "Events" })
		local selector = page:EffortSlider({ Title = "Effort", Flag = "Depth", Value = 2 })
		local quality =
			page:SegmentedControl({ Title = "Glass quality", Labels = { "Eco", "Auto", "Ultra" }, Value = 2 })
		local inset = quality.Control.Track.Selection
		assert(inset.UICorner and not inset.UIBlur.Enabled and not inset.OpticalSurface.Visible)
		quality:Set("Ultra")
		assert(quality.Value == 3)
		local toggle = page:Toggle({ Title = "Glass", Value = true })
		local continuous = page:Slider({ Title = "Bend", Min = 0, Max = 3, Step = 0.05, NumericInput = true })
		assert(toggle.Control.BarHolder.Bar == toggle.BarFrame._Instance)
		for _, slider in ipairs({ selector, continuous }) do
			assert(slider.LineFrame.BarHolder.Bar == slider.BarFrame._Instance)
			assert(slider.LineFrame.UICorner and slider.LineFrame.Fill.UICorner)
			assert(not slider.LineFrame:FindFirstChildOfClass("CanvasGroup"))
			assert(slider.BarFrame.Refraction.ZIndex > slider.BarFrame.Background.ZIndex)
		end
		local field = page:Textbox({ Title = "Name", MaxLength = 6, Counter = true })
		local chat = window:Chatbox({
			OnSend = function(text, _, done, tab)
				local id = tab:AddMessage({ Role = "assistant", Text = "Echo " })
				tab:Stream(id, text)
				done()
			end,
		})
		local sliders, basic, full, tip, auto, direct, thick = require(storage.V2Sliders)(window)
		window:Open()
		sliders:Select()
		assert(basic.ValueBox.Visible and not full.ValueBox.Visible and not tip.ValueBox.Visible)
		assert(tip.IsTooltip and tip.IsTooltipOnBottom)
		assert(basic.BarFrame.Size.X.Offset > basic.BarFrame.Size.Y.Offset * 1.5)
		for _, size in ipairs({ Vector2.new(360, 300), Vector2.new(644, 402), Vector2.new(980, 688) }) do
			window:Resize(size)
			run.RenderStepped:Wait()
			run.RenderStepped:Wait()
			local frame = window.Holder
			local safe = WindUI.ScreenGui
			local offset = frame.AbsolutePosition - safe.AbsolutePosition
			assert(offset.X >= -1 and offset.Y >= -1)
			assert(offset.X + frame.AbsoluteSize.X <= safe.AbsoluteSize.X + 1)
			assert(offset.Y + frame.AbsoluteSize.Y <= safe.AbsoluteSize.Y + 1)
			assert(basic.LineFrame.AbsoluteSize.X > 0)
			assert(full.LineFrame.AbsoluteSize.X > basic.LineFrame.AbsoluteSize.X)
			assert(math.abs(full.LineFrame.AbsoluteSize.X - full.Control.AbsoluteSize.X) <= 1)
			local panel = window.Chrome.Pages.Parent
			local surface = panel.Parent.Parent.Parent
			local glass = window.Chrome.Material
			assert(glass.Parent == surface and glass.ZIndex < surface.Content.ZIndex)
			assert(glass.AbsoluteSize == surface.AbsoluteSize and not surface:FindFirstChild("Rim"))
			for _, slider in ipairs({ auto, direct, thick }) do
				local bar, line = slider.BarFrame, slider.LineFrame
				local offset = bar.AbsolutePosition - line.AbsolutePosition
				local opposite = line.AbsoluteSize - offset - bar.AbsoluteSize
				assert(math.min(offset.X, offset.Y, opposite.X, opposite.Y) >= 0)
				assert(bar.AbsoluteSize.Y < line.AbsoluteSize.Y)
			end
			assert(
				panel.AbsoluteSize.Y == surface.AbsoluteSize.Y
					and panel.AbsolutePosition.Y == surface.AbsolutePosition.Y
			)
			assert(panel.Parent.Divider.AbsoluteSize.Y == panel.AbsoluteSize.Y)
			assert(not panel:FindFirstChild("Rim") and not continuous.BarFrame.Refraction.OpticalSurface.Visible)
		end
		page:Select()
		run.RenderStepped:Wait()
		assert(selector.Control.AbsoluteSize.X > 0)
		for _, value in ipairs({ 0, 1.5, 3 }) do
			continuous:Set(value)
			task.wait(0.5)
			local fill, handle = continuous.LineFrame.Fill, continuous.BarFrame
			assert(fill.Visible == (value > 0))
			if fill.Visible then
				local finish = fill.AbsolutePosition.X + fill.AbsoluteSize.X
				local center = handle.AbsolutePosition.X + handle.AbsoluteSize.X / 2
				assert(math.abs(finish - center) <= 2, "Slider fill drifted from its handle")
			end
		end
		field:Set("1234567")
		assert(field.Value == "123456")
		window.Flags.Depth = "High"
		assert(selector.Value == 3)
		chat:Select()
		chat:Send("stream test")
		for i = 1, 10 do
			window:Close()
			task.wait(0.05)
			window:Open()
			task.wait(0.05)
		end
		task.wait(0.5)
		assert(window.ScreenGui.Enabled)
		print("Matrix Studio checks passed", gui.PreferredTextSize, WindUI.Glass.Stats)
	end)
	window:Destroy()
	task.wait(0.4)
	assert(WindUI.Glass.Stats.Active == before, "Glass surface retained")
	assert(ok, err)
end
