local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)

return function()
	if not RunService:IsRunning() or not RunService:IsClient() then
		return
	end

	local TopbarPlus = require(ReplicatedStorage.Packages.TopbarPlus)
	local MenuState = require(ReplicatedStorage.SourceCode.Features.App.Sources.MenuState)
	local Icon = TopbarPlus.new()
	Icon:setName("UpdateLog"):setRight():setImage(PngIds.UpdateLogIcon.Image):setImageScale(1):setCaption("Update Log")

	Icon.selected:Connect(function()
		Icon:deselect()
		MenuState.setOpenedMenu("UpdateLog")
	end)
end
