local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GamePasses = require(ReplicatedStorage.SourceCode.Core.Configs.Monetization.GamePasses)
return {
	Names = GamePasses,
	GetGamePassId = function(name: string): string?
		local pass = GamePasses[name]
		if not pass then return nil end
		local id = tonumber(pass.Id)
		if not id or id <= 0 or id % 1 ~= 0 then return nil end
		return tostring(pass.Id)
	end,
	Function = {
		[GamePasses.X2Cash.Id] = function(player: Player)
			warn("BOUGHT")
		end,
		[GamePasses.X2Gems.Id] = function(player: Player)
			warn("BOUGHT")
		end,
	},
}
