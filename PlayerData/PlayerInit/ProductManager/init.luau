local ProductManager = {}

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local NetworkSecurity = require(ServerScriptService.SourceCode.Core.ServerUtilities.NetworkSecurity)
local networker = require(ReplicatedStorage.Packages.networker)
local Data = require(ReplicatedStorage.SourceCode.Core.Configs.Data.Data)
local ProductFunctions = require(script.ProductInfo)

local MAX_CACHE_SIZE = 100
local ReceiptLocks = setmetatable({}, { __mode = "k" })

function ProductManager.ProductPurchasedRequested(player, productId)
	if not ProductFunctions[productId] then
		warn("Product not found:", productId)
		ProductManager.networker:fire(player, "RemoveVignette")
		return
	end

	MarketplaceService:PromptProductPurchase(player, productId)
end

local function ProcessReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local playerData = Data.server.Service:waitForData(player)
	if not playerData then
		ProductManager.networker:fire(player, "RemoveVignette")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local productId = receiptInfo.ProductId
	if not ProductFunctions[productId] then
		warn("Product not found:", productId)
		ProductManager.networker:fire(player, "RemoveVignette")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local profile = Data.server.Service:getProfile(player)
	if not profile or not profile:IsActive() then
		ProductManager.networker:fire(player, "RemoveVignette")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local function isCurrentSession()
		return player.Parent == Players
			and Data.server.Service:getProfile(player) == profile
			and profile:IsActive()
	end

	while ReceiptLocks[profile] and isCurrentSession() do
		task.wait(0.1)
	end
	if not isCurrentSession() then
		ProductManager.networker:fire(player, "RemoveVignette")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	ReceiptLocks[profile] = true
	local purchaseId = tostring(receiptInfo.PurchaseId)
	local success, decision = pcall(function()
		local currentCache = playerData.PurchaseIdCache() or {}
		if not currentCache[purchaseId] then
			ProductFunctions[productId](receiptInfo, player, playerData)
			playerData.PurchaseIdCache[purchaseId](true, false)

			local keys = {}
			for key in playerData.PurchaseIdCache() do
				if key ~= purchaseId then
					table.insert(keys, key)
				end
			end
			for index = 1, #keys - MAX_CACHE_SIZE + 1 do
				playerData.PurchaseIdCache[keys[index]](nil, false)
			end
		end

		local nextSave = 0
		while isCurrentSession() do
			local savedCache = profile.LastSavedData.PurchaseIdCache
			if savedCache and savedCache[purchaseId] then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
			if os.clock() >= nextSave then
				nextSave = os.clock() + 10
				profile:Save()
			end
			task.wait(1)
		end
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end)
	ReceiptLocks[profile] = nil

	ProductManager.networker:fire(player, "RemoveVignette")
	if not success then
		warn("Failed to process receipt:", player.UserId, purchaseId, decision)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if decision == Enum.ProductPurchaseDecision.PurchaseGranted then
		ProductManager.networker:fire(player, "OnPurchasedSucces")
	end
	return decision
end

MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
	local player = Players:GetPlayerByUserId(userId)
	if not player then
		return
	end

	if not isPurchased then
		ProductManager.networker:fire(player, "RemoveVignette")
	end
end)

function ProductManager.HandleProductRequest(self: ProductManager, player: Player, Id: number)
	if
		NetworkSecurity.CDSecurity(player, "HandleProductRequest", 1)
		or not NetworkSecurity.SecurityFilter(Id, "number")
	then
		ProductManager.networker:fire(player, "RemoveVignette")
		return
	end
	ProductManager.ProductPurchasedRequested(player, Id)
end

ProductManager.networker =
	networker.server.new("Product_Request", ProductManager, { ProductManager.HandleProductRequest })
export type ProductManager = typeof(ProductManager)

MarketplaceService.ProcessReceipt = ProcessReceipt

return ProductManager
