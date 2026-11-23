local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextSizing = require(ReplicatedStorage.SourceCode.Core.Ui.Utils.TextSizing)

export type Target = GuiObject | (() -> GuiObject?)
export type Args = {
	TargetParent: Target?,
	Parent: Instance?,
	Mult: number?,
	Corner: UDim?,
	Transparency: number?,
	Color: Color3?,
	Thickness: number?,
	MoveDuration: number?,
	FadeInDuration: number?,
	FadeOutDuration: number?,
	Visible: boolean?,
	ZIndex: number?,
	Name: string?,
}

export type Controller = {
	Frame: Frame,
	Stroke: UIStroke,
	Corner: UICorner,
	Move: (self: Controller, target: Target?, instant: boolean?) -> Controller,
	SetTarget: (self: Controller, target: Target?, instant: boolean?) -> Controller,
	SetParent: (self: Controller, parent: Instance?) -> Controller,
	Show: (self: Controller, instant: boolean?) -> Controller,
	Hide: (self: Controller, instant: boolean?) -> Controller,
	SetVisible: (self: Controller, visible: boolean, instant: boolean?) -> Controller,
	Configure: (self: Controller, args: Args) -> Controller,
	GetTarget: (self: Controller) -> GuiObject?,
	IsVisible: (self: Controller) -> boolean,
	IsDestroyed: (self: Controller) -> boolean,
	Destroy: (self: Controller, instant: boolean?) -> Controller,
}

