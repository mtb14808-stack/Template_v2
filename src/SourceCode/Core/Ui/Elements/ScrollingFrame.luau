local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Vide = require(ReplicatedStorage.Packages.Vide)
local ApplyHover = require(script.Parent.Parent.Utils.ApplyHover)
local Hover = require(script.Parent.Parent.Utils.Hover)
local CanvasGroupElement = require(script.Parent.CanvasGroup)
local UICorner = require(script.Parent.UICorner)

local createScrollingFrame = Vide.create("ScrollingFrame")
local createCanvasGroup = Vide.create("CanvasGroup")

type function ConstructorProps(constructor)
	return constructor:parameters().head[1]
end

type HoverProps = {
	UseHover: boolean?,
	HoverMult: number?,
	HoverOptions: Hover.HoverOptions?,
	MouseEnterHover: boolean?,
	MouseLeaveHover: boolean?,
	MouseButton1DownHover: boolean?,
	MouseButton1UpHover: boolean?,
}

export type CanvasGroupProps = ConstructorProps<typeof(createCanvasGroup)> & HoverProps
export type ScrollingFrameProps = ConstructorProps<typeof(createScrollingFrame)> & HoverProps
export type Props = ScrollingFrameProps & {
	UseNormal: boolean?,
	UseClipped: boolean?,
	CanvasGroupProps: CanvasGroupProps?,
	CornerRadius: (UDim | () -> UDim)?,
}

return function(props: Props)
	local scrollingProps = table.clone(props) :: { [any]: any }
	scrollingProps.UseNormal = nil
	scrollingProps.UseClipped = nil
	scrollingProps.CanvasGroupProps = nil
	scrollingProps.CornerRadius = nil

	scrollingProps.AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5)
	scrollingProps.Position = props.Position or UDim2.fromScale(0.5, 0.5)
	scrollingProps.Size = props.Size or UDim2.fromScale(1, 1)
	scrollingProps.BackgroundTransparency = props.BackgroundTransparency or 1

	if props.UseNormal or not props.UseClipped then
		return createScrollingFrame(ApplyHover(scrollingProps, props))
	end

	local groupProps: { [any]: any } = table.clone(props.CanvasGroupProps or {})
	groupProps.Name = groupProps.Name or "Clipper"
	groupProps.Parent = groupProps.Parent or scrollingProps.Parent
	scrollingProps.Parent = nil
	if groupProps.ClipsDescendants == nil then
		groupProps.ClipsDescendants = true
	end

	table.insert(groupProps, UICorner({ CornerRadius = props.CornerRadius }))
	table.insert(groupProps, createScrollingFrame(ApplyHover(scrollingProps, props)))
	return CanvasGroupElement(groupProps)
end
