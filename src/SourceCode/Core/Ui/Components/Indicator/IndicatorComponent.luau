local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Vide = require(ReplicatedStorage.Packages.Vide)
local PngIds = require(ReplicatedStorage.SourceCode.Core.Configs.AssetsId.PngIds)
local TextSizing = require(ReplicatedStorage.SourceCode.Core.Ui.Utils.TextSizing)

export type Direction = "Bottom" | "Down" | "Top" | "Up" | "Left" | "Right"
export type Target = GuiObject | (() -> GuiObject?)
export type Options = {
	MoveDuration: number,
	FadeInDuration: number,
	FadeOutDuration: number,
	Margin: number,
	BounceDistance: number,
	BounceDuration: number,
	SharpBounce: boolean?,
	Size: UDim2,
	Transparency: number,
	ZIndex: number,
}
export type Args = {
	Trigger: () -> boolean,
	Visible: () -> boolean,
	Parent: () -> Target?,
	Direction: () -> Direction,
	Options: () -> Options,
	InstantMove: () -> boolean,
	InstantVisibility: () -> boolean,
}

local Directions = {
	Bottom = { Vector2.new(0, 1), 0 },
	Down = { Vector2.new(0, 1), 0 },
	Top = { Vector2.new(0, -1), 180 },
	Up = { Vector2.new(0, -1), 180 },
	Left = { Vector2.new(-1, 0), 90 },
	Right = { Vector2.new(1, 0), -90 },
}

