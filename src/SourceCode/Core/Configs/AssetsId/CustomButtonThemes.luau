export type Theme = {
	ImageId: string,
	PixelSize: UDim2,
	PreLoad: boolean?,
}

local Themes: { [string]: Theme } = {
	Green = {
		ImageId = "rbxassetid://84193398649492",
		PixelSize = UDim2.fromOffset(230, 100),
		PreLoad = true,
	},
	Robux = {
		ImageId = "rbxassetid://97626355382355",
		PixelSize = UDim2.fromOffset(230, 100),
		PreLoad = true,
	},
	None = {
		ImageId = "",
		PixelSize = UDim2.fromOffset(230, 100),
		PreLoad = true,
	},
}

return Themes
