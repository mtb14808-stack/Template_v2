local HttpService = game:GetService("HttpService")

local Number = {}

export type NumberModule = {
	GenerateID: (length: number) -> number,
	GetHttpsServiceId: () -> string,
}

function Number.GenerateID(length: number): number
	local str = ""
	for _ = 1, length do
		str ..= tostring(math.random(0, 9))
	end
	return tonumber(str) :: number
end

function Number.GetHttpsServiceId(): string
	return HttpService:GenerateGUID(false)
end

return Number
