--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const HelicopterConfig = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/HelicopterSystem/SystemPackage/HelicopterConfig"
)
const HelicopterMotionGuard = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/HelicopterSystem/SystemPackage/HelicopterMotionGuard"
)

const INTERVAL = 0.1
const START = Vector3.new(0, 100, 0)

-- Flies in a straight line and returns whether every check passed.
local function fly(speed: number, duration: number): boolean
	const guard = HelicopterMotionGuard.new(START)
	local position = START
	for _ = 1, math.round(duration / INTERVAL) do
		position += Vector3.xAxis * speed * INTERVAL
		if not guard:Check(position, INTERVAL) then
			return false
		end
	end
	return true
end

describe("HelicopterMotionGuard", function()
	it("accepts flight at full speed for as long as it lasts", function()
		expect(fly(HelicopterConfig.MaxForwardSpeed, 60)).toBe(true)
	end)

	it("rejects sustained flight above the speed limit", function()
		expect(fly(HelicopterConfig.SpeedLimit * 1.5, 5)).toBe(false)
	end)

	it("accepts late movement that arrives at once after a lag spike", function()
		const guard = HelicopterMotionGuard.new(START)
		const lateDistance = HelicopterConfig.MaxForwardSpeed * 0.5

		expect(guard:Check(START + Vector3.xAxis * lateDistance, INTERVAL)).toBe(true)
	end)

	it.each({
		{ Case = "a teleport", Position = START + Vector3.xAxis * 1000 },
		{ Case = "a NaN position", Position = Vector3.new(0 / 0, 100, 0) },
	})("rejects $Case", function(row)
		const guard = HelicopterMotionGuard.new(START)

		expect(guard:Check(row.Position, INTERVAL)).toBe(false)
	end)

	it("rejects a slow climb far above the ceiling", function()
		const tooHigh = HelicopterConfig.Ceiling + HelicopterConfig.CeilingMargin + 1
		const guard = HelicopterMotionGuard.new(Vector3.yAxis * (tooHigh - 2))

		expect(guard:Check(Vector3.yAxis * tooHigh, INTERVAL)).toBe(false)
	end)

	it("accepts flight again after the helicopter is moved back", function()
		const guard = HelicopterMotionGuard.new(START)
		guard:Check(START + Vector3.xAxis * 1000, INTERVAL)

		guard:Reset(START)

		expect(guard:Check(START, INTERVAL)).toBe(true)
	end)
end)
