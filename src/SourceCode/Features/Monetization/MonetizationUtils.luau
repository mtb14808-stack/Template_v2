local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePasses = require(ReplicatedStorage.SourceCode.Core.Configs.Monetization.GamePasses)
local Products = require(ReplicatedStorage.SourceCode.Core.Configs.Monetization.Products)

local function GetIdByName(Type: "Product" | "GamePass", Name: string): number?
	local entry = if Type == "Product" then Products[Name] else GamePasses[Name]
	local Id = entry and tonumber(entry.Id)
	if not Id or Id <= 0 or Id % 1 ~= 0 then
		warn("Couldn't Find Id")
		return nil
	end
	return Id
end

return {
	HasGamePass = function(Name: string): boolean
		local player = Players.LocalPlayer
		local id = GetIdByName("GamePass", Name)
		if not player or not id then
			return false
		end
		local success, owned = pcall(function(): boolean
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
		end)
		return success and owned == true
	end,

	GetProductorGamePassPrice = function(Type: "Product" | "GamePass", Name: string): number
		local id = GetIdByName(Type, Name)
		if not id then
			warn("ID not found for:", Type, Name)
			return -1
		end

		local infoType = if Type == "Product" then Enum.InfoType.Product else Enum.InfoType.GamePass

		local success, result = pcall(function()
			return MarketplaceService:GetProductInfoAsync(id, infoType)
		end)

		if success and result then
			if result.PriceInRobux then
				return result.PriceInRobux
			else
				warn("Product  nil for ID:", id)
				return 0
			end
		else
			warn("Errore  GetProductInfoAsync for ID:", id, result)
			return -1
		end
	end,
}