return function(args: Args)
	local MountedSource = Vide.source(false)
	Vide.effect(function()
		if args.Trigger() then MountedSource(true) end
	end)

	return Vide.show(MountedSource, function()
		local frame = Vide.create("Frame")({
			Name = "IndicatorContainer",
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Visible = false,
			Active = false,
			Selectable = false,
		})
		local image = Vide.create("ImageLabel")({
			Name = "Indicator",
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Image = PngIds.Indicator.Image,
			ImageTransparency = 1,
			Parent = frame,
		})
		local connection: RBXScriptConnection? = nil
		local alive = true
		local positioned = false
		local screenPosition = Vector2.zero
		local screenSize = Vector2.zero
		local rotation = 0
		local phase = 0
		local opacity = 0
		local fadeStart = 0
		local fadeGoal = 0
		local fadeTime = 0
		local fadeDuration = 0
		local warnedProvider: Target? = nil
		local lastProvider: Target? = nil

		local function disconnect()
			if connection then
				connection:Disconnect()
				connection = nil
			end
		end

		Vide.cleanup(function()
			alive = false
			disconnect()
			lastProvider = nil
			warnedProvider = nil
		end)

		local function resolve(): GuiObject?
			local provider = args.Parent()
			if provider ~= lastProvider then
				warnedProvider = nil
				lastProvider = provider
			end
			local target = provider
			if type(target) == "function" then
				local success, result = pcall(target)
				if not success then
					if warnedProvider ~= provider then
						warn("[Indicator] TargetParent failed: " .. tostring(result))
						warnedProvider = provider
					end
					return nil
				end
				target = result
			end
			if typeof(target) ~= "Instance" or not target:IsA("GuiObject") or target.Parent == nil then
				return nil
			end
			warnedProvider = nil
			local ancestor: Instance? = target
			local hasLayer = false
			while ancestor do
				if ancestor:IsA("GuiObject") and not ancestor.Visible then
					return nil
				elseif ancestor:IsA("LayerCollector") then
					if not ancestor.Enabled then return nil end
					hasLayer = true
				end
				ancestor = ancestor.Parent
			end
			if not hasLayer or target.AbsoluteSize.X <= 0 or target.AbsoluteSize.Y <= 0 then return nil end
			return target
		end

		local function step(dt: number)
			if not alive then return end
			local options = args.Options()
			local triggered = args.Trigger()
			local visible = args.Visible()
			local target = if triggered and visible then resolve() else nil
			local parent = frame.Parent
			local coordinateParent = parent
			while coordinateParent and not coordinateParent:IsA("GuiBase2d") do
				coordinateParent = coordinateParent.Parent
			end

			if target and coordinateParent then
				local camera = workspace.CurrentCamera
				local viewport = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
				local viewportScale = math.max(0.0001, math.min(viewport.X / 1920, viewport.Y / 1080))
				local size = Vector2.new(
					viewport.X * options.Size.X.Scale + options.Size.X.Offset * viewportScale,
					viewport.Y * options.Size.Y.Scale + options.Size.Y.Offset * viewportScale
				)
				local direction = Directions[args.Direction()]
				local normal = direction[1]
				local targetSize = target.AbsoluteSize
				local radians = math.rad(target.AbsoluteRotation)
				local bounds = Vector2.new(
					math.abs(math.cos(radians)) * targetSize.X + math.abs(math.sin(radians)) * targetSize.Y,
					math.abs(math.sin(radians)) * targetSize.X + math.abs(math.cos(radians)) * targetSize.Y
				)
				local extent = (if normal.X == 0 then bounds.Y else bounds.X) * 0.5 + size.Y * 0.5
				local goal = target.AbsolutePosition + targetSize * 0.5 + normal * (extent + options.Margin * viewportScale)
				if not positioned or opacity == 0 or args.InstantMove() or options.MoveDuration == 0 then
					screenPosition = goal
					screenSize = size
					rotation = direction[2]
					positioned = true
				else
					local alpha = 1 - math.exp(-6 * dt / options.MoveDuration)
					screenPosition = screenPosition:Lerp(goal, alpha)
					screenSize = screenSize:Lerp(size, alpha)
					rotation += ((direction[2] - rotation + 180) % 360 - 180) * alpha
				end
				phase = (phase + dt / options.BounceDuration) % 2
				local bounceProgress = if options.SharpBounce
					then 1 - math.abs(phase - 1)
					else (1 - math.cos(phase * math.pi)) * 0.5
				local bounce = bounceProgress * options.BounceDistance * viewportScale
				local position = screenPosition + normal * bounce
				local origin = coordinateParent.AbsolutePosition
				local parentRotation = 0
				if coordinateParent:IsA("GuiObject") then
					parentRotation = coordinateParent.AbsoluteRotation
					local pivot = origin + coordinateParent.AbsoluteSize * 0.5
					local offset = position - pivot
					local angle = math.rad(-parentRotation)
					position = pivot + Vector2.new(
						offset.X * math.cos(angle) - offset.Y * math.sin(angle),
						offset.X * math.sin(angle) + offset.Y * math.cos(angle)
					)
				end
				local parentScale = TextSizing.GetScale(coordinateParent)
				position = (position - origin) / parentScale
				if coordinateParent:IsA("ScrollingFrame") then
					position += coordinateParent.CanvasPosition / parentScale
				end
				frame.Position = UDim2.fromOffset(position.X, position.Y)
				frame.Size = UDim2.fromOffset(screenSize.X / parentScale, screenSize.Y / parentScale)
				frame.Rotation = rotation - parentRotation
			end

			local goal = if target and coordinateParent then 1 - options.Transparency else 0
			if goal ~= fadeGoal then
				fadeStart = opacity
				fadeGoal = goal
				fadeTime = 0
				fadeDuration = if goal > opacity then options.FadeInDuration else options.FadeOutDuration
			end
			if args.InstantVisibility() then fadeDuration = 0 end
			fadeTime += dt
			local progress = if fadeDuration == 0 then 1 else math.min(fadeTime / fadeDuration, 1)
			local eased = progress * progress * (3 - 2 * progress)
			opacity = fadeStart + (fadeGoal - fadeStart) * eased
			frame.ZIndex = options.ZIndex
			image.ZIndex = options.ZIndex
			image.ImageTransparency = 1 - opacity
			frame.Visible = positioned and opacity > 0

			if progress == 1 and goal == 0 then
				if not triggered then
					disconnect()
					MountedSource(false)
				elseif not visible then
					disconnect()
				end
			end
		end

		Vide.effect(function()
			args.Trigger()
			args.Visible()
			args.Parent()
			args.Direction()
			args.Options()
			args.InstantMove()
			args.InstantVisibility()
			if not connection then connection = RunService.Heartbeat:Connect(step) end
			step(0)
		end)

		return frame
	end)
end
