--!strict

const DayNightClientService = require("../SystemPackage/DayNightClientService")
const DayNightLooks = require("./DayNightLooks")

local Module = {}

function Module:Init()
	DayNightClientService:Configure({
		Cycle = {
			SunriseHour = 6,
			SunsetHour = 18.5,
			StartHour = 9,
			DaySeconds = 10 * 60,
			NightSeconds = 4 * 60,
		},
		Keyframes = DayNightLooks,
		LanternTag = "Lantern",
		LanternsOnHour = 17.75,
		LanternsOffHour = 6.25,
	})
end

return Module
