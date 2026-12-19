--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const HelicopterConfig = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/HelicopterSystem/SystemPackage/HelicopterConfig"
)
const HelicopterFlight = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/HelicopterSystem/SystemPackage/HelicopterFlight"
)

const GRAVITY = 196.2
const STEP = 1 / 60

type Settings = {
	Collective: number,
	RotorSpeed: number,
	Cyclic: Vector2,
	Altitude: number,
}

-- Runs the flight model without physics until the velocity has settled.
local function settle(settings: Settings): Vector3
	const attitude = HelicopterFlight.getTargetAttitude(0, settings.Cyclic)
	const lift = HelicopterFlight.getLift(
		settings.Collective,
		settings.RotorSpeed,
		settings.Altitude,
		GRAVITY
	)
	local velocity = Vector3.zero
	for _ = 1, 20 / STEP do
		const drag = HelicopterFlight.getDrag(velocity, settings.RotorSpeed, GRAVITY)
		velocity += (attitude.UpVector * lift + drag - Vector3.yAxis * GRAVITY) * STEP
	end
	return velocity
end

describe("HelicopterFlight", function()
	it("hovers level at the hover collective", function()
		const velocity = settle({
			Collective = HelicopterConfig.HoverCollective,
			RotorSpeed = 1,
			Cyclic = Vector2.zero,
			Altitude = 100,
		})

		expect(velocity.Magnitude).toBeCloseTo(0, 2)
	end)

	it("climbs at the configured speed on full collective", function()
		const velocity = settle({
			Collective = 1,
			RotorSpeed = 1,
			Cyclic = Vector2.zero,
			Altitude = 100,
		})

		expect(velocity.Y).toBeCloseTo(HelicopterConfig.MaxClimbSpeed, 1)
	end)

	it("stops climbing at the ceiling", function()
		const velocity = settle({
			Collective = 1,
			RotorSpeed = 1,
			Cyclic = Vector2.zero,
			Altitude = HelicopterConfig.Ceiling,
		})

		expect(velocity.Y).toBeCloseTo(0, 1)
	end)

	it("reaches the configured forward speed while holding altitude", function()
		const velocity = settle({
			Collective = HelicopterConfig.HoverCollective / math.cos(HelicopterConfig.MaxTilt),
			RotorSpeed = 1,
			Cyclic = Vector2.new(0, 1),
			Altitude = 100,
		})

		expect(-velocity.Z).toBeCloseTo(HelicopterConfig.MaxForwardSpeed, 1)
		expect(velocity.Y).toBeCloseTo(0, 1)
	end)

	it("moves right and sinks when it rolls right without more collective", function()
		const velocity = settle({
			Collective = HelicopterConfig.HoverCollective,
			RotorSpeed = 1,
			Cyclic = Vector2.new(1, 0),
			Altitude = 100,
		})

		expect(velocity.X).toBeGreaterThan(0)
		expect(velocity.Y).toBeLessThan(-1)
	end)

	it("limits the fall to the autorotation speed with the rotor stopped", function()
		const velocity = settle({
			Collective = 1,
			RotorSpeed = 0,
			Cyclic = Vector2.zero,
			Altitude = 100,
		})

		expect(velocity.Y).toBeCloseTo(-HelicopterConfig.AutorotationSpeed, 1)
	end)

	it("keeps diagonal input within the tilt limit", function()
		const attitude = HelicopterFlight.getTargetAttitude(0, Vector2.new(1, 1))

		const tilt = math.acos(attitude.UpVector.Y)
		expect(tilt).toBeLessThanOrEqual(HelicopterConfig.MaxTilt + 1e-4)
	end)

	it("takes the spool times to start and stop the rotor", function()
		const halfStarted =
			HelicopterFlight.stepRotorSpeed(0, true, HelicopterConfig.SpoolUpTime / 2)
		const stopped = HelicopterFlight.stepRotorSpeed(1, false, HelicopterConfig.SpoolDownTime)

		expect(halfStarted).toBeCloseTo(0.5, 5)
		expect(stopped).toBeCloseTo(0, 5)
	end)

	it("keeps the collective where it was left, within its travel", function()
		expect(HelicopterFlight.stepCollective(0.4, 0, 10)).toBe(0.4)
		expect(HelicopterFlight.stepCollective(0.4, 1, 10)).toBe(1)
		expect(HelicopterFlight.stepCollective(0.4, -1, 10)).toBe(0)
	end)
end)
