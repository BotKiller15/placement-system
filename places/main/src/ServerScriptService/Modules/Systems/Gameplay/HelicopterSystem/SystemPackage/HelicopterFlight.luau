--!strict

const HelicopterConfig = require("./HelicopterConfig")

-- Some drag grows with speed and the rest with its square, so the helicopter
-- keeps drifting at low speed instead of stopping by itself.
const LINEAR_DRAG_SHARE = 0.15
-- High, so autorotation takes over within about a second of the engine
-- stopping instead of waiting for the rotor to wind down.
const POWERED_DRAG_EXPONENT = 8

local Module = {}

--[[
	Moves rotor speed (0 to 1) toward full or stopped.
]]
function Module.stepRotorSpeed(rotorSpeed: number, isEngineOn: boolean, deltaTime: number): number
	if isEngineOn then
		return math.min(rotorSpeed + deltaTime / HelicopterConfig.SpoolUpTime, 1)
	end
	return math.max(rotorSpeed - deltaTime / HelicopterConfig.SpoolDownTime, 0)
end

--[[
	Moves the collective (0 to 1) by the input. With no input it stays put.
]]
function Module.stepCollective(collective: number, input: number, deltaTime: number): number
	return math.clamp(collective + input * HelicopterConfig.CollectiveRate * deltaTime, 0, 1)
end

--[[
	The acceleration the rotor gives along its own axis.
]]
function Module.getLift(
	collective: number,
	rotorSpeed: number,
	altitude: number,
	gravity: number
): number
	-- At the ceiling, full collective only just hovers.
	const fadeRange = HelicopterConfig.Ceiling - HelicopterConfig.CeilingFadeStart
	const fade = math.max((altitude - HelicopterConfig.CeilingFadeStart) / fadeRange, 0)
	const airDensity = math.max(1 - fade * (1 - HelicopterConfig.HoverCollective), 0)

	return gravity * (collective / HelicopterConfig.HoverCollective) * rotorSpeed ^ 2 * airDensity
end

--[[
	The acceleration from air resistance. It sets the top speeds in the config,
	and with the rotor stopped it holds the fall to the autorotation speed.
]]
function Module.getDrag(velocity: Vector3, rotorSpeed: number, gravity: number): Vector3
	const horizontal = Vector3.new(velocity.X, 0, velocity.Z)
	const speedRatio = horizontal.Magnitude / HelicopterConfig.MaxForwardSpeed
	const horizontalRate = gravity
		* math.tan(HelicopterConfig.MaxTilt)
		/ HelicopterConfig.MaxForwardSpeed
		* (LINEAR_DRAG_SHARE + (1 - LINEAR_DRAG_SHARE) * speedRatio)

	const spareLift = gravity * (1 / HelicopterConfig.HoverCollective - 1)
	const poweredRate = spareLift / HelicopterConfig.MaxClimbSpeed
	const autorotationRate = gravity / HelicopterConfig.AutorotationSpeed
	const verticalRate = autorotationRate
		+ (poweredRate - autorotationRate) * rotorSpeed ^ POWERED_DRAG_EXPONENT

	return -horizontal * horizontalRate - Vector3.yAxis * velocity.Y * verticalRate
end

--[[
	The attitude to hold for a cyclic input, where X is roll and Y is pitch.
	No input is level flight.
]]
function Module.getTargetAttitude(yaw: number, cyclic: Vector2): CFrame
	const limited = if cyclic.Magnitude > 1 then cyclic.Unit else cyclic
	return CFrame.fromOrientation(
		-limited.Y * HelicopterConfig.MaxTilt,
		yaw,
		-limited.X * HelicopterConfig.MaxTilt
	)
end

return Module
