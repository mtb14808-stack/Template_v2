--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local ApplyHover = require(script.Parent.Parent.Utils.ApplyHover)

local BASE_RESOLUTION = Vector2.new(1920, 1080)

export type Props = {
	Name: (string | () -> string)?,
	Parent: (Instance | () -> Instance?)?,
	UseHover: boolean?,
	HoverMult: number?,
	MouseEnterHover: boolean?,
	MouseLeaveHover: boolean?,
	MouseButton1DownHover: boolean?,
	MouseButton1UpHover: boolean?,
	MouseEnter: ((number, number) -> ())?,
	MouseLeave: ((number, number) -> ())?,
	InputBegan: ((InputObject) -> ())?,
	InputChanged: ((InputObject) -> ())?,
	InputEnded: ((InputObject) -> ())?,
	SelectionGained: (() -> ())?,
	SelectionLost: (() -> ())?,
	Active: (boolean | () -> boolean)?,
	Interactable: (boolean | () -> boolean)?,
	Selectable: (boolean | () -> boolean)?,
	SelectionOrder: (number | () -> number)?,
	Size: (UDim2 | () -> UDim2)?,
	Position: (UDim2 | () -> UDim2)?,
	AnchorPoint: (Vector2 | () -> Vector2)?,
	Rotation: (number | () -> number)?,
	BackgroundTransparency: (number | () -> number)?,
	BackgroundColor3: (Color3 | () -> Color3)?,
	BorderSizePixel: (number | () -> number)?,
	BorderColor3: (Color3 | () -> Color3)?,
	BorderMode: (Enum.BorderMode | () -> Enum.BorderMode)?,
	ZIndex: (number | () -> number)?,
	LayoutOrder: (number | () -> number)?,
	Visible: (boolean | () -> boolean)?,
	AutomaticSize: (Enum.AutomaticSize | () -> Enum.AutomaticSize)?,
	SizeConstraint: (Enum.SizeConstraint | () -> Enum.SizeConstraint)?,
	ClipsDescendants: (boolean | () -> boolean)?,
	Style: (Enum.FrameStyle | () -> Enum.FrameStyle)?,
	MinSize: Vector2?,
	ScaleMult: (number | () -> number)?,
	ViewportSizeSource: (() -> Vector2)?,
	Children: any?,
	[any]: any,
}

return function(Props: Props): Frame
	local minSize = Props.MinSize or Vector2.zero
	local viewportSizeSource = Props.ViewportSizeSource
		or require(ReplicatedStorage.SourceCode.Core.Ui.Sources.ViewPortSizeSource)
	local scaleMult = Props.ScaleMult or 1

	local frameProps: { [any]: any } = {}

	for key, value in pairs(Props) do
		if key ~= "MinSize" and key ~= "ScaleMult" and key ~= "ViewportSizeSource" and key ~= "Children" and typeof(key) ~= "number" then
			frameProps[key] = value
		end
	end

	if frameProps.Name == nil then
		frameProps.Name = "AutoScaledFrame"
	end
	if frameProps.Size == nil then
		frameProps.Size = UDim2.fromOffset(800, 500)
	end
	if frameProps.Position == nil then
		frameProps.Position = UDim2.fromScale(0.5, 0.5)
	end
	if frameProps.BackgroundTransparency == nil then
		frameProps.BackgroundTransparency = 1
	end
	if frameProps.BorderSizePixel == nil then
		frameProps.BorderSizePixel = 0
	end

	table.insert(
		frameProps,
		Vide.create("UIScale")({
			Scale = Vide.derive(function()
				local currentSize = viewportSizeSource()
				local currentX = math.max(minSize.X, currentSize.X)
				local currentY = math.max(minSize.Y, currentSize.Y)

				local scaleX = currentX / BASE_RESOLUTION.X
				local scaleY = currentY / BASE_RESOLUTION.Y

				local multiplier = if typeof(scaleMult) == "function" then scaleMult() else scaleMult
				return math.min(scaleX, scaleY) * multiplier
			end),
		})
	)

	for key, value in pairs(Props) do
		if typeof(key) == "number" then
			table.insert(frameProps, value)
		end
	end

	if Props.Children ~= nil then
		table.insert(frameProps, Props.Children)
	end

	frameProps.Position = frameProps.Position or UDim2.fromScale(0.5, 0.5)
	frameProps.AnchorPoint = frameProps.AnchorPoint or Vector2.new(0.5, 0.5)
	frameProps.BackgroundTransparency = frameProps.BackgroundTransparency or 1
	return Vide.create("Frame")(ApplyHover(frameProps, Props))
end
