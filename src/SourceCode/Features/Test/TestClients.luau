local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)
local RunService = game:GetService("RunService")
local FireWork = require(ReplicatedStorage.SourceCode.Core.Utilities.FireWork)
local IndicatorComponent = require(ReplicatedStorage.SourceCode.Core.Ui.Components.Indicator.IndicatorComponent)
local Vide = require(ReplicatedStorage.Packages.Vide)

local TestClients = {}

local function PreviewIndicator()
	local PlayerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	if PlayerGui:FindFirstChild("IndicatorPreview") then
		return
	end

	local Screen = Instance.new("ScreenGui")
	Screen.Name = "IndicatorPreview"
	Screen.ResetOnSpawn = false
	Screen.IgnoreGuiInset = true
	Screen.DisplayOrder = 100
	Screen.Parent = PlayerGui

	local Target = Instance.new("TextLabel")
	Target.Name = "IndicatorTestTarget"
	Target.AnchorPoint = Vector2.new(0.5, 0.5)
	Target.Position = UDim2.fromScale(0.5, 0.5)
	Target.Size = UDim2.fromScale(0.2, 0.08)
	Target.BackgroundColor3 = Color3.fromRGB(35, 39, 48)
	Target.BorderSizePixel = 0
	Target.Text = "Test Target"
	Target.TextColor3 = Color3.new(1, 1, 1)
	Target.TextScaled = true
	Target.Parent = Screen

	local Options: IndicatorComponent.Options = {
		MoveDuration = 0.3,
		FadeInDuration = 0.2,
		FadeOutDuration = 0.2,
		Margin = 20,
		BounceDistance = 35,
		BounceDuration = 0.15,
		SharpBounce = true,
		Size = PngIds.Indicator.Size,
		Transparency = 0,
		ZIndex = 100,
	}
	local Unmount = Vide.mount(function()
		return IndicatorComponent({
			Trigger = function() return true end,
			Visible = function() return true end,
			Parent = function() return Target end,
			Direction = function() return "Top" end,
			Options = function() return Options end,
			InstantMove = function() return false end,
			InstantVisibility = function() return false end,
		})
	end, Screen)
	Screen.Destroying:Once(Unmount)
end

function TestClients:Init()
	if RunService:IsStudio() then
		task.defer(PreviewIndicator)
	end
    task.wait(4)
      FireWork.StartPlayerFireWork(3)
end

return TestClients
