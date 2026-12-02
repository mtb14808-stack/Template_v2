local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FeedBack = require(ReplicatedStorage.SourceCode.Features.Hud.UI.TopBar.FeedBack)
local UpdateLog = require(ReplicatedStorage.SourceCode.Features.Hud.UI.TopBar.UpdateLog)
return function()
	FeedBack()
	UpdateLog()
end
