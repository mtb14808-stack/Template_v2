local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SocialService = game:GetService("SocialService")
local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)
return function()
	if not RunService:IsRunning() or not RunService:IsClient() then
		return
	end

	local TopbarPlus = require(ReplicatedStorage.Packages.TopbarPlus)
	local Icon = TopbarPlus.new()

	Icon:setImage(PngIds.FeedBackIcon.Image):setImageScale(1):setCaption("Feedback")

	Icon.selected:Connect(function()
		Icon:deselect()

		pcall(function()
			SocialService:PromptFeedbackSubmissionAsync()
		end)
	end)
end
