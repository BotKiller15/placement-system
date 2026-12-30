--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const DayNightCycle = require(
	"@game/ReplicatedStorage/Modules/Systems/Presentation/DayNightSystem/SystemPackage/DayNightCycle"
)

const SETTINGS: DayNightCycle.Settings = {
	SunriseHour = 6,
	SunsetHour = 18,
	StartHour = 12,
	DaySeconds = 120,
	NightSeconds = 60,
}

describe("DayNightCycle", function()
	it.each({
		{ Case = "the start", Seconds = 0, Hour = 12 },
		{ Case = "sunset", Seconds = 60, Hour = 18 },
		{ Case = "midnight, twice as fast", Seconds = 90, Hour = 0 },
		{ Case = "sunrise", Seconds = 120, Hour = 6 },
		{ Case = "the next day", Seconds = 180, Hour = 12 },
	})("reaches $Case at hour $Hour", function(row)
		expect(DayNightCycle.getHour(SETTINGS, row.Seconds)).toBeCloseTo(row.Hour)
	end)

	it("blends looks between keyframes, across midnight too", function()
		local keyframes: { DayNightCycle.Keyframe } = {
			{ Hour = 2, Look = { Brightness = 0 } },
			{ Hour = 22, Look = { Brightness = 4 } },
		}

		local atNoon = DayNightCycle.getLook(keyframes, 12)
		local beforeMidnight = DayNightCycle.getLook(keyframes, 23)
		local afterMidnight = DayNightCycle.getLook(keyframes, 1)

		expect(atNoon.Brightness).toBeCloseTo(2)
		expect(beforeMidnight.Brightness).toBeCloseTo(3)
		expect(afterMidnight.Brightness).toBeCloseTo(1)
	end)
end)
