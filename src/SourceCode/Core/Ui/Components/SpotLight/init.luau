local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local SpotLightComponent = require(script.SpotLightComponent)

export type Args = SpotLightComponent.Args
export type Target = SpotLightComponent.Target
export type Controller = SpotLightComponent.Controller

export type API = {
	New: (args: Args?) -> Controller,
	Component: (args: Args?) -> (Frame, Controller),
}

return {
	New = function(args: Args?): Controller
		return SpotLightComponent(args)
	end,
	Component = function(args: Args?): (Frame, Controller)
		local controller = SpotLightComponent(args)
		Vide.cleanup(function()
			controller:Destroy(true)
		end)
		return controller.Frame, controller
	end,
} :: API
