local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)
local IndicatorComponent = require(script.IndicatorComponent)
local Vide = require(ReplicatedStorage.Packages.Vide)

export type Direction = IndicatorComponent.Direction
export type Target = IndicatorComponent.Target
export type Args = {
	TargetParent: Target?,
	Direction: Direction?,
	MoveDuration: number?,
	FadeInDuration: number?,
	FadeOutDuration: number?,
	Margin: number?,
	BounceDistance: number?,
	BounceDuration: number?,
	Size: UDim2?,
	Transparency: number?,
	ZIndex: number?,
}

local DefaultOptions: IndicatorComponent.Options = table.freeze({
	MoveDuration = 0.3,
	FadeInDuration = 0.2,
	FadeOutDuration = 0.2,
	Margin = 20,
	BounceDistance = 35,
	BounceDuration = 0.25,
	Size = PngIds.Indicator.Size,
	Transparency = 0,
	ZIndex = 100,
})
local Directions = { Top = true, Up = true, Bottom = true, Down = true, Left = true, Right = true }

local TriggerSource = Vide.source(false)
local VisibleSource = Vide.source(false)
local DirectionSource = Vide.source("Top" :: Direction)
local ParentSource = Vide.source(nil :: Target?)

local OptionsSource = Vide.source(DefaultOptions)
local InstantMoveSource = Vide.source(false)
local InstantVisibilitySource = Vide.source(false)

local function validateTarget(target: Target?)
	assert(target == nil or type(target) == "function" or (typeof(target) == "Instance" and target:IsA("GuiObject")), "TargetParent must be a GuiObject, function or nil")
end

local function validateDirection(direction: Direction)
	assert(Directions[direction] == true, "Direction must be Top, Up, Bottom, Down, Left or Right")
end

local function validate(args: Args)
	if args.TargetParent ~= nil then validateTarget(args.TargetParent) end
	if args.Direction ~= nil then validateDirection(args.Direction) end
	for _, key in { "MoveDuration", "FadeInDuration", "FadeOutDuration", "Margin", "BounceDistance", "BounceDuration", "Transparency", "ZIndex" } do
		local value = args[key]
		if value ~= nil then
			assert(type(value) == "number" and value == value and value >= 0 and value < math.huge, key .. " must be a finite non-negative number")
			assert(key ~= "BounceDuration" or value > 0, "BounceDuration must be greater than zero")
			assert(key ~= "Transparency" or value <= 1, "Transparency must be between 0 and 1")
		end
	end
	if args.Size ~= nil then
		assert(typeof(args.Size) == "UDim2", "Size must be a UDim2")
		for _, value in { args.Size.X.Scale, args.Size.X.Offset, args.Size.Y.Scale, args.Size.Y.Offset } do
			assert(value == value and value >= 0 and value < math.huge, "Size components must be finite and non-negative")
		end
	end
end

local function configure(args: Args)
	validate(args)
	local options = table.clone(OptionsSource())
	for key in options do
		if args[key] ~= nil then options[key] = args[key] end
	end
	OptionsSource(table.freeze(options))
	if args.TargetParent ~= nil then ParentSource(args.TargetParent) end
	if args.Direction ~= nil then DirectionSource(args.Direction) end
end

local function setTarget(target: Target?, instant: boolean?)
	validateTarget(target)
	Vide.batch(function()
		InstantMoveSource(instant == true)
		ParentSource(target)
	end)
end

local function setVisibility(visible: boolean, instant: boolean?)
	Vide.batch(function()
		InstantVisibilitySource(instant == true)
		VisibleSource(visible)
		if visible then TriggerSource(true) end
	end)
end

local function destroy(instant: boolean?)
	Vide.batch(function()
		InstantVisibilitySource(instant == true)
		VisibleSource(false)
		TriggerSource(false)
		ParentSource(nil)
		DirectionSource("Top")
		InstantMoveSource(false)
	end)
end

export type API = {
	Component: () -> (() -> any),
	TriggerIndicator: (direction: Direction, target: Target?, args: Args?) -> (),
	SetIndicatorVisibility: (visible: boolean, instant: boolean?) -> (),
	SetParent: (target: Target?, instant: boolean?) -> (),
	SetTarget: (target: Target?, instant: boolean?) -> (),
	Move: (target: Target?, instant: boolean?) -> (),
	Show: (args: Args?, instant: boolean?) -> (),
	Hide: (instant: boolean?) -> (),
	Destroy: (instant: boolean?) -> (),
	DestroyIndicator: (instant: boolean?) -> (),
	ChangeDirection: (direction: Direction) -> (),
	Configure: (args: Args) -> (),
	ParentSource: Vide.Source<Target?>,
}

return {
	Component = function()
		return IndicatorComponent({
			Trigger = TriggerSource,
			Visible = VisibleSource,
			Parent = ParentSource,
			Direction = DirectionSource,
			Options = OptionsSource,
			InstantMove = InstantMoveSource,
			InstantVisibility = InstantVisibilitySource,
		})
	end,
	TriggerIndicator = function(direction: Direction, target: Target?, args: Args?)
		validateDirection(direction)
		validateTarget(target)
		if args then validate(args) end
		Vide.batch(function()
			if args then configure(args) end
			InstantMoveSource(false)
			InstantVisibilitySource(false)
			ParentSource(target)
			DirectionSource(direction)
			VisibleSource(true)
			TriggerSource(true)
		end)
	end,
	SetIndicatorVisibility = function(visible: boolean, instant: boolean?)
		setVisibility(visible, instant)
	end,
	SetParent = function(target: Target?, instant: boolean?)
		setTarget(target, instant)
	end,
	SetTarget = function(target: Target?, instant: boolean?)
		setTarget(target, instant)
	end,
	Move = function(target: Target?, instant: boolean?)
		setTarget(target, instant)
	end,
	Show = function(args: Args?, instant: boolean?)
		if args then validate(args) end
		Vide.batch(function()
			if args then configure(args) end
			InstantMoveSource(false)
			setVisibility(true, instant)
		end)
	end,
	Hide = function(instant: boolean?)
		setVisibility(false, instant)
	end,
	Destroy = function(instant: boolean?)
		destroy(instant)
	end,
	DestroyIndicator = function(instant: boolean?)
		destroy(instant)
	end,
	ChangeDirection = function(direction: Direction)
		validateDirection(direction)
		Vide.batch(function()
			InstantMoveSource(false)
			DirectionSource(direction)
		end)
	end,
	Configure = function(args: Args)
		validate(args)
		Vide.batch(function()
			InstantMoveSource(false)
			InstantVisibilitySource(false)
			configure(args)
		end)
	end,
	ParentSource = ParentSource,
} :: API