return function(args: Args?): Controller
	local config: Args = args or {}
	local options = {
		Mult = 1.1,
		Corner = UDim.new(0, 12),
		Transparency = 0.35,
		Color = Color3.new(0, 0, 0),
		Thickness = 10000,
		MoveDuration = 0.3,
		FadeInDuration = 0.25,
		FadeOutDuration = 0.25,
		ZIndex = 100,
		Name = "SpotLight",
	}
	local targetProvider = config.TargetParent
	local parentOverride = config.Parent
	local wantedVisible = config.Visible ~= false
	local destroying = false
	local destroyed = false
	local connection: RBXScriptConnection? = nil
	local positioned = false
	local snap = false
	local screenCenter = Vector2.zero
	local screenSize = Vector2.zero
	local angle = 0
	local opacity = 0
	local fadeStart = 0
	local fadeGoal = 0
	local fadeTime = 0
	local fadeDuration = 0
	local nextFadeDuration: number? = nil
	local currentTarget: GuiObject? = nil
	local resolveWarning = false
	local api: Controller
	local frame: Frame
	local corner: UICorner
	local stroke: UIStroke
	local layoutContainer: Folder? = nil

	local function validate(values)
		for _, key in { "Mult", "Thickness", "MoveDuration", "FadeInDuration", "FadeOutDuration", "Transparency", "ZIndex" } do
			local value = values[key]
			if value ~= nil then
				assert(type(value) == "number" and value == value and math.abs(value) < math.huge, key .. " must be a finite number")
				assert(value >= 0 and (key ~= "Mult" or value > 0), key .. " is out of range")
				assert(key ~= "Transparency" or value <= 1, "Transparency must be between 0 and 1")
			end
		end
		assert(values.Corner == nil or typeof(values.Corner) == "UDim", "Corner must be a UDim")
		assert(values.Color == nil or typeof(values.Color) == "Color3", "Color must be a Color3")
		assert(values.Name == nil or type(values.Name) == "string", "Name must be a string")
		assert(values.Visible == nil or type(values.Visible) == "boolean", "Visible must be a boolean")
	end

	local function checkTarget(target)
		assert(target == nil or type(target) == "function" or (typeof(target) == "Instance" and target:IsA("GuiObject")), "TargetParent must be a GuiObject, function or nil")
	end

	local function checkParent(parent)
		assert(parent == nil or (typeof(parent) == "Instance" and (parent:IsA("GuiObject") or parent:IsA("LayerCollector") or parent:IsA("Folder"))), "Parent must be a GuiObject, LayerCollector, Folder or nil")
		assert(parent == nil or (parent ~= frame and (frame == nil or not parent:IsDescendantOf(frame))), "Parent cannot be the Spotlight or one of its descendants")
		assert(parent == nil or layoutContainer == nil or (parent ~= layoutContainer and not parent:IsDescendantOf(layoutContainer)), "Parent cannot be the Spotlight layout container or one of its descendants")
	end

	local function apply(values)
		validate(values)
		for key in options do
			if values[key] ~= nil then
				options[key] = values[key]
			end
		end
		frame.Name = options.Name
		if layoutContainer then
			layoutContainer.Name = options.Name .. "LayoutContainer"
		end
		frame.ZIndex = options.ZIndex
		corner.CornerRadius = options.Corner
		stroke.Color = options.Color
		stroke.Thickness = options.Thickness
	end

	validate(config)
	checkTarget(targetProvider)
	checkParent(parentOverride)
	frame = Instance.new("Frame")
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Active = false
	frame.Selectable = false
	frame.Visible = false
	corner = Instance.new("UICorner")
	corner.Parent = frame
	stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.BorderStrokePosition = Enum.BorderStrokePosition.Outer
	stroke.StrokeSizingMode = Enum.StrokeSizingMode.FixedSize
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Transparency = 1
	stroke.Parent = frame
	apply(config)

	local function disconnect()
		if connection then
			connection:Disconnect()
			connection = nil
		end
	end

	local destroyConnection
	local function dispose()
		if destroyed then
			return
		end
		destroyed = true
		disconnect()
		if destroyConnection then
			destroyConnection:Disconnect()
		end
		targetProvider = nil
		parentOverride = nil
		currentTarget = nil
		frame:Destroy()
		if layoutContainer then
			layoutContainer:Destroy()
			layoutContainer = nil
		end
	end

	destroyConnection = frame.Destroying:Connect(dispose)

	local function resolve()
		local target = targetProvider
		if type(target) == "function" then
			local success, result = pcall(target)
			if not success then
				if not resolveWarning then
					warn("[SpotLight] TargetParent: " .. tostring(result))
					resolveWarning = true
				end
				return nil
			end
			target = result
		end
		if typeof(target) ~= "Instance" or not target:IsA("GuiObject") or target.Parent == nil then
			return nil
		end
		resolveWarning = false
		local ancestor: Instance? = target
		while ancestor do
			if ancestor:IsA("GuiObject") and not ancestor.Visible then
				return nil
			elseif ancestor:IsA("LayerCollector") and not ancestor.Enabled then
				return nil
			end
			ancestor = ancestor.Parent
		end
		return target
	end

	local function step(dt)
		local target = if destroying then nil else resolve()
		currentTarget = target
		if target then
			local parent = parentOverride or target.Parent
			if parent and parent ~= frame and not parent:IsDescendantOf(frame) then
				local center = target.AbsolutePosition + target.AbsoluteSize * 0.5
				local size = target.AbsoluteSize * options.Mult
				if not positioned or snap or options.MoveDuration == 0 then
					screenCenter = center
					screenSize = size
					angle = target.AbsoluteRotation
					positioned = true
					snap = false
				else
					local alpha = 1 - math.exp(-6 * dt / options.MoveDuration)
					screenCenter = screenCenter:Lerp(center, alpha)
					screenSize = screenSize:Lerp(size, alpha)
					angle += ((target.AbsoluteRotation - angle + 180) % 360 - 180) * alpha
				end
				local coordinateParent: Instance? = parent
				while coordinateParent and not coordinateParent:IsA("GuiBase2d") do
					coordinateParent = coordinateParent.Parent
				end
				if parent:FindFirstChildWhichIsA("UIGridStyleLayout") then
					if not layoutContainer then
						layoutContainer = Instance.new("Folder")
						layoutContainer.Name = options.Name .. "LayoutContainer"
					end
					layoutContainer.Parent = parent
					frame.Parent = layoutContainer
				else
					frame.Parent = parent
					if layoutContainer then
						layoutContainer:Destroy()
						layoutContainer = nil
					end
				end
				local origin = Vector2.zero
				local rotation = 0
				local scale = TextSizing.GetScale(parent)
				local localCenter = screenCenter
				if coordinateParent then
					origin = coordinateParent.AbsolutePosition
				end
				if coordinateParent and coordinateParent:IsA("GuiObject") then
					rotation = coordinateParent.AbsoluteRotation
					local pivot = origin + coordinateParent.AbsoluteSize * 0.5
					local offset = screenCenter - pivot
					local radians = math.rad(-rotation)
					localCenter = pivot + Vector2.new(offset.X * math.cos(radians) - offset.Y * math.sin(radians), offset.X * math.sin(radians) + offset.Y * math.cos(radians))
				end
				local position = (localCenter - origin) / scale
				if coordinateParent and coordinateParent:IsA("ScrollingFrame") then
					position += coordinateParent.CanvasPosition / scale
				end
				frame.Position = UDim2.fromOffset(position.X, position.Y)
				frame.Size = UDim2.fromOffset(screenSize.X / scale, screenSize.Y / scale)
				frame.Rotation = angle - rotation
			end
		end
		local goal = if wantedVisible and target and not destroying then 1 - options.Transparency else 0
		if goal ~= fadeGoal or nextFadeDuration ~= nil then
			fadeStart = opacity
			fadeGoal = goal
			fadeTime = 0
			fadeDuration = nextFadeDuration or (if goal > opacity then options.FadeInDuration else options.FadeOutDuration)
			nextFadeDuration = nil
		end
		fadeTime += dt
		local progress = if fadeDuration == 0 then 1 else math.min(fadeTime / fadeDuration, 1)
		local eased = progress * progress * (3 - 2 * progress)
		opacity = fadeStart + (fadeGoal - fadeStart) * eased
		stroke.Transparency = 1 - opacity
		frame.Visible = positioned and opacity > 0
		if progress == 1 and goal == 0 then
			if destroying then
				dispose()
			elseif not wantedVisible then
				disconnect()
			end
		end
	end

	local function wake()
		if not connection and not destroyed then
			connection = RunService.RenderStepped:Connect(step)
		end
	end

	local function active()
		return not destroyed and not destroying
	end

	api = {
		Frame = frame,
		Stroke = stroke,
		Corner = corner,
		Move = function(self, target: Target?, instant: boolean?)
			if not active() then return self end
			checkTarget(target)
			targetProvider = target
			resolveWarning = false
			snap = instant == true
			if wantedVisible then wake() end
			return self
		end,
		SetTarget = function(self, target: Target?, instant: boolean?)
			return self:Move(target, instant)
		end,
		SetParent = function(self, parent: Instance?)
			if not active() then return self end
			checkParent(parent)
			parentOverride = parent
			if wantedVisible then wake() end
			return self
		end,
		Show = function(self, instant: boolean?)
			if not active() then return self end
			wantedVisible = true
			nextFadeDuration = if instant then 0 else options.FadeInDuration
			wake()
			step(0)
			return self
		end,
		Hide = function(self, instant: boolean?)
			if not active() then return self end
			wantedVisible = false
			nextFadeDuration = if instant then 0 else options.FadeOutDuration
			wake()
			step(0)
			return self
		end,
		SetVisible = function(self, visible: boolean, instant: boolean?)
			return if visible then self:Show(instant) else self:Hide(instant)
		end,
		Configure = function(self, values: Args)
			if not active() then return self end
			validate(values)
			if values.TargetParent ~= nil then checkTarget(values.TargetParent) end
			if values.Parent ~= nil then checkParent(values.Parent) end
			apply(values)
			if values.TargetParent ~= nil then self:Move(values.TargetParent) end
			if values.Parent ~= nil then self:SetParent(values.Parent) end
			if values.Visible ~= nil then self:SetVisible(values.Visible) end
			if wantedVisible then wake() end
			return self
		end,
		GetTarget = function(_self)
			return currentTarget
		end,
		IsVisible = function(_self)
			return not destroyed and frame.Visible
		end,
		IsDestroyed = function(_self)
			return destroyed
		end,
		Destroy = function(self, instant: boolean?)
			if destroyed then return self end
			if instant then
				dispose()
			elseif not destroying then
				destroying = true
				wantedVisible = false
				nextFadeDuration = options.FadeOutDuration
				wake()
				step(0)
			end
			return self
		end,
	}
	if wantedVisible then
		wake()
		step(0)
	end
	return api
end
