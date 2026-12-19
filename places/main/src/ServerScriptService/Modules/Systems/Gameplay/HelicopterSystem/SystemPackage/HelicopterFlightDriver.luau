--!strict

const HelicopterConfig = require("./HelicopterConfig")
const HelicopterFlight = require("./HelicopterFlight")
const HelicopterTypes = require("./HelicopterTypes")

--[[
	Turns controls into forces on one helicopter. Whoever owns its physics runs
	it: the pilot's client in flight, and the server when nobody is piloting.
]]
local Module = {}

const TORQUE_PER_MASS = 400
const UNPOWERED_AUTHORITY = 0.25
const MAX_YAW_LEAD = math.rad(25)
const GROUND_TOLERANCE = 0.75
-- Past this tilt it has crashed, so the stabilization stops fighting it.
const MIN_UPRIGHT = 0.2

local methods = {}
local metatable = { __index = methods }

type Fields = {
	_Model: Model,
	_Root: BasePart,
	_Force: VectorForce,
	_Attitude: AlignOrientation,
	_RaycastParams: RaycastParams,
	_Cyclic: Vector2,
	_TargetYaw: number,
}

export type FlightDriver = typeof(setmetatable({} :: Fields, metatable))

local function getYaw(cframe: CFrame): number
	local _, yaw = cframe:ToOrientation()
	return yaw
end

--[[
	Expects a model the server has already rigged.
]]
function Module.new(model: Model): FlightDriver
	const root = model.PrimaryPart :: BasePart
	const raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = { model }
	raycastParams.RespectCanCollide = true

	return setmetatable({
		_Model = model,
		_Root = root,
		_Force = root:FindFirstChild(HelicopterTypes.ForceName) :: VectorForce,
		_Attitude = root:FindFirstChild(HelicopterTypes.AttitudeName) :: AlignOrientation,
		_RaycastParams = raycastParams,
		_Cyclic = Vector2.zero,
		_TargetYaw = getYaw(root.CFrame),
	}, metatable)
end

function methods.IsGrounded(self: FlightDriver): boolean
	const groundOffset = self._Model:GetAttribute(HelicopterTypes.GroundOffsetAttribute) :: number
	const reach = Vector3.yAxis * -(groundOffset + GROUND_TOLERANCE)
	return workspace:Raycast(self._Root.Position, reach, self._RaycastParams) ~= nil
end

--[[
	Forgets the last pilot's inputs and takes the current heading as the target.
]]
function methods.Reset(self: FlightDriver)
	self._Cyclic = Vector2.zero
	self._TargetYaw = getYaw(self._Root.CFrame)
	self:Stop()
end

function methods.Stop(self: FlightDriver)
	self._Force.Force = Vector3.zero
	self._Attitude.MaxTorque = 0
end

function methods.Step(
	self: FlightDriver,
	controls: HelicopterTypes.Controls,
	rotorSpeed: number,
	deltaTime: number
)
	const root = self._Root
	const isGrounded = self:IsGrounded()
	if isGrounded and rotorSpeed == 0 then
		-- Without forces on it, the parked helicopter can sleep.
		self:Reset()
		return
	end

	const gravity = workspace.Gravity
	const mass = root.AssemblyMass
	const up = root.CFrame.UpVector
	const lift = HelicopterFlight.getLift(controls.Collective, rotorSpeed, root.Position.Y, gravity)
	const drag = HelicopterFlight.getDrag(root.AssemblyLinearVelocity, rotorSpeed, gravity)
	self._Force.Force = (up * lift + drag) * mass

	-- On the ground, control arrives as lift takes the weight off the skids.
	-- Otherwise tilting while parked would roll the helicopter over.
	const groundScale = if isGrounded then math.clamp(2 * lift / gravity - 1, 0, 1) else 1

	const cyclicGoal = Vector2.new(controls.Roll, controls.Pitch) * groundScale
	const blend = 1 - math.exp(-deltaTime / HelicopterConfig.CyclicSmoothing)
	self._Cyclic = self._Cyclic:Lerp(cyclicGoal, blend)

	-- The target heading can't run far ahead of a helicopter that is held back.
	const yaw = getYaw(root.CFrame)
	const nextYaw = self._TargetYaw - controls.Yaw * HelicopterConfig.YawRate * deltaTime
	const lead = (nextYaw - yaw + math.pi) % (2 * math.pi) - math.pi
	const leadLimit = MAX_YAW_LEAD * groundScale
	self._TargetYaw = yaw + math.clamp(lead, -leadLimit, leadLimit)

	const authority = if up.Y < MIN_UPRIGHT
		then 0
		else math.max(rotorSpeed, UNPOWERED_AUTHORITY) * groundScale
	self._Attitude.MaxTorque = mass * TORQUE_PER_MASS * authority
	self._Attitude.CFrame = HelicopterFlight.getTargetAttitude(self._TargetYaw, self._Cyclic)
end

return Module
