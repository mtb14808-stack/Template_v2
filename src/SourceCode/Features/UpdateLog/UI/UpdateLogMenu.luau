local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Menu = require(ReplicatedStorage.SourceCode.Features.App.Components.Menu)

return function()
	return Menu({
		Id = "UpdateLog",
		AlwaysMounted = false,
		DestroyDelay = 1.5,
		Title = "Update Log",
	})
end

