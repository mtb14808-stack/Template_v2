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
			local id = asset.Image or asset.ImageId
			if asset.PreLoad == true and type(id) == "string" and id ~= "" and not seen[id] then
				seen[id] = true
				table.insert(images, id)
			end
		end
	end

	if #images > 0 then
		ContentProvider:PreloadAsync(images)
	end
end)

Player:SetAttribute("ImagePreloadFinished", true)
