local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Player = Players.LocalPlayer
while not Player:GetAttribute("ImagePreloadFinished") do
	Player:GetAttributeChangedSignal("ImagePreloadFinished"):Wait()
end

local MountUI = require(ReplicatedStorage.SourceCode.MountUI)
MountUI()
