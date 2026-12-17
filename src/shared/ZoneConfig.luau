--!strict

export type ZoneDefinition = {
	ZoneId: string,
	DisplayName: string,
	DoorPrice: number,
	MaxNodes: number,
	HPMultiplier: number,
	CoinMultiplier: number,
	FallbackOrigin: Vector3,
	AccentColor: Color3,
}

local ZoneConfig = {}

ZoneConfig.Zones = {
	{
		ZoneId = "Zone1_LivingRoom",
		DisplayName = "Living Room",
		DoorPrice = 0,
		MaxNodes = 8,
		HPMultiplier = 1,
		CoinMultiplier = 1,
		FallbackOrigin = Vector3.new(0, 0, -45),
		AccentColor = Color3.fromRGB(167, 243, 208),
	},
	{
		ZoneId = "Zone2_Backyard",
		DisplayName = "Backyard",
		DoorPrice = 2500,
		MaxNodes = 8,
		HPMultiplier = 4,
		CoinMultiplier = 4,
		FallbackOrigin = Vector3.new(0, 0, -115),
		AccentColor = Color3.fromRGB(147, 197, 253),
	},
	{
		ZoneId = "Zone3_CatCastle",
		DisplayName = "Cat Castle",
		DoorPrice = 25000,
		MaxNodes = 8,
		HPMultiplier = 16,
		CoinMultiplier = 16,
		FallbackOrigin = Vector3.new(0, 0, -185),
		AccentColor = Color3.fromRGB(216, 180, 254),
	},
} :: { ZoneDefinition }

function ZoneConfig.GetZone(zoneId: string): ZoneDefinition?
	for _, zone in ipairs(ZoneConfig.Zones) do
		if zone.ZoneId == zoneId then
			return zone
		end
	end
	return nil
end

return ZoneConfig
