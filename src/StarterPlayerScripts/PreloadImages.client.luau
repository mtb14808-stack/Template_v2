local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Player = Players.LocalPlayer
if Player:GetAttribute("ImagePreloadStarted") then return end
Player:SetAttribute("ImagePreloadStarted", true)

pcall(function(): ()
	local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)
	local CustomButtonThemes = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.CustomButtonThemes)
	local images: { string } = {}
	local seen: { [string]: boolean } = {}

	for _, registry in { PngIds, CustomButtonThemes } do
		for _, asset in registry do
			if asset.PreLoad ~= true then continue end
			local id = asset.Image or asset.ImageId
			if type(id) ~= "string" or id == "" or seen[id] then continue end
			seen[id] = true
			if ContentProvider:GetAssetFetchStatus(id) ~= Enum.AssetFetchStatus.Success then
				table.insert(images, id)
			end
		end
	end

	if #images > 0 then
		ContentProvider:PreloadAsync(images)
	end
end)

Player:SetAttribute("ImagePreloadFinished", true)
