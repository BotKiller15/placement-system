--!strict

const HelicopterConfig = require("./HelicopterConfig")

--[[
	Checks the positions a pilot's client reports. Each helicopter has a
	distance budget that refills at the speed limit and is spent by moving, so
	a burst of late updates passes while a teleport or sustained speeding
	doesn't.
]]
local Module = {}

const MAX_BUDGET = HelicopterConfig.SpeedLimit * HelicopterConfig.LagAllowance

local methods = {}
local metatable = { __index = methods }

type Fields = {
	_LastPosition: Vector3,
	_Budget: number,
}

export type MotionGuard = typeof(setmetatable({} :: Fields, metatable))

function Module.new(position: Vector3): MotionGuard
	return setmetatable({
		_LastPosition = position,
		_Budget = MAX_BUDGET,
	}, metatable)
end

--[[
	Records a new position and returns whether it is believable. After a false,
	call Reset with the position the helicopter was moved back to.
]]
function methods.Check(self: MotionGuard, position: Vector3, deltaTime: number): boolean
	const distance = (position - self._LastPosition).Magnitude
	self._LastPosition = position
	self._Budget =
		math.min(self._Budget + HelicopterConfig.SpeedLimit * deltaTime - distance, MAX_BUDGET)

	-- Written so that a NaN position fails both comparisons.
	const isWithinBudget = self._Budget >= 0
	const isBelowCeiling = position.Y <= HelicopterConfig.Ceiling + HelicopterConfig.CeilingMargin
	return isWithinBudget and isBelowCeiling
end

--[[
	Whether recent movement was ordinary, which makes the current position a
	good one to return to later.
]]
function methods.IsSettled(self: MotionGuard): boolean
	return self._Budget >= MAX_BUDGET * 0.5
end

function methods.Reset(self: MotionGuard, position: Vector3)
	self._LastPosition = position
	self._Budget = MAX_BUDGET
end

return Module
