local Config = require(game:GetService("ReplicatedStorage").SourceCode.Core.Configs.Game.InventoryCustomization)
local SlotConfig = Config.Slot

local ContextActionService = game:GetService("ContextActionService")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local VRService = game:GetService("VRService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local PlayerGui: Instance = Players.LocalPlayer:WaitForChild("PlayerGui")
local BackpackScript = {}

BackpackScript.OpenClose = nil :: any
BackpackScript.IsOpen = false :: boolean
BackpackScript.StateChanged = Instance.new("BindableEvent") :: BindableEvent

BackpackScript.ModuleName = "Backpack" :: string
BackpackScript.KeepVRTopbarOpen = true :: boolean
BackpackScript.VRIsExclusive = true :: boolean
BackpackScript.VRClosesNonExclusive = true :: boolean

BackpackScript.BackpackEmpty = Instance.new("BindableEvent") :: BindableEvent
BackpackScript.BackpackEmpty.Name = "BackpackEmpty"

BackpackScript.BackpackItemAdded = Instance.new("BindableEvent") :: BindableEvent
BackpackScript.BackpackItemAdded.Name = "BackpackAdded"

BackpackScript.BackpackItemRemoved = Instance.new("BindableEvent") :: BindableEvent
BackpackScript.BackpackItemRemoved.Name = "BackpackRemoved"


require(script.Attribution)

local PREFERRED_TRANSPARENCY: number = GuiService.PreferredTransparency or 1

local BACKGROUND_TRANSPARENCY: number = Config.BackgroundTransparencyDefault * PREFERRED_TRANSPARENCY
local SLOT_LOCKED_TRANSPARENCY: number = SlotConfig.LockedTransparency * PREFERRED_TRANSPARENCY
local HeaderTotalHeight: number = Config.InventoryHeaderSize -- valore calcolato dinamicamente
local SEARCH_BACKGROUND_TRANSPARENCY: number = Config.SearchBackgroundTransparencyDefault * PREFERRED_TRANSPARENCY
local ZERO_KEY_VALUE: number = Enum.KeyCode.Zero.Value


local GAMEPAD_INPUT_TYPES: { [Enum.UserInputType]: boolean } = {
	[Enum.UserInputType.Gamepad1] = true,
	[Enum.UserInputType.Gamepad2] = true,
	[Enum.UserInputType.Gamepad3] = true,
	[Enum.UserInputType.Gamepad4] = true,
	[Enum.UserInputType.Gamepad5] = true,
	[Enum.UserInputType.Gamepad6] = true,
	[Enum.UserInputType.Gamepad7] = true,
	[Enum.UserInputType.Gamepad8] = true,
}

local BackpackEnabled: boolean = true

local Icon: any = require(script.Parent.topbarplus)

local inventoryIcon: any = Icon.new()
	:setName("Inventory")
	:setImage(Config.TopbarOpenImage, "Selected")
	:setImage(Config.TopbarClosedImage, "Deselected")
	:setImageScale(1)
	:setCaption(Config.TopbarCaption)
	:bindToggleKey(Config.ToggleInventoryKey)
	:autoDeselect(false)
	:setOrder(-1)

inventoryIcon.toggled:Connect(function(selected: boolean): ()
	if selected ~= inventoryIcon.isSelected or selected == BackpackScript.IsOpen then return end
	if not GuiService.MenuIsOpen and BackpackScript.OpenClose then
		BackpackScript.OpenClose()
	end
	if inventoryIcon.isSelected ~= BackpackScript.IsOpen then
		if BackpackScript.IsOpen then
			inventoryIcon:select()
		else
			inventoryIcon:deselect()
		end
	end
end)
local BackpackGui: ScreenGui = Instance.new("ScreenGui")
BackpackGui.DisplayOrder = 120
BackpackGui.IgnoreGuiInset = true
BackpackGui.ResetOnSpawn = false
BackpackGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
BackpackGui.Name = "BackpackGui"
BackpackGui.Parent = PlayerGui

local GamepadActionsBound: boolean = false

local Player: Player = Players.LocalPlayer

local MainFrame: Frame = nil
local HotbarFrame: Frame = nil
local InventoryFrame: Frame = nil
local VRInventorySelector: any = nil
local ScrollClipGroup: CanvasGroup = nil
local ScrollingFrame: ScrollingFrame = nil
local UIGridFrame: Frame = nil
local UIGridLayout: UIGridLayout = nil
local ScrollUpInventoryButton: any = nil
local BackpackTitle: TextLabel = nil

local ScrollDownInventoryButton: any = nil
local changeToolFunc: any = nil

local Character: Model = Player.Character or Player.CharacterAdded:Wait()
local Humanoid: any = Character:WaitForChild("Humanoid")
local Backpack: Instance = Player:WaitForChild("Backpack")

local Slots = {}
local LowestEmptySlot: any = nil
local SlotsByTool = {}
local HotkeyFns = {}
local Dragging: { boolean } = {}
local FullHotbarSlots: number = 0
local ActiveHopper = nil
local StarterToolFound: boolean = false
local WholeThingEnabled: boolean = false
local TextBoxFocused: boolean = false
local ViewingSearchResults: boolean = false

local CharConns: { RBXScriptConnection } = {}
local GamepadEnabled: boolean = false

local IsVR: boolean = VRService.VREnabled
local NumberOfHotbarSlots: number = Config.HotbarSlotCount
local NumberOfInventoryRows: number = Config.InventoryRowsFull
local BackpackPanel = nil
local lastEquippedSlot: any = nil

local function EvaluateBackpackPanelVisibility(enabled: boolean): boolean
	return enabled and inventoryIcon.enabled and BackpackEnabled and VRService.VREnabled
end

local function ShowVRBackpackPopup(): ()
	if BackpackPanel and EvaluateBackpackPanelVisibility(true) then
		BackpackPanel:ForceShowForSeconds(2)
	end
end

local CollectionService = game:GetService("CollectionService")

local function StyleTextLabel(label: TextLabel, weight: Enum.FontWeight?, strokeThickness: number?): TextLabel
	label.FontFace =
		Config.LabelFont
	label.TextStrokeTransparency = Config.TextStrokeTransparency
	label.TextStrokeColor3 = Config.TextStrokeColor

	local stroke: UIStroke? = label:FindFirstChildOfClass("UIStroke")
	if not stroke then
		stroke = Instance.new("UIStroke")
		stroke.Parent = label
	end
	stroke.Thickness = Config.TextStrokeThickness
	stroke:SetAttribute("FROMINVTextLabel", true)
	CollectionService:AddTag(stroke, "ScaleUIStroke")

	return label
end

local function FindLowestEmpty(): number?
	for i: number = 1, NumberOfHotbarSlots do
		local slot: any = Slots[i]
		if not slot.Tool then
			return slot
		end
	end
	return nil
end

local function isInventoryEmpty(): boolean
	for i: number = NumberOfHotbarSlots + 1, #Slots do
		local slot: any = Slots[i]
		if slot and slot.Tool then
			return false
		end
	end
	return true
end

BackpackScript.IsInventoryEmpty = isInventoryEmpty

local function UseGazeSelection(): boolean
	return false
end

local backpackButton: TextButton?
local interfaceScale: UIScale
local panelScale = Instance.new("UIScale")
local extraSlotScale = Instance.new("NumberValue")
extraSlotScale.Value = Config.ExtraSlotClosedScale
local showExtraSlots = false

local function AdjustHotbarFrames(): ()
	local inventoryOpen = showExtraSlots
	local visualTotal: number = inventoryOpen and NumberOfHotbarSlots or FullHotbarSlots
	local visualIndex = backpackButton and 1 or 0
	visualTotal += visualIndex
	if backpackButton then
		backpackButton.Position = UDim2.fromOffset(
			HotbarFrame.Size.X.Offset / 2 - (visualTotal - 1) * (SlotConfig.Size + SlotConfig.Spacing) / 2,
			SlotConfig.Spacing + SlotConfig.Size / 2
		)
	end

	for i: number = 1, NumberOfHotbarSlots do
		local slot: any = Slots[i]
		if slot.Tool or inventoryOpen then
			visualIndex = visualIndex + 1
			slot:Readjust(visualIndex, visualTotal)
			slot.Frame.Visible = true
		else
			slot.Frame.Visible = false
		end
	end
end

local function UpdateScrollingFrameCanvasSize(): ()
	if UIGridLayout then
		ScrollingFrame.CanvasSize = UDim2.fromOffset(0, math.max(0, UIGridLayout.AbsoluteCellCount.Y * (UIGridLayout.CellSize.Y.Offset + SlotConfig.Spacing) - SlotConfig.Spacing) + Config.GridPadding + 20)
	end
end
local function AdjustInventoryFrames(): ()
	for i: number = NumberOfHotbarSlots + 1, #Slots do
		local slot: any = Slots[i]
		slot.Frame.LayoutOrder = slot.Index
		slot.Frame.Visible = (slot.Tool ~= nil)
	end
	UpdateScrollingFrameCanvasSize()
end

local function UpdateBackpackLayout(): ()
	HotbarFrame.Size = UDim2.new(
		0,
		SlotConfig.Spacing + ((NumberOfHotbarSlots + (backpackButton and 1 or 0)) * (SlotConfig.Size + SlotConfig.Spacing)),
		0,
		SlotConfig.Spacing + SlotConfig.Size + SlotConfig.Spacing
	)
	HotbarFrame.Position = UDim2.new(0.5, -HotbarFrame.Size.X.Offset / 2, 1, -HotbarFrame.Size.Y.Offset)
	InventoryFrame.Size = UDim2.new(
		0,
		HotbarFrame.Size.X.Offset,
		0,
		(HotbarFrame.Size.Y.Offset * NumberOfInventoryRows)
			+ Config.InventoryHeaderSize
			+ (IsVR and 2 * Config.InventoryArrowsBufferVr or 0)
	)
	InventoryFrame.Position = UDim2.new(
		0.5,
		0,
		1,
		HotbarFrame.Position.Y.Offset
	)

	-- Calcola l'altezza reale occupata da titolo e barra di ricerca
	local titleBottom: number = Config.BackpackTitleOffset.Y.Offset
		+ Config.BackpackTitleSize * 1.3

	local searchBottom: number = Config.SearchTopOffset + Config.SearchHeightPixels

	HeaderTotalHeight = math.max(titleBottom, searchBottom, Config.InventoryHeaderSize) + 10 -- +10 di margine di sicurezza

	ScrollClipGroup.Size = UDim2.new(1, 0, 1, -HeaderTotalHeight - (IsVR and 2 * Config.InventoryArrowsBufferVr or 0))
	ScrollClipGroup.Position = UDim2.fromOffset(0, HeaderTotalHeight + (IsVR and Config.InventoryArrowsBufferVr or 0))
	AdjustHotbarFrames()
	AdjustInventoryFrames()
end

local function Clamp(low: number, high: number, num: number): number
	return math.min(high, math.max(low, num))
end

local function CheckBounds(guiObject: GuiObject, x: number, y: number): boolean
	local pos: Vector2 = guiObject.AbsolutePosition
	local size: Vector2 = guiObject.AbsoluteSize
	return (x > pos.X and x <= pos.X + size.X and y > pos.Y and y <= pos.Y + size.Y)
end

local function GetOffset(guiObject: GuiObject, point: Vector2): number
	local centerPoint: Vector2 = guiObject.AbsolutePosition + (guiObject.AbsoluteSize / 2)
	return (centerPoint - point).Magnitude
end

local function DisableActiveHopper(): ()
	ActiveHopper:ToggleSelect()
	SlotsByTool[ActiveHopper]:UpdateEquipView()
	ActiveHopper = nil :: any
end

local function UnequipAllTools(): ()
	if Humanoid then
		Humanoid:UnequipTools()
		if ActiveHopper then
			DisableActiveHopper()
		end
	end
end

local function EquipNewTool(tool: Tool): ()
	UnequipAllTools()
	Humanoid:EquipTool(tool)
end

local function IsEquipped(tool: Tool): boolean
	return tool and tool.Parent == Character
end

local function applyProperties(instance: any, properties)
	for name, value in pairs(properties) do
		instance[name] = value
	end
end

local function createSlotLabel(name: string, properties, parent: Frame): TextLabel
	local label = Instance.new("TextLabel")
	applyProperties(label, SlotConfig.Text)
	applyProperties(label, properties)
	label.Name = name
	label.Text = ""

	local stroke = Instance.new("UIStroke")
	applyProperties(stroke, SlotConfig.TextStroke)
	stroke.Parent = label
	label.Parent = parent
	return label
end

local function CreateSlotFrame(slotObject: any, index: number): (TextButton, ImageLabel, TextLabel, Frame, UIStroke, Frame)
	local SlotFrame = Instance.new("TextButton")
	SlotFrame.Name = tostring(index)
	if slotObject then
		CollectionService:AddTag(SlotFrame, "PopUp")
		SlotFrame:SetAttribute("FromInv", index)
	end
	SlotFrame.BackgroundColor3 = Config.BackgroundColor
	SlotFrame.BorderColor3 = SlotConfig.BorderColor
	SlotFrame.BackgroundTransparency = 1
	SlotFrame.Text = ""
	SlotFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	SlotFrame.BorderSizePixel = 0
	SlotFrame.Size = UDim2.fromOffset(SlotConfig.Size, SlotConfig.Size)
	SlotFrame.Active = true
	SlotFrame.Draggable = false

	local content = Instance.new("Frame")
	content.Name = "Content"
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(1, 1)
	content.Position = UDim2.fromScale(0.5, 0.5)
	content.AnchorPoint = Vector2.new(0.5, 0.5)
	content.Parent = SlotFrame

	local BackGround = Instance.new("Frame")
	applyProperties(BackGround, SlotConfig.Background)
	BackGround.Name = "BackGround"
	BackGround.Parent = content

	local Stroke = Instance.new("UIStroke")
	Stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	Stroke.StrokeSizingMode = Enum.StrokeSizingMode.FixedSize
	applyProperties(Stroke, SlotConfig.Stroke)
	Stroke.Parent = BackGround

	if slotObject then
		SlotFrame.MouseButton1Click:Connect(function()
			changeSlot(slotObject)
		end)
	end

	if SlotConfig.Hover.Enabled then
		local HoverScale = Instance.new("UIScale")
		HoverScale.Name = "HoverScale"
		HoverScale.Scale = 1
		HoverScale.Parent = content

		local isHovering = false

		local function TweenSlotScale(targetScale: number): ()
			TweenService:Create(
				HoverScale,
				SlotConfig.Hover.Tween,
				{ Scale = targetScale }
			):Play()
		end

		SlotFrame.MouseEnter:Connect(function(): ()
			isHovering = true
			TweenSlotScale(SlotConfig.Hover.Scale)
		end)

		SlotFrame.MouseLeave:Connect(function(): ()
			isHovering = false
			TweenSlotScale(1)
		end)

		SlotFrame.MouseButton1Down:Connect(function(): ()
			TweenSlotScale(SlotConfig.Hover.PressedScale)
		end)

		SlotFrame.MouseButton1Up:Connect(function(): ()
			TweenSlotScale(isHovering and SlotConfig.Hover.Scale or 1)
		end)
	end

	local slotCorner = Instance.new("UICorner")
	slotCorner.Name = "Corner"
	slotCorner.CornerRadius = SlotConfig.CornerRadius
	slotCorner.Parent = BackGround

	do
		local selectionObjectClipper = Instance.new("Frame")
		selectionObjectClipper.Name = "SelectionObjectClipper"
		selectionObjectClipper.BackgroundTransparency = 1
		selectionObjectClipper.Visible = false
		selectionObjectClipper.Parent = content

		local SelectionObj = Instance.new("ImageLabel")
		SelectionObj.Name = "Selector"
		SelectionObj.BackgroundTransparency = 1
		SelectionObj.Size = UDim2.fromScale(1, 1)
		SelectionObj.Image = Config.SelectionImage
		SelectionObj.ScaleType = Enum.ScaleType.Slice
		SelectionObj.SliceCenter = Rect.new(12, 12, 52, 52)
		SelectionObj.Parent = selectionObjectClipper
	end

	local ToolIcon = Instance.new("ImageLabel")
	ToolIcon.BackgroundTransparency = 1
	ToolIcon.Name = "Icon"
	applyProperties(ToolIcon, SlotConfig.Icon)
	ToolIcon.Parent = content

	local ToolIconCorner = Instance.new("UICorner")
	ToolIconCorner.Name = "Corner"
	ToolIconCorner.CornerRadius = SlotConfig.CornerRadius
	ToolIconCorner.Parent = ToolIcon

	local ToolName = createSlotLabel("ToolName", SlotConfig.ToolName, content)

	SlotFrame.LayoutOrder = index

	return SlotFrame, ToolIcon, ToolName, BackGround, Stroke, content
end

local function MakeSlot(parent: Instance, initIndex: number?): GuiObject
	local index: number = initIndex or (#Slots + 1)

	local slot: any = {}
	slot.Tool = nil :: any
	slot.Index = index :: number
	slot.Frame = nil :: any

	local SlotFrame: any = nil
	local content: Frame
	local FakeSlotFrame: Frame = nil
	local ToolIcon: ImageLabel = nil
	local ToolName: TextLabel = nil
	local ToolChangeConn: any = nil
	local HighlightFrame: any = nil
	local SelectionObj: ImageLabel = nil
	local BackGround: Frame = nil
	local EquipStroke: UIStroke = nil

	local ToolTip: TextLabel = nil
	local SlotNumber: TextLabel = nil
	local ViewportFrame: any = nil
	local ViewportCamera: any = nil

	local function buildViewport(tool: any): ()
		if ViewportFrame then
			ViewportFrame:Destroy()
			ViewportFrame = nil
			ViewportCamera = nil
			ToolIcon.Visible = true
			ToolName.Visible = true
		end
		if not tool then
			return
		end

		local offsetCF = tool:GetAttribute("Offset")
		if not (offsetCF and typeof(offsetCF) == "CFrame") then
			return
		end

		local vmName = tool:GetAttribute("ViewModelName")
		local vmFolder = ReplicatedStorage:FindFirstChild("Assets")
			and ReplicatedStorage.Assets:FindFirstChild("ViewModels")
		local vmTemplate = vmFolder and vmName and vmFolder:FindFirstChild(tostring(vmName))

		if not vmTemplate then
			warn("[Backpack] ViewModel non trovato: " .. tostring(vmName))
			return
		end

		ToolIcon.Visible = false
		ToolName.Visible = false

		ViewportFrame = Instance.new("ViewportFrame")
		ViewportFrame.Name = "VMViewport"
		ViewportFrame.BackgroundTransparency = 1
		ViewportFrame.Size = SlotConfig.Icon.Size
		ViewportFrame.Position = SlotConfig.Icon.Position
		ViewportFrame.AnchorPoint = SlotConfig.Icon.AnchorPoint
		ViewportFrame.ZIndex = 1
		applyProperties(ViewportFrame, SlotConfig.Preview)
		ViewportFrame.Parent = content
		local Corner = Instance.new("UICorner")
		Corner.CornerRadius = SlotConfig.CornerRadius
		Corner.Parent = ViewportFrame
		ViewportCamera = Instance.new("Camera")
		ViewportCamera.CFrame = offsetCF
		ViewportCamera.Parent = ViewportFrame
		ViewportFrame.CurrentCamera = ViewportCamera

		local vmClone = vmTemplate:Clone()
		if vmClone:IsA("Model") and vmClone.PrimaryPart then
			vmClone:PivotTo(CFrame.new(0, 0, 0))
		end
		vmClone.Parent = ViewportFrame
	end

	local AttributeLabels: { [string]: TextLabel } = {}
	local AttrChangedConns: { RBXScriptConnection } = {}

	local function clearAttributeLabels(): ()
		for _, label in pairs(AttributeLabels) do
			label:Destroy()
		end
		AttributeLabels = {}
		for _, conn in ipairs(AttrChangedConns) do
			conn:Disconnect()
		end
		AttrChangedConns = {}
	end

	local function buildAttributeLabels(tool: any): ()
		clearAttributeLabels()
		if not tool then
			return
		end

		for attrName, properties in pairs(SlotConfig.Attributes) do
			local function updateLabel()
				local value = tool:GetAttribute(attrName)
				local label = AttributeLabels[attrName]
				if value == nil then
					if label then
						label:Destroy()
						AttributeLabels[attrName] = nil
					end
					return
				end

				if not label then
					label = createSlotLabel("AttrLabel_" .. attrName, SlotConfig.AttributeLabel, content)
					applyProperties(label, properties)
					local corner = Instance.new("UICorner")
					corner.CornerRadius = SlotConfig.AttributeCornerRadius
					corner.Parent = label

					local padding = Instance.new("UIPadding")
					padding.PaddingLeft = UDim.new(0, SlotConfig.AttributePaddingX)
					padding.PaddingRight = padding.PaddingLeft
					padding.Parent = label
					AttributeLabels[attrName] = label
				end
				label.Text = tostring(value)
			end

			table.insert(AttrChangedConns, tool:GetAttributeChangedSignal(attrName):Connect(updateLabel))
			updateLabel()
		end
	end

	local function UpdateSlotFading(): ()
		SlotFrame.SelectionImageObject = nil

		SlotFrame.BackgroundTransparency = SLOT_LOCKED_TRANSPARENCY
	end

	function slot:Readjust(visualIndex: number, visualTotal: number): ...any
		local centered: number = HotbarFrame.Size.X.Offset / 2
		local sizePlus: number = SlotConfig.Spacing + SlotConfig.Size
		local midpointish: number = (visualTotal / 2) + 0.5
		local factor: number = visualIndex - midpointish
		SlotFrame.Position = UDim2.fromOffset(
			centered - (SlotConfig.Size / 2) + (sizePlus * factor) + (SlotConfig.Size / 2), -- +metà size X
			SlotConfig.Spacing + (SlotConfig.Size / 2) -- +metà size Y
		)
	end

	function slot:Fill(tool: Tool): ...any
		if not tool then
			return self:Clear()
		end

		if self.Tool and self.Tool ~= tool then
			if ToolChangeConn then
				ToolChangeConn:Disconnect()
				ToolChangeConn = nil
			end
			clearAttributeLabels()
			buildViewport(nil)
		end

		self.Tool = tool :: Tool
		if self.OpenScale then
			self.OpenScale.Scale = 1
		end

		if self.Index > NumberOfHotbarSlots then
			local cs = game:GetService("CollectionService")
			if cs:HasTag(SlotFrame, "PopUp") then
				cs:RemoveTag(SlotFrame, "PopUp")
			end
			cs:AddTag(SlotFrame, "PopUp")
		end

		local function assignToolData(): ()
			local icon: string = tool.TextureId
			ToolIcon.Image = icon

			if icon ~= "" then
				ToolName.Visible = false
			else
				ToolName.Visible = true
			end

			ToolName.Text = tool.Name

			if ToolTip and tool:IsA("Tool") then
				ToolTip.Text = tool.ToolTip
			end
		end

		assignToolData()
		buildViewport(tool)
		buildAttributeLabels(tool)

		if ToolChangeConn then
			ToolChangeConn:Disconnect()
			ToolChangeConn = nil
		end

		ToolChangeConn = tool.Changed:Connect(function(property: string): ()
			if property == "TextureId" or property == "Name" or property == "ToolTip" then
				assignToolData()
			end

			if property == "Offset" or property == "ViewModelName" then
				buildViewport(tool)
			end
		end)

		local hotbarSlot: boolean = (self.Index <= NumberOfHotbarSlots)
		local inventoryOpen: boolean = BackpackScript.IsOpen

		if (not hotbarSlot or inventoryOpen) and not UserInputService.VREnabled then
			SlotFrame.Draggable = true
		end

		self:UpdateEquipView()

		if hotbarSlot then
			FullHotbarSlots = FullHotbarSlots + 1

			if WholeThingEnabled and FullHotbarSlots >= 1 and not GamepadActionsBound then
				GamepadActionsBound = true
				ContextActionService:BindAction(
					"BackpackHotbarEquip",
					changeToolFunc,
					false,
					Enum.KeyCode.ButtonL1,
					Enum.KeyCode.ButtonR1
				)
			end
		end

		SlotsByTool[tool] = self
		LowestEmptySlot = FindLowestEmpty()
	end

	function slot:Clear(): ...any
		if not self.Tool then
			return
		end

		if ToolChangeConn then
			ToolChangeConn:Disconnect()
			ToolChangeConn = nil
		end

		clearAttributeLabels()
		buildViewport(nil)
		ToolIcon.Visible = true
		ToolName.Visible = false

		ToolIcon.Image = ""
		ToolName.Text = ""
		if ToolTip then
			ToolTip.Text = ""
			ToolTip.Visible = false
		end
		SlotFrame.Draggable = false

		self:UpdateEquipView(true)

		if self.Index <= NumberOfHotbarSlots then
			FullHotbarSlots = FullHotbarSlots - 1
			if FullHotbarSlots < 1 then
				GamepadActionsBound = false
				ContextActionService:UnbindAction("BackpackHotbarEquip")
			end
		end

		SlotsByTool[self.Tool] = nil
		self.Tool = nil
		if self.OpenScale then
			self.OpenScale.Scale = extraSlotScale.Value
		end
		LowestEmptySlot = FindLowestEmpty()
	end

	function slot:UpdateEquipView(unequippedOverride: boolean?): ...any
		local override = unequippedOverride or false

		-- Cerchiamo il bordo ORIGINALE dello slot (usiamo FindFirstChildOfClass per sicurezza)
		local NativeStroke = SlotFrame:FindFirstChildOfClass("UIStroke")

		if not override and IsEquipped(self.Tool) then
			lastEquippedSlot = slot

			if SlotConfig.UseLegacyEquipBorder == false then
				if NativeStroke and NativeStroke ~= HighlightFrame then
					NativeStroke.Enabled = false
				end
			end

			if BackGround then
				BackGround.BackgroundColor3 = SlotConfig.EquippedBackgroundColor
			end
			if EquipStroke then
				EquipStroke.Color = SlotConfig.EquippedStrokeColor
			end
		else
			-- Riaccendiamo semplicemente il bordo originale, che è rimasto al suo posto sicuro
			if NativeStroke then
				NativeStroke.Enabled = true
			end

			if BackGround then
				BackGround.BackgroundColor3 = SlotConfig.Background.BackgroundColor3
			end
			if EquipStroke then
				EquipStroke.Color = SlotConfig.Stroke.Color
			end
		end

		UpdateSlotFading()
	end
	function slot:IsEquipped(): boolean
		return IsEquipped(self.Tool)
	end

	function slot:Delete(): ...any
		SlotFrame:Destroy()
		table.remove(Slots, self.Index)
		local newSize: number = #Slots

		for slotIndex: number = self.Index :: number, newSize :: number do
			Slots[slotIndex]:SlideBack()
		end

		UpdateScrollingFrameCanvasSize()
	end

	function slot:Swap(targetSlot: any): ...any
		local myTool: any = self.Tool
		local otherTool: any = targetSlot.Tool

		if ToolChangeConn then
			ToolChangeConn:Disconnect()
			ToolChangeConn = nil
		end

		self:Clear()
		targetSlot:Clear()

		if otherTool then
			self:Fill(otherTool)
		end
		if myTool then
			targetSlot:Fill(myTool)
		end
	end

	function slot:SlideBack(): ...any
		self.Index = self.Index - 1
		SlotFrame.Name = self.Index
		SlotFrame.LayoutOrder = self.Index
	end

	function slot:TurnNumber(on: boolean): ...any
		if SlotNumber then
			SlotNumber.Visible = on
		end
	end

	function slot:SetClickability(on: boolean): ...any
		if self.Tool then
			if UserInputService.VREnabled then
				SlotFrame.Draggable = false
			else
				SlotFrame.Draggable = not on
			end
			UpdateSlotFading()
		end
	end

	function slot:CheckTerms(terms: any): number
		local hits: number = 0
		local function checkEm(str: string, term: any): ()
			local _, n: number = str:lower():gsub(term, "")
			hits = hits + n
		end
		local tool: Tool = self.Tool
		if tool then
			for term: any in pairs(terms) do
				checkEm(ToolName.Text, term)
				if tool:IsA("Tool") then
					local toolTipText: string = ToolTip and ToolTip.Text or ""
					checkEm(toolTipText, term)
				end
			end
		end
		return hits
	end

	function slot:Select(): ...any
		local tool: Tool = slot.Tool
		if tool then
			if IsEquipped(tool) then
				UnequipAllTools()
			elseif tool.Parent == Backpack then
				EquipNewTool(tool)
			end
		end
	end

	SlotFrame, ToolIcon, ToolName, BackGround, EquipStroke, content = CreateSlotFrame(slot, index)
	slot.Frame = SlotFrame
	slot.Frame.LayoutOrder = slot.Index

	if index <= NumberOfHotbarSlots then
		ToolTip = createSlotLabel("ToolTip", SlotConfig.Tooltip, content)
		ToolTip.Visible = false

		local ToolTipCorner: UICorner = Instance.new("UICorner")
		ToolTipCorner.Name = "Corner"
		ToolTipCorner.CornerRadius = SlotConfig.TooltipCornerRadius
		ToolTipCorner.Parent = ToolTip

		local ToolTipPadding: UIPadding = Instance.new("UIPadding")
		ToolTipPadding.PaddingLeft = UDim.new(0, SlotConfig.TooltipPadding)
		ToolTipPadding.PaddingRight = UDim.new(0, SlotConfig.TooltipPadding)
		ToolTipPadding.PaddingTop = UDim.new(0, SlotConfig.TooltipPadding)
		ToolTipPadding.PaddingBottom = UDim.new(0, SlotConfig.TooltipPadding)
		ToolTipPadding.Parent = ToolTip
		SlotFrame.MouseEnter:Connect(function(): ()
			if ToolTip.Text ~= "" then
				ToolTip.Visible = true
			end
		end)
		SlotFrame.MouseLeave:Connect(function(): ()
			ToolTip.Visible = false
		end)

		function slot:MoveToInventory(): ...any
			if slot.Index <= NumberOfHotbarSlots then
				local tool: any = slot.Tool
				self:Clear()
				clearAttributeLabels()
				local newSlot: any = MakeSlot(UIGridFrame)
				newSlot:Fill(tool)

				if IsEquipped(tool) then
					UnequipAllTools()
				end
				if ViewingSearchResults then
					newSlot.Frame.Visible = false
					newSlot.Frame.Parent = InventoryFrame
				end
			end
		end

		if index < 10 or index == NumberOfHotbarSlots then
			local slotNum: number = (index < 10) and index or 0
			SlotNumber = createSlotLabel("Number", SlotConfig.Number, content)
			SlotNumber.Text = tostring(slotNum)
			SlotNumber.Visible = false
			HotkeyFns[ZERO_KEY_VALUE + slotNum] = slot.Select
		end
	end

	do
		local startPoint: UDim2 = SlotFrame.Position
		local lastUpTime: number = 0
		local startParent: any = nil

		SlotFrame.DragBegin:Connect(function(dragPoint: UDim2): ()
			Dragging[SlotFrame] = true
			startPoint = dragPoint
			SlotFrame.BorderSizePixel = 2
			inventoryIcon:lock()

			startParent = SlotFrame.Parent

			if startParent == UIGridFrame then
				local newPosition: UDim2 = UDim2.new(
					0,
					(SlotFrame.AbsolutePosition.X - MainFrame.AbsolutePosition.X + SlotFrame.AbsoluteSize.X / 2) / interfaceScale.Scale, -- +metà size
					0,
					(SlotFrame.AbsolutePosition.Y - MainFrame.AbsolutePosition.Y + SlotFrame.AbsoluteSize.Y / 2) / interfaceScale.Scale -- +metà size
				)
				SlotFrame.Parent = MainFrame
				SlotFrame.Position = newPosition

				FakeSlotFrame = Instance.new("Frame")
				FakeSlotFrame.Name = "FakeSlot"

				FakeSlotFrame.LayoutOrder = SlotFrame.LayoutOrder
				FakeSlotFrame.Size = SlotFrame.Size
				FakeSlotFrame.BackgroundTransparency = 1
				FakeSlotFrame.Parent = UIGridFrame
			end

			SlotFrame.ZIndex = 10

		end)

		SlotFrame.DragStopped:Connect(function(x: number, y: number): ()
			if FakeSlotFrame then
				FakeSlotFrame:Destroy()
			end

			local now: number = os.clock()

			SlotFrame.Position = startPoint
			SlotFrame.Parent = startParent

			SlotFrame.BorderSizePixel = 0
			inventoryIcon:unlock()

			SlotFrame.ZIndex = 1

			Dragging[SlotFrame] = nil

			if not slot.Tool then
				return
			end

			if CheckBounds(InventoryFrame, x, y) then
				if slot.Index <= NumberOfHotbarSlots then
					slot:MoveToInventory()
				end
				if slot.Index > NumberOfHotbarSlots and now - lastUpTime < Config.DoubleClickTime then
					if LowestEmptySlot then
						local myTool: any = slot.Tool
						slot:Clear()
						LowestEmptySlot:Fill(myTool)
						slot:Delete()
					end
					now = 0
				end
			elseif backpackButton and CheckBounds(backpackButton, x, y) then
				return
			elseif CheckBounds(HotbarFrame, x, y) then
				local closest: { number } = { math.huge, nil :: any }
				for i: number = 1, NumberOfHotbarSlots do
					local otherSlot: any = Slots[i]
					local offset: number = GetOffset(otherSlot.Frame, Vector2.new(x, y))
					if offset < closest[1] then
						closest = { offset, otherSlot }
					end
				end
				local closestSlot: any = closest[2]
				if closestSlot ~= slot then
					slot:Swap(closestSlot)
					if slot.Index > NumberOfHotbarSlots then
						local tool: Tool = slot.Tool
						if not tool then
							slot:Delete()
						else
							if IsEquipped(tool) then
								UnequipAllTools()
							end
							if ViewingSearchResults then
								slot.Frame.Visible = false
								slot.Frame.Parent = InventoryFrame
							end
						end
					end
				end
			else
				if slot.Index <= NumberOfHotbarSlots then
					slot:MoveToInventory()
				end
			end

			lastUpTime = now
		end)
	end

	SlotFrame.Parent = parent
	Slots[index] = slot

	if index > NumberOfHotbarSlots then
		UpdateScrollingFrameCanvasSize()

		if BackpackScript.IsOpen and not ViewingSearchResults then
			local offset: number = ScrollingFrame.AbsoluteCanvasSize.Y - ScrollingFrame.AbsoluteWindowSize.Y
			ScrollingFrame.CanvasPosition = Vector2.new(0, math.max(0, offset))
		end
	end

	return slot
end

local function OnChildAdded(child: Instance): ()
	if not child:IsA("Tool") and not child:IsA("HopperBin") then
		if child:IsA("Humanoid") and child.Parent == Character then
			Humanoid = child
		end
		return
	end
	local tool: any = child

	if tool.Parent == Character then
		ShowVRBackpackPopup()
	end

	if ActiveHopper and tool.Parent == Character then
		DisableActiveHopper()
	end

	if not StarterToolFound and tool.Parent == Character and not SlotsByTool[tool] then
		local starterGear: Instance? = Player:FindFirstChild("StarterGear")
		if starterGear then
			if starterGear:FindFirstChild(tool.Name) then
				StarterToolFound = true
				local slot: any = LowestEmptySlot or MakeSlot(UIGridFrame)
				for i: number = slot.Index, 1, -1 do
					local curr = Slots[i]
					local pIndex: number = i - 1
					if pIndex > 0 then
						local prev = Slots[pIndex]
						prev:Swap(curr)
					else
						curr:Fill(tool)
					end
				end

				for _, children: Instance in pairs(Character:GetChildren()) do
					if children:IsA("Tool") and children ~= tool then
						children.Parent = Backpack
					end
				end
				AdjustHotbarFrames()
				return
			end
		end
	end

	local slot: any = SlotsByTool[tool]
	if slot then
		slot:UpdateEquipView()
	else
		slot = LowestEmptySlot or MakeSlot(UIGridFrame)
		slot:Fill(tool)
		if slot.Index <= NumberOfHotbarSlots and not BackpackScript.IsOpen then
			AdjustHotbarFrames()
		end
		if tool:IsA("HopperBin") then
			if tool.Active then
				UnequipAllTools()
				ActiveHopper = tool
			end
		end
	end

	BackpackScript.BackpackItemAdded:Fire()
end

local function OnChildRemoved(child: Instance): ()
	if not child:IsA("Tool") and not child:IsA("HopperBin") then
		return
	end
	local tool: Tool | any = child

	ShowVRBackpackPopup()

	local newParent: any = tool.Parent
	if newParent == Character or newParent == Backpack then
		return
	end

	local slot: any = SlotsByTool[tool]
	if slot then
		slot:Clear()
		if slot.Index > NumberOfHotbarSlots then
			slot:Delete()
		elseif not BackpackScript.IsOpen then
			AdjustHotbarFrames()
		end
	end

	if tool :: any == ActiveHopper then
		ActiveHopper = nil :: any
	end

	BackpackScript.BackpackItemRemoved:Fire()
	if isInventoryEmpty() then
		BackpackScript.BackpackEmpty:Fire()
	end
end

local function OnCharacterAdded(character: Model): ()
	for i: number = #Slots, 1, -1 do
		local slot = Slots[i]
		if slot.Tool then
			slot:Clear()
		end
		if i > NumberOfHotbarSlots then
			slot:Delete()
		end
	end
	ActiveHopper = nil :: any

	for _, conn: RBXScriptConnection in pairs(CharConns) do
		conn:Disconnect()
	end
	CharConns = {}

	Character = character
	table.insert(CharConns, character.ChildRemoved:Connect(OnChildRemoved))
	table.insert(CharConns, character.ChildAdded:Connect(OnChildAdded))
	for _, child: Instance in pairs(character:GetChildren()) do
		OnChildAdded(child)
	end

	Backpack = Player:WaitForChild("Backpack")
	table.insert(CharConns, Backpack.ChildRemoved:Connect(OnChildRemoved))
	table.insert(CharConns, Backpack.ChildAdded:Connect(OnChildAdded))
	for _, child: Instance in pairs(Backpack:GetChildren()) do
		OnChildAdded(child)
	end

	AdjustHotbarFrames()
end

local function OnInputBegan(input: InputObject, isProcessed: boolean): ()
	local ChatInputBarConfiguration =
		TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration") :: ChatInputBarConfiguration

	if
		input.UserInputType == Enum.UserInputType.Keyboard
		and not TextBoxFocused
		and not ChatInputBarConfiguration.IsFocused
		and (WholeThingEnabled or input.KeyCode.Value == Config.DropHotkeyValue)
	then
		local hotkeyBehavior: any = HotkeyFns[input.KeyCode.Value]
		if hotkeyBehavior then
			hotkeyBehavior(isProcessed)
		end
	end

	local inputType: Enum.UserInputType = input.UserInputType
	if not isProcessed then
		if inputType == Enum.UserInputType.MouseButton1 or inputType == Enum.UserInputType.Touch then
			if BackpackScript.IsOpen then
				inventoryIcon:deselect()
			end
		end
	end
end

local function updateSlotNumbers()
	local visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	for i = 1, NumberOfHotbarSlots do
		Slots[i]:TurnNumber(visible and SlotConfig.Number.Visible ~= false)
	end
end

local lastChangeToolInputObject: InputObject = nil
local lastChangeToolInputTime: number = nil
local maxEquipDeltaTime: number = 0.06
local noOpFunc = function() end

function unbindAllGamepadEquipActions(): ()
	ContextActionService:UnbindAction("BackpackHasGamepadFocus")
	ContextActionService:UnbindAction("BackpackCloseInventory")
end

changeToolFunc = function(actionName: string, inputState: Enum.UserInputState, inputObject: InputObject): ()
	if inputState ~= Enum.UserInputState.Begin then
		return
	end

	if lastChangeToolInputObject then
		if
			(
				lastChangeToolInputObject.KeyCode == Enum.KeyCode.ButtonR1
				and inputObject.KeyCode == Enum.KeyCode.ButtonL1
			)
			or (
				lastChangeToolInputObject.KeyCode == Enum.KeyCode.ButtonL1
				and inputObject.KeyCode == Enum.KeyCode.ButtonR1
			)
		then
			if (os.clock() - lastChangeToolInputTime) <= maxEquipDeltaTime then
				UnequipAllTools()
				lastChangeToolInputObject = inputObject
				lastChangeToolInputTime = os.clock()
				return
			end
		end
	end

	lastChangeToolInputObject = inputObject
	lastChangeToolInputTime = os.clock()

	task.delay(maxEquipDeltaTime, function(): ()
		if lastChangeToolInputObject ~= inputObject then
			return
		end

		local moveDirection: number = 0
		if inputObject.KeyCode == Enum.KeyCode.ButtonL1 then
			moveDirection = -1
		else
			moveDirection = 1
		end

		for i: number = 1, NumberOfHotbarSlots do
			local hotbarSlot: any = Slots[i]
			if hotbarSlot:IsEquipped() then
				local newSlotPosition: number = moveDirection + i
				local hitEdge: boolean = false
				if newSlotPosition > NumberOfHotbarSlots then
					newSlotPosition = 1
					hitEdge = true
				elseif newSlotPosition < 1 then
					newSlotPosition = NumberOfHotbarSlots
					hitEdge = true
				end

				local origNewSlotPos: number = newSlotPosition
				while not Slots[newSlotPosition].Tool do
					newSlotPosition = newSlotPosition + moveDirection
					if newSlotPosition == origNewSlotPos then
						return
					end

					if newSlotPosition > NumberOfHotbarSlots then
						newSlotPosition = 1
						hitEdge = true
					elseif newSlotPosition < 1 then
						newSlotPosition = NumberOfHotbarSlots
						hitEdge = true
					end
				end

				if hitEdge then
					UnequipAllTools()
					lastEquippedSlot = nil
				else
					Slots[newSlotPosition]:Select()
				end
				return
			end
		end

		if lastEquippedSlot and lastEquippedSlot.Tool then
			lastEquippedSlot:Select()
			return
		end

		local startIndex: number = moveDirection == -1 and NumberOfHotbarSlots or 1
		local endIndex: number = moveDirection == -1 and 1 or NumberOfHotbarSlots
		for i: number = startIndex, endIndex, moveDirection do
			if Slots[i].Tool then
				Slots[i]:Select()
				return
			end
		end
	end)
end

function getGamepadSwapSlot(): any
	for i: number = 1, #Slots do
		if Slots[i].Frame.BorderSizePixel > 0 then
			return Slots[i]
		end
	end
	return
end

function changeSlot(slot: any): ()
	local swapInVr: boolean = not VRService.VREnabled or BackpackScript.IsOpen

	if slot.Frame == GuiService.SelectedObject and swapInVr then
		local currentlySelectedSlot: any = getGamepadSwapSlot()

		if currentlySelectedSlot then
			currentlySelectedSlot.Frame.BorderSizePixel = 0
			if currentlySelectedSlot ~= slot then
				slot:Swap(currentlySelectedSlot)
				VRInventorySelector.SelectionImageObject.Visible = false

				if slot.Index > NumberOfHotbarSlots and not slot.Tool then
					if GuiService.SelectedObject == slot.Frame then
						GuiService.SelectedObject = currentlySelectedSlot.Frame
					end
					slot:Delete()
				end

				if currentlySelectedSlot.Index > NumberOfHotbarSlots and not currentlySelectedSlot.Tool then
					if GuiService.SelectedObject == currentlySelectedSlot.Frame then
						GuiService.SelectedObject = slot.Frame
					end
					currentlySelectedSlot:Delete()
				end
			end
		else
			local startSize: UDim2 = slot.Frame.Size
			local startPosition: UDim2 = slot.Frame.Position
			slot.Frame:TweenSizeAndPosition(
				startSize + Config.SelectionPulseSize,
				startPosition, -- prima era: startPosition - UDim2.fromOffset(5, 5)
				Config.SelectionPulseOutTween.EasingDirection,
				Config.SelectionPulseOutTween.EasingStyle,
				Config.SelectionPulseOutTween.Time,
				true,
				function(): ()
					slot.Frame:TweenSizeAndPosition(
						startSize,
						startPosition,
						Config.SelectionPulseReturnTween.EasingDirection,
						Config.SelectionPulseReturnTween.EasingStyle,
						Config.SelectionPulseReturnTween.Time,
						true
					)
				end
			)
			slot.Frame.BorderSizePixel = 3
			VRInventorySelector.SelectionImageObject.Visible = true
		end
	else
		slot:Select()
		VRInventorySelector.SelectionImageObject.Visible = false
	end
end

function vrMoveSlotToInventory(): ()
	if not VRService.VREnabled then
		return
	end

	local currentlySelectedSlot: any = getGamepadSwapSlot()
	if currentlySelectedSlot and currentlySelectedSlot.Tool then
		currentlySelectedSlot.Frame.BorderSizePixel = 0
		currentlySelectedSlot:MoveToInventory()
		VRInventorySelector.SelectionImageObject.Visible = false
	end
end

function enableGamepadInventoryControl(): ()
	local goBackOneLevel = function(): ()
		local selectedSlot: any = getGamepadSwapSlot()
		if selectedSlot then
			local selectedSlot: any = getGamepadSwapSlot()
			if selectedSlot then
				selectedSlot.Frame.BorderSizePixel = 0
				return
			end
		elseif BackpackScript.IsOpen then
			inventoryIcon:deselect()
		end
	end

	ContextActionService:BindAction("BackpackHasGamepadFocus", noOpFunc, false, Enum.UserInputType.Gamepad1)
	ContextActionService:BindAction(
		"BackpackCloseInventory",
		goBackOneLevel,
		false,
		Enum.KeyCode.ButtonB,
		Enum.KeyCode.ButtonStart
	)

	if not UseGazeSelection() then
		GuiService.SelectedObject = backpackButton or HotbarFrame:FindFirstChild("1")
	end
end

function disableGamepadInventoryControl(): ()
	unbindAllGamepadEquipActions()

	for i: number = 1, NumberOfHotbarSlots do
		local hotbarSlot: any = Slots[i]
		if hotbarSlot and hotbarSlot.Frame then
			hotbarSlot.Frame.BorderSizePixel = 0
		end
	end

	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(MainFrame) then
		GuiService.SelectedObject = nil
	end
end

local function bindBackpackHotbarAction(): ()
	if WholeThingEnabled and not GamepadActionsBound then
		GamepadActionsBound = true
		ContextActionService:BindAction(
			"BackpackHotbarEquip",
			changeToolFunc,
			false,
			Enum.KeyCode.ButtonL1,
			Enum.KeyCode.ButtonR1
		)
	end
end

local function unbindBackpackHotbarAction(): ()
	disableGamepadInventoryControl()
	GamepadActionsBound = false
	ContextActionService:UnbindAction("BackpackHotbarEquip")
end

function gamepadDisconnected(): ()
	GamepadEnabled = false
	disableGamepadInventoryControl()
end

function gamepadConnected(): ()
	GamepadEnabled = true
	GuiService:AddSelectionParent("BackpackSelection", MainFrame)

	if FullHotbarSlots >= 1 then
		bindBackpackHotbarAction()
	end

	if BackpackScript.IsOpen then
		enableGamepadInventoryControl()
	end
end

local function OnIconChanged(enabled: boolean): ()
	local success, _topbarEnabled = pcall(function()
		return enabled and StarterGui:GetCore("TopbarEnabled")
	end)

	if not success then
		return
	end

	WholeThingEnabled = enabled
	MainFrame.Visible = enabled

	if enabled then
		if FullHotbarSlots >= 1 then
			bindBackpackHotbarAction()
		end
	else
		unbindBackpackHotbarAction()
	end
end

local function MakeVRRoundButton(name: string, image: string): (ImageButton, ImageLabel, ImageLabel)
	local newButton: ImageButton = Instance.new("ImageButton")
	newButton.BackgroundTransparency = 1
	newButton.Name = name
	newButton.Size = UDim2.fromOffset(40, 40)
	newButton.Image = "rbxasset://textures/ui/Keyboard/close_button_background.png"

	local buttonIcon: ImageLabel = Instance.new("ImageLabel")
	buttonIcon.Name = "Icon"
	buttonIcon.BackgroundTransparency = 1
	buttonIcon.Size = UDim2.fromScale(0.5, 0.5)
	buttonIcon.Position = UDim2.fromScale(0.25, 0.25)
	buttonIcon.Image = image
	buttonIcon.Parent = newButton

	local buttonSelectionObject: ImageLabel = Instance.new("ImageLabel")
	buttonSelectionObject.BackgroundTransparency = 1
	buttonSelectionObject.Name = "Selection"
	buttonSelectionObject.Size = UDim2.fromScale(0.9, 0.9)
	buttonSelectionObject.Position = UDim2.fromScale(0.05, 0.05)
	buttonSelectionObject.Image = "rbxasset://textures/ui/Keyboard/close_button_selection.png"
	newButton.SelectionImageObject = buttonSelectionObject

	return newButton, buttonIcon, buttonSelectionObject
end

do
	local Vide = require(ReplicatedStorage.Packages.Vide)
	local ScaledFrame = require(ReplicatedStorage.SourceCode.Core.Ui.Elements.ScaledFrame)
	local unmount = Vide.mount(function()
		MainFrame = ScaledFrame({
			Name = "Backpack",
			Size = UDim2.fromOffset(1920, 1080),
			Position = UDim2.fromScale(0.5, 1),
			AnchorPoint = Vector2.new(0.5, 1),
			ScaleMult = Config.InventoryScale,
			Visible = false,
		})
		return MainFrame
	end, BackpackGui)
	interfaceScale = MainFrame:FindFirstChildOfClass("UIScale")
	BackpackGui.Destroying:Once(unmount)
end

HotbarFrame = Instance.new("Frame")
HotbarFrame.BackgroundTransparency = 1
HotbarFrame.Name = "Hotbar"
HotbarFrame.Size = UDim2.fromScale(1, 1)
HotbarFrame.Parent = MainFrame

if Config.UseBackpackSlot then
	local button, icon = CreateSlotFrame(nil, 0)
	button.Name = "BackpackButton"
	applyProperties(icon, SlotConfig.BackpackIcon)
	local iconScale = Instance.new("UIScale")
	iconScale.Scale = Config.BackpackMult
	iconScale.Parent = icon
	button.Activated:Connect(function()
		if not next(Dragging) then
			if BackpackScript.IsOpen then
				inventoryIcon:deselect()
			else
				inventoryIcon:select()
			end
		end
	end)
	button.Parent = HotbarFrame
	backpackButton = button
end

for index: number = 1, NumberOfHotbarSlots do
	local slot: any = MakeSlot(HotbarFrame, index)
	slot.Frame.Visible = false
	slot.OpenScale = Instance.new("UIScale")
	slot.OpenScale.Parent = slot.Frame

	if not LowestEmptySlot then
		LowestEmptySlot = slot
	end
end

local LeftBumperButton: ImageLabel = Instance.new("ImageLabel")
LeftBumperButton.BackgroundTransparency = 1
LeftBumperButton.Name = "LeftBumper"
LeftBumperButton.Size = UDim2.fromOffset(40, 40)
LeftBumperButton.Position = UDim2.new(0, -LeftBumperButton.Size.X.Offset, 0.5, -LeftBumperButton.Size.Y.Offset / 2)

local RightBumperButton: ImageLabel = Instance.new("ImageLabel")
RightBumperButton.BackgroundTransparency = 1
RightBumperButton.Name = "RightBumper"
RightBumperButton.Size = UDim2.fromOffset(40, 40)
RightBumperButton.Position = UDim2.new(1, 0, 0.5, -RightBumperButton.Size.Y.Offset / 2)

InventoryFrame = Instance.new("Frame")
InventoryFrame.Name = "Inventory"
InventoryFrame.Size = UDim2.fromScale(1, 1)
InventoryFrame.BackgroundTransparency = BACKGROUND_TRANSPARENCY
InventoryFrame.BackgroundColor3 = Config.BackgroundColor
InventoryFrame.Active = true
InventoryFrame.Visible = false
InventoryFrame.ClipsDescendants = true
InventoryFrame.AnchorPoint = Vector2.new(0.5, 1)
InventoryFrame.Parent = MainFrame
panelScale.Scale = Config.PanelClosedScale
panelScale.Parent = InventoryFrame
local corner: UICorner = Instance.new("UICorner")
corner.Name = "Corner"
corner.CornerRadius = Config.BackgroundCornerRadius
corner.Parent = InventoryFrame

BackpackTitle = Instance.new("TextLabel")
BackpackTitle.Name = "Title"
BackpackTitle.BackgroundTransparency = 1
BackpackTitle.Text = Config.BackpackTitleText
BackpackTitle.TextColor3 = Config.BackpackTitleColor
BackpackTitle.TextStrokeTransparency = Config.TextStrokeTransparency
BackpackTitle.TextStrokeColor3 = Config.TextStrokeColor
BackpackTitle.FontFace = Font.new(Config.FontFamily.Family, Enum.FontWeight.Bold, Enum.FontStyle.Normal)
BackpackTitle.TextSize = Config.BackpackTitleSize
BackpackTitle.TextXAlignment = Enum.TextXAlignment.Left
BackpackTitle.TextYAlignment = Enum.TextYAlignment.Top
BackpackTitle.AutomaticSize = Enum.AutomaticSize.XY
BackpackTitle.AnchorPoint = Vector2.new(0, 0)
BackpackTitle.Position = Config.BackpackTitleOffset
BackpackTitle.ZIndex = 2
BackpackTitle.Parent = InventoryFrame
StyleTextLabel(BackpackTitle) -- <— sostituisce sia FontFace che il vecchio blocco "local Stroke = ..."

local Stroke = Instance.new("UIStroke")
Stroke.Thickness = Config.TitleStrokeThickness
game:GetService("CollectionService"):AddTag(Stroke, "ScaleUIStroke")
Stroke.Parent = BackpackTitle

VRInventorySelector = Instance.new("TextButton")
VRInventorySelector.Name = "VRInventorySelector"
VRInventorySelector.Position = UDim2.new(0, 0, 0, 0)
VRInventorySelector.Size = UDim2.fromScale(1, 1)
VRInventorySelector.BackgroundTransparency = 1
VRInventorySelector.Text = ""
VRInventorySelector.Parent = InventoryFrame

local selectorImage: ImageLabel = Instance.new("ImageLabel")
selectorImage.BackgroundTransparency = 1
selectorImage.Name = "Selector"
selectorImage.Size = UDim2.fromScale(1, 1)
selectorImage.Image = Config.SelectionImage
selectorImage.ScaleType = Enum.ScaleType.Slice
selectorImage.SliceCenter = Rect.new(12, 12, 52, 52)
selectorImage.Visible = false
VRInventorySelector.SelectionImageObject = selectorImage

VRInventorySelector.MouseButton1Click:Connect(function(): ()
	vrMoveSlotToInventory()
end)

ScrollClipGroup = Instance.new("CanvasGroup")
ScrollClipGroup.Name = "ScrollClipGroup"
ScrollClipGroup.BackgroundTransparency = 1
ScrollClipGroup.BorderSizePixel = 0
ScrollClipGroup.Size = UDim2.fromScale(1, 1)
ScrollClipGroup.Position = UDim2.fromScale(0, 0)
ScrollClipGroup.Parent = InventoryFrame

ScrollingFrame = Instance.new("ScrollingFrame")
ScrollingFrame.BackgroundTransparency = 1
ScrollingFrame.Name = "ScrollingFrame"
ScrollingFrame.Size = UDim2.fromScale(1, 1)
ScrollingFrame.Position = UDim2.fromScale(0, 0)
ScrollingFrame.Selectable = false
ScrollingFrame.ScrollingDirection = Enum.ScrollingDirection.Y
ScrollingFrame.BorderSizePixel = 0
ScrollingFrame.ScrollBarThickness = Config.ScrollbarThickness
ScrollingFrame.ScrollBarImageTransparency = Config.ScrollbarTransparency
ScrollingFrame.ScrollBarImageColor3 = Config.ScrollbarColor
ScrollingFrame.VerticalScrollBarInset = Enum.ScrollBarInset.None
ScrollingFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
ScrollingFrame.Parent = ScrollClipGroup

UIGridFrame = Instance.new("Frame")
UIGridFrame.BackgroundTransparency = 1
UIGridFrame.Name = "UIGridFrame"
UIGridFrame.Selectable = false
UIGridFrame.Size = UDim2.new(1, -(SlotConfig.Spacing * 2) - (ScrollingFrame.ScrollBarThickness + 2) + 20, 1, 0)
UIGridFrame.Position = UDim2.fromOffset(SlotConfig.Spacing, 0)
UIGridFrame.Parent = ScrollingFrame
UIGridLayout = Instance.new("UIGridLayout")
UIGridLayout.SortOrder = Enum.SortOrder.LayoutOrder
UIGridLayout.CellSize = UDim2.fromOffset(SlotConfig.Size + SlotConfig.GridExtraSize, SlotConfig.Size + SlotConfig.GridExtraSize)
UIGridLayout.CellPadding = UDim2.fromOffset(SlotConfig.Spacing, SlotConfig.Spacing)
UIGridLayout.Parent = UIGridFrame
UIGridLayout:GetPropertyChangedSignal("AbsoluteCellCount"):Connect(UpdateScrollingFrameCanvasSize)

local Padding = Instance.new("UIPadding")
Padding.Parent = UIGridFrame
Padding.PaddingTop = UDim.new(0, Config.GridPadding - 20)
Padding.PaddingLeft = UDim.new(0, Config.GridPadding - 30)

ScrollUpInventoryButton = MakeVRRoundButton("ScrollUpButton", Config.VRScrollArrowImage)
ScrollUpInventoryButton.Size = UDim2.fromOffset(34, 34)
ScrollUpInventoryButton.Position =
	UDim2.new(0.5, -ScrollUpInventoryButton.Size.X.Offset / 2, 0, Config.InventoryHeaderSize + 3)
ScrollUpInventoryButton.Icon.Position = ScrollUpInventoryButton.Icon.Position - UDim2.fromOffset(0, 2)
ScrollUpInventoryButton.MouseButton1Click:Connect(function(): ()
	ScrollingFrame.CanvasPosition = Vector2.new(
		ScrollingFrame.CanvasPosition.X,
		Clamp(
			0,
			ScrollingFrame.AbsoluteCanvasSize.Y - ScrollingFrame.AbsoluteWindowSize.Y,
			ScrollingFrame.CanvasPosition.Y - (SlotConfig.Spacing + SlotConfig.Size)
		)
	)
end)

ScrollDownInventoryButton = MakeVRRoundButton("ScrollDownButton", Config.VRScrollArrowImage)
ScrollDownInventoryButton.Rotation = 180
ScrollDownInventoryButton.Icon.Position = ScrollDownInventoryButton.Icon.Position - UDim2.fromOffset(0, 2)
ScrollDownInventoryButton.Size = UDim2.fromOffset(34, 34)
ScrollDownInventoryButton.Position =
	UDim2.new(0.5, -ScrollDownInventoryButton.Size.X.Offset / 2, 1, -ScrollDownInventoryButton.Size.Y.Offset - 3)
ScrollDownInventoryButton.MouseButton1Click:Connect(function(): ()
	ScrollingFrame.CanvasPosition = Vector2.new(
		ScrollingFrame.CanvasPosition.X,
		Clamp(
			0,
			ScrollingFrame.AbsoluteCanvasSize.Y - ScrollingFrame.AbsoluteWindowSize.Y,
			ScrollingFrame.CanvasPosition.Y + (SlotConfig.Spacing + SlotConfig.Size)
		)
	)
end)

ScrollingFrame.Changed:Connect(function(prop: string): ()
	if prop == "AbsoluteWindowSize" or prop == "CanvasPosition" or prop == "CanvasSize" then
		local canScrollUp: boolean = ScrollingFrame.CanvasPosition.Y ~= 0
		local canScrollDown: boolean = ScrollingFrame.CanvasPosition.Y
			< ScrollingFrame.AbsoluteCanvasSize.Y - ScrollingFrame.AbsoluteWindowSize.Y

		ScrollUpInventoryButton.Visible = canScrollUp
		ScrollDownInventoryButton.Visible = canScrollDown
	end
end)

UpdateBackpackLayout()

local gamepadHintsFrame: Frame = Instance.new("Frame")
gamepadHintsFrame.Name = "GamepadHintsFrame"
gamepadHintsFrame.Size = UDim2.fromOffset(HotbarFrame.Size.X.Offset, Config.GamepadHintHeight)
gamepadHintsFrame.BackgroundTransparency = BACKGROUND_TRANSPARENCY
gamepadHintsFrame.BackgroundColor3 = Config.BackgroundColor
gamepadHintsFrame.Visible = false
gamepadHintsFrame.Parent = MainFrame

local gamepadHintsFrameLayout: UIListLayout = Instance.new("UIListLayout")
gamepadHintsFrameLayout.Name = "Layout"
gamepadHintsFrameLayout.Padding = UDim.new(0, 25)
gamepadHintsFrameLayout.FillDirection = Enum.FillDirection.Horizontal
gamepadHintsFrameLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
gamepadHintsFrameLayout.SortOrder = Enum.SortOrder.LayoutOrder
gamepadHintsFrameLayout.Parent = gamepadHintsFrame

local gamepadHintsFrameCorner: UICorner = Instance.new("UICorner")
gamepadHintsFrameCorner.Name = "Corner"
gamepadHintsFrameCorner.CornerRadius = Config.BackgroundCornerRadius
gamepadHintsFrameCorner.Parent = gamepadHintsFrame

local function addGamepadHint(hintImageString: string, hintTextString: string): ()
	local hintFrame: Frame = Instance.new("Frame")
	hintFrame.Name = "HintFrame"
	hintFrame.AutomaticSize = Enum.AutomaticSize.XY
	hintFrame.BackgroundTransparency = 1
	hintFrame.Parent = gamepadHintsFrame

	local hintLayout: UIListLayout = Instance.new("UIListLayout")
	hintLayout.Name = "Layout"
	hintLayout.Padding = Config.GamepadHintSpacing
	hintLayout.FillDirection = Enum.FillDirection.Horizontal
	hintLayout.SortOrder = Enum.SortOrder.LayoutOrder
	hintLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	hintLayout.Parent = hintFrame

	local hintImage: ImageLabel = Instance.new("ImageLabel")
	hintImage.Name = "HintImage"
	hintImage.Size = Config.GamepadHintIconSize
	hintImage.BackgroundTransparency = 1
	hintImage.Image = hintImageString
	hintImage.Parent = hintFrame

	local hintText: TextLabel = Instance.new("TextLabel")
	hintText.Name = "HintText"
	hintText.AutomaticSize = Enum.AutomaticSize.XY
	hintText.FontFace = Font.new(Config.FontFamily.Family, Enum.FontWeight.Medium, Enum.FontStyle.Normal)
	hintText.TextSize = Config.GamepadHintTextSize
	hintText.BackgroundTransparency = 1
	hintText.Text = hintTextString
	hintText.TextColor3 = Config.GamepadHintTextColor
	hintText.TextXAlignment = Enum.TextXAlignment.Left
	hintText.TextYAlignment = Enum.TextYAlignment.Center
	hintText.TextWrapped = true
	hintText.Parent = hintFrame
	StyleTextLabel(hintText, Enum.FontWeight.Medium) -- <— AGGIUNGI QUESTO (era Medium nell'originale)

	local textSizeConstraint: UITextSizeConstraint = Instance.new("UITextSizeConstraint")
	textSizeConstraint.MaxTextSize = hintText.TextSize
	textSizeConstraint.Parent = hintText
end

addGamepadHint(UserInputService:GetImageForKeyCode(Enum.KeyCode.ButtonX), Config.GamepadRemoveHint)
addGamepadHint(UserInputService:GetImageForKeyCode(Enum.KeyCode.ButtonA), Config.GamepadSwapHint)
addGamepadHint(UserInputService:GetImageForKeyCode(Enum.KeyCode.ButtonB), Config.GamepadCloseHint)

local function resizeGamepadHintsFrame(): ()
	gamepadHintsFrame.Size =
		UDim2.new(HotbarFrame.Size.X.Scale, HotbarFrame.Size.X.Offset, 0, Config.GamepadHintHeight)
	gamepadHintsFrame.Position = UDim2.new(
		HotbarFrame.Position.X.Scale,
		HotbarFrame.Position.X.Offset,
		InventoryFrame.Position.Y.Scale,
		InventoryFrame.Position.Y.Offset - InventoryFrame.Size.Y.Offset - gamepadHintsFrame.Size.Y.Offset - SlotConfig.Spacing
	)

	local spaceTaken: number = 0

	local gamepadHints: { Instance } = gamepadHintsFrame:GetChildren()
	local filteredGamepadHints: any = {}

	for _, child: Instance in pairs(gamepadHints) do
		if child:IsA("GuiObject") then
			table.insert(filteredGamepadHints, child)
		end
	end

	for guiObjects = 1, #filteredGamepadHints do
		if filteredGamepadHints[guiObjects]:IsA("GuiObject") then
			filteredGamepadHints[guiObjects].Size = UDim2.new(1, 0, 1, -5)
			filteredGamepadHints[guiObjects].Position = UDim2.new(0, 0, 0, 0)
			spaceTaken = spaceTaken
				+ (
					filteredGamepadHints[guiObjects].HintText.Position.X.Offset
					+ filteredGamepadHints[guiObjects].HintText.TextBounds.X / interfaceScale.Scale
				)
		end
	end

	local spaceBetweenElements: number = (gamepadHintsFrame.Size.X.Offset - spaceTaken) / (#filteredGamepadHints - 1)
	for i: number = 1, #filteredGamepadHints do
		filteredGamepadHints[i].Position = (
			i == 1 and UDim2.new(0, 0, 0, 0)
			or UDim2.new(
				0,
				filteredGamepadHints[i - 1].Position.X.Offset
					+ filteredGamepadHints[i - 1].Size.X.Offset
					+ spaceBetweenElements,
				0,
				0
			)
		)
		filteredGamepadHints[i].Size = UDim2.new(
			0,
			(filteredGamepadHints[i].HintText.Position.X.Offset + filteredGamepadHints[i].HintText.TextBounds.X / interfaceScale.Scale),
			1,
			-5
		)
	end
end

local searchFrame: Frame = Instance.new("Frame")
do
	searchFrame.Name = "Search"
	searchFrame.BackgroundColor3 = Config.SearchBackgroundColor
	searchFrame.Size = UDim2.new(0, Config.SearchWidthPixels, 0, Config.SearchHeightPixels)
	searchFrame.Position = UDim2.new(1, -Config.SearchWidthPixels - Config.SearchRightOffset, 0, Config.SearchTopOffset)
	searchFrame.Parent = InventoryFrame
	searchFrame.BackgroundTransparency = SEARCH_BACKGROUND_TRANSPARENCY
	local searchFrameCorner: UICorner = Instance.new("UICorner")
	searchFrameCorner.Name = "Corner"
	searchFrameCorner.CornerRadius = Config.SearchCornerRadius
	searchFrameCorner.Parent = searchFrame

	local searchFrameBorder: UIStroke = Instance.new("UIStroke")
	searchFrameBorder.Name = "Border"
	searchFrameBorder.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	searchFrameBorder.Color = Config.SearchBorderColor
	searchFrameBorder.Thickness = Config.SearchBorderThickness
	searchFrameBorder.Transparency = Config.SearchBorderTransparency
	game.CollectionService:AddTag(searchFrameBorder, "ScaleUIStroke")
	searchFrameBorder:SetAttribute("FROMINV", true)
	searchFrameBorder.Parent = searchFrame
	local searchBox: TextBox = Instance.new("TextBox")
	searchBox.BackgroundTransparency = 1
	searchBox.Name = "TextBox"
	searchBox.Text = ""
	searchBox.TextColor3 = Config.TextColor
	searchBox.PlaceholderText = Config.SearchTextPlaceholder
	searchBox.TextTransparency = 0
	searchBox.ClearTextOnFocus = false
	searchBox.TextTruncate = Enum.TextTruncate.AtEnd
	searchBox.TextSize = Config.SearchTextSize
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.TextYAlignment = Enum.TextYAlignment.Center
	searchBox.Size = UDim2.new(
		0,
		Config.SearchWidthPixels - (Config.SearchTextOffset * 2) - 20,
		0,
		Config.SearchHeightPixels - (Config.SearchInnerPadding * 2)
	)
	searchBox.AnchorPoint = Vector2.new(0, 0.5)
	searchBox.Position = UDim2.new(0, Config.SearchTextOffset, 0.5, 0)
	searchBox.ZIndex = 2
	searchBox.Parent = searchFrame
	searchBox.PlaceholderColor3 = Config.SearchPlaceholderColor
	searchBox.TextTransparency = 0
	StyleTextLabel(searchBox, Enum.FontWeight.Medium, 2) -- <— AGGIUNGI QUESTO: stile uniforme, stroke più sottile (2) per non appesantire il campo di ricerca

	local xButtonSize: number = Config.SearchHeightPixels - (Config.SearchInnerPadding * 2)

	local xButton: TextButton = Instance.new("TextButton")
	xButton.Name = "X"
	xButton.Text = ""
	xButton.Size = UDim2.fromOffset(xButtonSize, xButtonSize)
	xButton.Position = UDim2.new(1, -xButtonSize - Config.SearchInnerPadding, 0.5, -xButtonSize / 2)
	xButton.ZIndex = 4
	xButton.Visible = false
	xButton.BackgroundTransparency = 1
	xButton.Parent = searchFrame

	local xImage: ImageButton = Instance.new("ImageButton")
	xImage.Name = "X"
	xImage.Image = Config.ClearSearchImage
	xImage.BackgroundTransparency = 1
	xImage.Size = UDim2.fromScale(1, 1)
	xImage.AnchorPoint = Vector2.new(0.5, 0.5)
	xImage.Position = UDim2.fromScale(0.5, 0.5)
	xImage.ZIndex = 1
	xImage.BorderSizePixel = 0
	xImage.Parent = xButton

	local function search(): ()
		local terms: { [string]: boolean } = {}
		for word: string in searchBox.Text:gmatch("%S+") do
			terms[word:lower()] = true
		end

		local hitTable = {}
		for i: number = NumberOfHotbarSlots + 1, #Slots do
			local slot = Slots[i]
			local hits: any = slot:CheckTerms(terms)
			table.insert(hitTable, { slot, hits })
			slot.Frame.Visible = false
			slot.Frame.Parent = InventoryFrame
		end

		table.sort(hitTable, function(left: any, right: any): boolean
			return left[2] > right[2]
		end)
		ViewingSearchResults = true

		local hitCount: number = 0
		for _, data in ipairs(hitTable) do
			local slot, hits: any = data[1], data[2]
			if hits > 0 then
				slot.Frame.Visible = true
				slot.Frame.Parent = UIGridFrame
				slot.Frame.LayoutOrder = NumberOfHotbarSlots + hitCount
				hitCount = hitCount + 1
			end
		end

		ScrollingFrame.CanvasPosition = Vector2.new(0, 0)
		UpdateScrollingFrameCanvasSize()

		xButton.ZIndex = 3
	end

	local function clearResults(): ()
		if xButton.ZIndex > 0 then
			ViewingSearchResults = false
			for i: number = NumberOfHotbarSlots + 1, #Slots do
				local slot = Slots[i]
				slot.Frame.LayoutOrder = slot.Index
				slot.Frame.Parent = UIGridFrame
				slot.Frame.Visible = true
			end
			xButton.ZIndex = 0
		end
		UpdateScrollingFrameCanvasSize()
	end

	local function reset(): ()
		clearResults()
		searchBox.Text = ""
	end

	local function onChanged(property: string): ()
		if property == "Text" then
			local text: string = searchBox.Text
			if text == "" then
				searchBox.TextTransparency = 0
				clearResults()
			elseif text ~= Config.SearchText then
				searchBox.TextTransparency = 0
				search()
			end
			xButton.Visible = text ~= "" and text ~= Config.SearchText
		end
	end

	local function focusLost(enterPressed: boolean): ()
		if enterPressed then
			if searchBox.Text ~= "" then
				search()
			else
				clearResults()
			end
		end
	end

	xButton.MouseButton1Click:Connect(reset)
	searchBox.Changed:Connect(onChanged)
	searchBox.FocusLost:Connect(focusLost)

	BackpackScript.StateChanged.Event:Connect(function(isNowOpen: boolean): ()
		if not isNowOpen then
			reset()
		end
	end)

	HotkeyFns[Enum.KeyCode.Escape.Value] = function(isProcessed: any): ()
		if isProcessed then
			reset()
		end
	end
	local function detectGamepad(lastInputType: Enum.UserInputType): ()
		if lastInputType == Enum.UserInputType.Gamepad1 and not UserInputService.VREnabled then
			searchFrame.Visible = false
		else
			searchFrame.Visible = true
		end
	end
	UserInputService.LastInputTypeChanged:Connect(detectGamepad)
end

GuiService.MenuOpened:Connect(function(): ()
	BackpackGui.Enabled = false
	inventoryIcon:setEnabled(false)
end)

GuiService.MenuClosed:Connect(function(): ()
	BackpackGui.Enabled = true
	inventoryIcon:setEnabled(true)
end)

do
	local removeHotBarSlot = function(name: string, state: Enum.UserInputState, input: InputObject): ()
		if state ~= Enum.UserInputState.Begin then
			return
		end
		if not GuiService.SelectedObject then
			return
		end

		for i: number = 1, NumberOfHotbarSlots do
			if Slots[i].Frame == GuiService.SelectedObject and Slots[i].Tool then
				Slots[i]:MoveToInventory()
				return
			end
		end
	end

	extraSlotScale.Changed:Connect(function(value)
		for i = 1, NumberOfHotbarSlots do
			if not Slots[i].Tool then
				Slots[i].OpenScale.Scale = value
			end
		end
	end)

	local panelTween: Tween?
	local slotsTween: Tween?
	local nextToggleTime = 0
	local function openClose(): ()
		local now = os.clock()
		if next(Dragging) or now < nextToggleTime then return end
		nextToggleTime = now + Config.ToggleDebounce
		local opening = not BackpackScript.IsOpen
		BackpackScript.IsOpen = opening
		if panelTween then panelTween:Cancel() end
		if slotsTween then slotsTween:Cancel() end
		showExtraSlots = true
		InventoryFrame.Visible = true
		InventoryFrame.Interactable = opening
		AdjustHotbarFrames()
		HotbarFrame.Active = opening
		for i = 1, NumberOfHotbarSlots do
			local slot = Slots[i]
			slot:SetClickability(not opening)
			slot.OpenScale.Scale = slot.Tool and 1 or extraSlotScale.Value
		end

		panelTween = TweenService:Create(panelScale, opening and Config.PanelOpenTween or Config.PanelCloseTween,
			{ Scale = opening and 1 or Config.PanelClosedScale })
		slotsTween = TweenService:Create(extraSlotScale, opening and Config.ExtraSlotOpenTween or Config.ExtraSlotCloseTween,
			{ Value = opening and 1 or Config.ExtraSlotClosedScale })
		if not opening then
			panelTween.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and not BackpackScript.IsOpen then
					InventoryFrame.Visible = false
				end
			end)
			slotsTween.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and not BackpackScript.IsOpen then
					showExtraSlots = false
					AdjustHotbarFrames()
				end
			end)
		end
		panelTween:Play()
		slotsTween:Play()

		if BackpackScript.IsOpen then
			if GamepadEnabled then
				if GAMEPAD_INPUT_TYPES[UserInputService:GetLastInputType()] then
					resizeGamepadHintsFrame()
					gamepadHintsFrame.Visible = not UserInputService.VREnabled
				end
				enableGamepadInventoryControl()
			end
			if BackpackPanel and VRService.VREnabled then
				BackpackPanel:SetVisible(true)
				BackpackPanel:RequestPositionUpdate()
			end
		else
			if GamepadEnabled then
				gamepadHintsFrame.Visible = false
			end
			disableGamepadInventoryControl()
		end

		if BackpackScript.IsOpen then
			ContextActionService:BindAction("BackpackRemoveSlot", removeHotBarSlot, false, Enum.KeyCode.ButtonX)
		else
			ContextActionService:UnbindAction("BackpackRemoveSlot")
		end

		BackpackScript.StateChanged:Fire(BackpackScript.IsOpen)
	end

	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	BackpackScript.OpenClose = openClose
end

while not Player do
	task.wait()
	Player = Players.LocalPlayer
end

Player.CharacterAdded:Connect(OnCharacterAdded)
if Player.Character then
	OnCharacterAdded(Player.Character)
end

do
	UserInputService.InputBegan:Connect(OnInputBegan)

	UserInputService.TextBoxFocused:Connect(function(): ()
		TextBoxFocused = true
	end)
	UserInputService.TextBoxFocusReleased:Connect(function(): ()
		TextBoxFocused = false
	end)

	HotkeyFns[Config.DropHotkeyValue] = function(): ()
		if ActiveHopper then
			UnequipAllTools()
		end
	end

	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateSlotNumbers)
	updateSlotNumbers()

	if UserInputService:GetGamepadConnected(Enum.UserInputType.Gamepad1) then
		gamepadConnected()
	end
	UserInputService.GamepadConnected:Connect(function(gamepadEnum: Enum.UserInputType): ()
		if gamepadEnum == Enum.UserInputType.Gamepad1 then
			gamepadConnected()
		end
	end)
	UserInputService.GamepadDisconnected:Connect(function(gamepadEnum: Enum.UserInputType): ()
		if gamepadEnum == Enum.UserInputType.Gamepad1 then
			gamepadDisconnected()
		end
	end)
end

function BackpackScript:SetBackpackEnabled(Enabled: boolean): ()
	BackpackEnabled = Enabled
end

function BackpackScript:IsOpened(): boolean
	return BackpackScript.IsOpen
end

function BackpackScript:GetBackpackEnabled(): boolean
	return BackpackEnabled
end

function BackpackScript:GetStateChangedEvent(): BindableEvent
	return BackpackScript.StateChanged
end

RunService.Heartbeat:Connect(function(): ()
	OnIconChanged(BackpackEnabled)
end)

local function OnPreferredTransparencyChanged(): ()
	local preferredTransparency: number = GuiService.PreferredTransparency

	BACKGROUND_TRANSPARENCY = Config.BackgroundTransparencyDefault * preferredTransparency
	InventoryFrame.BackgroundTransparency = BACKGROUND_TRANSPARENCY

	SLOT_LOCKED_TRANSPARENCY = SlotConfig.LockedTransparency * preferredTransparency
	for _, slot in ipairs(Slots) do
		slot.Frame.BackgroundTransparency = SLOT_LOCKED_TRANSPARENCY
	end

	SEARCH_BACKGROUND_TRANSPARENCY = Config.SearchBackgroundTransparencyDefault * preferredTransparency
	searchFrame.BackgroundTransparency = SEARCH_BACKGROUND_TRANSPARENCY
end
GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(OnPreferredTransparencyChanged)

return BackpackScript
