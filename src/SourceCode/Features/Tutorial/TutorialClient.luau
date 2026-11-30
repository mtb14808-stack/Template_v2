local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TutorialSteps = require(script.Parent.TutorialSteps)
local networker = require(ReplicatedStorage.Packages.networker)
local TutorialSource = require(ReplicatedStorage.SourceCode.Features.Tutorial.UI.Sources.TutorialSource)
local Data = require(ReplicatedStorage.SourceCode.Core.Configs.Data.Data)
local Indicator = require(ReplicatedStorage.SourceCode.Core.Ui.Components.Indicator)
local TutorailEvents = "TutorailEvents"

local TutorialClient = {}

TutorialClient.Data = TutorialSteps

function TutorialClient:MarkIndex(Index: number)
	self.TutorailEvents:fire("MarkTutorial", Index)
end

local function EndTutorial()
	TutorialClient.TutorailEvents:fire("EndTutorial")
	TutorialSource.SetTuroailState(false)
end

local function HandleSteps(Index: number, Completed)
	local Step = TutorialClient.Data[Index]
	if Step then
		TutorialSource.SetTuroailState(true, Step.Text, Completed)
		Indicator.TriggerIndicator("Right", Step.TargetParent and Step.TargetParent())
	end
end

function TutorialClient:Init()
	self.TutorailEvents = networker.client.new(TutorailEvents, self)
end

function TutorialClient:StartTutorial(Index: number, Completed)
	HandleSteps(Index, Completed)
end

return TutorialClient
