local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)
local batchSize = 4
local seen = {}
local batch = {}

local function preloadBatch()
	RunService.Heartbeat:Wait()
	local ok, err = pcall(ContentProvider.PreloadAsync, ContentProvider, batch)
	if not ok then
		warn("ClientImagePreLoad", err)
	end
	table.clear(batch)
end

for _, entry in PngIds do
	local image = entry.Image
	if entry.PreLoad == true and type(image) == "string" and image ~= "" and not seen[image] then
		seen[image] = true
		table.insert(batch, image)
		if #batch == batchSize then
			preloadBatch()
		end
	end
end

if #batch > 0 then
	preloadBatch()
end
