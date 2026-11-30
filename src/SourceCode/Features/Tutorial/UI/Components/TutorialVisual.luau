local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Steps = require(script.Parent.Parent.Parent.TutorialSteps)
local Vide = require(ReplicatedStorage.Packages.Vide)
local TutorialSource = require(script.Parent.Parent.Sources.TutorialSource)
local Frame = require(ReplicatedStorage.SourceCode.Core.Ui.Elements.Frame)
local ScaledFrame = require(ReplicatedStorage.SourceCode.Core.Ui.Elements.ScaledFrame)
local TextLabel = require(ReplicatedStorage.SourceCode.Core.Ui.Elements.TextLabel)
local UIStroke = require(ReplicatedStorage.SourceCode.Core.Ui.Elements.UIStroke)
local Spring = require(ReplicatedStorage.SourceCode.Core.Ui.Utils.Spring)

local create = Vide.create
local BackdropTop = 0.2
local MarkerOffsetAboveBackdrop = 30
local CompletedGradient = ColorSequence.new(Color3.fromRGB(249, 233, 72), Color3.fromRGB(238, 145, 49))
local IncompleteGradient = ColorSequence.new(Color3.fromRGB(63, 63, 79), Color3.fromRGB(31, 33, 53))

return function()
	return Vide.show(TutorialSource.MountSource, function()
		local SizeSpring, _, Ended = Spring.TriggerSpring(function()
			return TutorialSource.ActiveSource() and 1 or 0
		end, 1, 1, 0.2, 1)

		local ChangeTextSpring, ChangeTextControl = Spring.NormalSpring(1, 1, 0.2, 1)
		local DisplayedText = Vide.source(TutorialSource.TextSource())

		Vide.effect(function()
			local CurrentText = TutorialSource.TextSource()
			if CurrentText ~= DisplayedText() then
				ChangeTextControl({ position = 0 })
				DisplayedText(CurrentText)
			end
		end)

		Vide.effect(function()
			if Ended() == true and TutorialSource.ActiveSource() == false then
				TutorialSource.MountSource(false)
			end
		end)

		local markers = {}
		local slotWidth = math.min(65, 700 / math.max(1, #Steps))
		for index = 1, #Steps do
			markers[index] = Frame({
				Name = "Step" .. index,
				LayoutOrder = index,
				Size = UDim2.fromOffset(slotWidth, 36),
				Frame({
					Name = "Diamond",
					Size = UDim2.fromOffset(slotWidth * 0.58, slotWidth * 0.58),
					Rotation = 45,
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0,
					create("UIGradient")({
						Rotation = 45,
						Color = function()
							if TutorialSource.CompletedStepsSource()[index] then
								return CompletedGradient
							end
							return IncompleteGradient
						end,
					}),
					create("UICorner")({ CornerRadius = UDim.new(0.2, 0) }),
					UIStroke({ Thickness = 3 }),
				}),
			})
		end

		return ScaledFrame({
			Name = "Tutorial",
			ZIndex = 30,
			Position = UDim2.fromScale(0.5, 0.22),
			Size = UDim2.fromOffset(740, 80),
			ScaleMult = SizeSpring,
			Frame({
				Name = "Backdrop",
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, BackdropTop),
				Size = UDim2.fromScale(1, 0.8),
				BackgroundColor3 = Color3.fromRGB(20, 22, 27),
				BackgroundTransparency = 0,
				create("UIGradient")({
					Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.05, 0.985),
						NumberSequenceKeypoint.new(0.11, 0.9),
						NumberSequenceKeypoint.new(0.18, 0.765),
						NumberSequenceKeypoint.new(0.24, 0.7),
						NumberSequenceKeypoint.new(0.76, 0.7),
						NumberSequenceKeypoint.new(0.82, 0.765),
						NumberSequenceKeypoint.new(0.89, 0.9),
						NumberSequenceKeypoint.new(0.95, 0.985),
						NumberSequenceKeypoint.new(1, 1),
					}),
				}),
			}),

			Frame({
				Name = "Progress",
				ZIndex = 3,
				Position = UDim2.new(0.5, 0, BackdropTop, -MarkerOffsetAboveBackdrop),
				Size = UDim2.new(1, 0, 0, 36),
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
				}),
				markers,
			}),
			TextLabel({
				Name = "TextContent",
				Position = UDim2.fromScale(0.5, 0.6),
				Size = UDim2.fromScale(0.91, 0.64),
				Text = DisplayedText,
				UseShadow = false,
				TextColor3 = TutorialSource.TextColorSource,
				Thickness = 4,
				Font = Enum.Font.GothamBlack,
				create("UIScale")({ Scale = ChangeTextSpring }),
			}),
		})
	end)
end
