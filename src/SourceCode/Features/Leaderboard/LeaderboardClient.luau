local Players = game:GetService("Players")
local UserService = game:GetService("UserService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local networker = require(ReplicatedStorage.Packages.networker)
local LeaderboardSources = require(ReplicatedStorage.SourceCode.Features.Leaderboard.UI.Sources.LeaderboardSources)
local Animation = require(ReplicatedStorage.SourceCode.Core.Utilities.Animation)

local LeaderboardTemplates = ReplicatedStorage.Assets.Templates.Leadrboard
local CurrencyLearboard: Folder = ReplicatedStorage.Assets.Models.CurrencyLearboard
local Rank = ReplicatedStorage.Assets.Templates.Leadrboard.Rank

export type LeaderBoardData = {
	[string]: buffer,
}

export type DataType = {
	UserId: number,
	Currency: number,
	Rank: number,
}

export type BoardData = {
	Name: string,
	Adornee: BasePart?,
	Players: { DataType },
}

export type OrderedData = { BoardData }

local LeaderboardClient = {}

LeaderboardClient.LeaderBoardData = {} :: LeaderBoardData
LeaderboardClient.OrderedData = {} :: OrderedData

local EventTag = "LeadearboardUpdate"
local PendingNames = {}

function LeaderboardClient:Init()
	self.LeadrboardEvent = networker.client.new(EventTag, self)
end

function LeaderboardClient:UpdateLeaderBoardData(LeadData: LeaderBoardData)
	self.LeaderBoardData = LeadData
	self:UpdateLeaderBoardModel()
	self:ProcessOrderedData()
end

function LeaderboardClient:ProcessOrderedData()
	local newOrderedData: OrderedData = {}
	local missingNames = {}
	local knownNames = LeaderboardSources.UsernamesSource()

	for currencyName, buf in self.LeaderBoardData do
		local bytes = buffer.len(buf)
		local totalRecords = math.floor(bytes / 16)
		local playersList: { DataType } = {}

		for i = 1, totalRecords do
			local offset = (i - 1) * 16
			local userId = buffer.readf64(buf, offset)
			local score = buffer.readf64(buf, offset + 8)
			if userId > 0 and not knownNames[userId] and not PendingNames[userId] and not Players:GetPlayerByUserId(userId) then
				PendingNames[userId] = true
				table.insert(missingNames, userId)
			end

			table.insert(playersList, {
				UserId = userId,
				Currency = score,
				Rank = i,
			})
		end

		local leaderboardsFolder = Workspace:FindFirstChild("Leaderboards")
		local leaderboardModel = leaderboardsFolder and leaderboardsFolder:FindFirstChild(currencyName) :: Model?
		local mainPart = leaderboardModel and leaderboardModel:WaitForChild("MainPart", 5) :: BasePart?

		table.insert(newOrderedData, {
			Name = currencyName,
			Adornee = mainPart,
			Players = playersList,
		})
	end

	self.OrderedData = newOrderedData
	if #missingNames > 0 then
		task.spawn(function()
			for first = 1, #missingNames, 100 do
				local batch = table.move(missingNames, first, math.min(first + 99, #missingNames), 1, {})
				local success, users = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, batch)
				if success then
					local names = table.clone(LeaderboardSources.UsernamesSource())
					for _, user in users do
						names[user.Id] = user.Username
					end
					LeaderboardSources.UsernamesSource(names)
				end
				for _, id in batch do
					PendingNames[id] = nil
				end
			end
		end)
	end

	if LeaderboardSources and LeaderboardSources.OrderedDataSource then
		LeaderboardSources.OrderedDataSource(newOrderedData)
	end
end

local function CreateCurrencyLead(Name: string)
	local TemplateName = Name .. "_Leaderboard"
	local Template = LeaderboardTemplates:FindFirstChild(TemplateName)
	if not Template or not Template:IsA("Model") then
		warn("Couldn't Find Leaderboard Model: " .. LeaderboardTemplates:GetFullName() .. "." .. TemplateName)
		return nil
	end
	local TemplateMainPart = Template:FindFirstChild("MainPart")
	if not TemplateMainPart or not TemplateMainPart:IsA("BasePart") then
		warn("Missing MainPart in Leaderboard Model: " .. TemplateName)
		return nil
	end

	local LeaderboardsFolder = Workspace:WaitForChild("Leaderboards", 10) :: Folder?
	if not LeaderboardsFolder then
		warn("Couldn't Find Leaderboards Folder")
		return nil
	end

	local ExistingBoard = LeaderboardsFolder:FindFirstChild(Name)
	if ExistingBoard then
		if ExistingBoard:IsA("Model") then
			return ExistingBoard
		end
		warn("Expected Leaderboard Model: " .. ExistingBoard:GetFullName())
		return nil
	end

	local Lead = Template:Clone()
	Lead.Name = Name

	local CFramePart = LeaderboardsFolder:WaitForChild(Name .. "_Pivot", 5) :: BasePart?
	if CFramePart then
		Lead:PivotTo(CFramePart.CFrame)
	end
	Lead.Parent = LeaderboardsFolder

	return Lead
end

function LeaderboardClient:UpdateLeaderBoardModel()
	local hasAnyData = false

	for CurrencyName: string, Buf in self.LeaderBoardData do
		local LeaderBoardModel = CreateCurrencyLead(CurrencyName)
		if not LeaderBoardModel then
			continue
		end

		local BufferLength = buffer.len(Buf)
		local TotalRecords = math.floor(BufferLength / 16)

		if TotalRecords > 0 then
			hasAnyData = true
		end
	end

	if LeaderboardSources and LeaderboardSources.LeadEmptyErrorSource then
		LeaderboardSources.LeadEmptyErrorSource(not hasAnyData)
	end

	self:SetPodiums()
	self:StartAnimations()
end

function LeaderboardClient:SetPodiums()
	local LeaderboardsFolder = Workspace:FindFirstChild("Leaderboards") :: Folder?
	if not LeaderboardsFolder then
		return
	end

	for CurrencyName: string, buf in self.LeaderBoardData do
		local LeaderBoardModel = LeaderboardsFolder:FindFirstChild(CurrencyName) :: Model?
		if not LeaderBoardModel then
			continue
		end

		local ExistingPodium = LeaderBoardModel:FindFirstChild("Podium")
		if ExistingPodium then
			ExistingPodium:Destroy()
		end

		local TemplateFolder = CurrencyLearboard:FindFirstChild(CurrencyName .. "Podium")
		if not TemplateFolder then
			continue
		end

		local RawPodium = TemplateFolder:FindFirstChild("Podium")
		if not RawPodium then
			continue
		end

		local Podium: Model = RawPodium:Clone()
		Podium.Name = "Podium"
		local Root = Podium:FindFirstChild("HumanoidRootPart", true)
			or Podium.PrimaryPart
			or Podium:FindFirstChildWhichIsA("BasePart", true)
		if not Root or not Root:IsA("BasePart") then
			Podium:Destroy()
			warn("Missing root part in podium: " .. CurrencyName)
			continue
		end
		Podium.PrimaryPart = Root
		Root.Anchored = true
		local Humanoid = Podium:FindFirstChildOfClass("Humanoid")
		if Humanoid then
			Humanoid.EvaluateStateMachine = false
			Humanoid.AutoRotate = false
		end

		local Head = Podium:FindFirstChild("Head")
		local PodiumRankDisplay = Rank:Clone()
		if Head then
			PodiumRankDisplay.Parent = Head
		end

		if buffer.len(buf) >= 16 then
			local TargetUserId = buffer.readf64(buf, 0)

			task.spawn(function()
				local PlrName = LeaderboardSources.UsernamesSource()[TargetUserId] or ("User " .. tostring(TargetUserId))
				local ActivePlayer = Players:GetPlayerByUserId(TargetUserId)

				if ActivePlayer then
					PlrName = ActivePlayer.Name
				else
					local Success, Result = pcall(function()
						return Players:GetNameFromUserIdAsync(TargetUserId)
					end)
					if Success and Result then
						PlrName = Result
					end
				end

				local RankText = PodiumRankDisplay:FindFirstChildWhichIsA("TextLabel", true)
				if RankText then
					RankText.Text = "#1  " .. PlrName
				end
			end)
		end

		local PodiumCFrame = LeaderBoardModel:FindFirstChild("PodiumCFrame") :: BasePart?
		if PodiumCFrame and Podium.PrimaryPart then
			Podium:PivotTo(PodiumCFrame.CFrame)
		end

		Podium.Parent = LeaderBoardModel
		if Humanoid then
			Humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		end
		for _, Part in Podium:GetDescendants() do
			if Part:IsA("BasePart") then
				Part.Anchored = Part == Root
				Part.CanCollide = false
				Part.CanTouch = false
				Part.CanQuery = false
			end
		end
	end
end

function LeaderboardClient:StartAnimations()
	local LeaderboardsFolder = Workspace:FindFirstChild("Leaderboards")
	if not LeaderboardsFolder then
		return
	end

	local Count = 0
	for _, LeadrBoardModel in LeaderboardsFolder:GetChildren() do
		if not LeadrBoardModel:IsA("Model") then
			continue
		end

		Count += 1
		local Podium = LeadrBoardModel:FindFirstChild("Podium")
		if Podium then
			local Track = Animation.Play("PoduimDance_" .. Count, Podium)
			if Track then
				Track.Looped = true
			end
		end
	end
end

return LeaderboardClient
