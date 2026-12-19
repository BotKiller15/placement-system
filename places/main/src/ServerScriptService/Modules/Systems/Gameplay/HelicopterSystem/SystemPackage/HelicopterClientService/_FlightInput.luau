--!strict

const ReplicatedStorage = game:GetService("ReplicatedStorage")

--[[
	The flight keys. While a context is on, it outranks the default character
	controls and hides these keys from them, so Space climbs instead of jumping.
]]
local Module = {}

const CONTEXT_PRIORITY = 3000

type Contexts = {
	Flight: InputContext,
	Ride: InputContext,
	Cyclic: InputAction,
	Yaw: InputAction,
	Collective: InputAction,
}

export type Handlers = {
	EngineToggled: () -> (),
	ExitRequested: () -> (),
}

local contexts: Contexts? = nil

local function createContext(name: string): InputContext
	const context = Instance.new("InputContext")
	context.Name = name
	context.Priority = CONTEXT_PRIORITY
	context.Sink = true
	context.Enabled = false
	context.Parent = ReplicatedStorage
	return context
end

local function createAction(
	context: InputContext,
	name: string,
	actionType: Enum.InputActionType
): (InputAction, InputBinding)
	const action = Instance.new("InputAction")
	action.Name = name
	action.Type = actionType
	const binding = Instance.new("InputBinding")
	binding.Parent = action
	action.Parent = context
	return action, binding
end

local function createExitAction(context: InputContext, handlers: Handlers)
	const exit, exitBinding = createAction(context, "Exit", Enum.InputActionType.Bool)
	exitBinding.KeyCode = Enum.KeyCode.F
	exit.Pressed:Connect(handlers.ExitRequested)
end

--[[
	Creates the actions, switched off. Call it once.
]]
function Module.setUp(handlers: Handlers)
	const flight = createContext("HelicopterFlight")
	const ride = createContext("HelicopterRide")

	const cyclic, cyclicBinding = createAction(flight, "Cyclic", Enum.InputActionType.Direction2D)
	cyclicBinding.Up = Enum.KeyCode.W
	cyclicBinding.Down = Enum.KeyCode.S
	cyclicBinding.Left = Enum.KeyCode.A
	cyclicBinding.Right = Enum.KeyCode.D

	const yaw, yawBinding = createAction(flight, "Yaw", Enum.InputActionType.Direction1D)
	yawBinding.Up = Enum.KeyCode.E
	yawBinding.Down = Enum.KeyCode.Q

	const collective, collectiveBinding =
		createAction(flight, "Collective", Enum.InputActionType.Direction1D)
	collectiveBinding.Up = Enum.KeyCode.Space
	collectiveBinding.Down = Enum.KeyCode.LeftShift

	const engine, engineBinding = createAction(flight, "Engine", Enum.InputActionType.Bool)
	engineBinding.KeyCode = Enum.KeyCode.R
	engine.Pressed:Connect(handlers.EngineToggled)

	createExitAction(flight, handlers)
	createExitAction(ride, handlers)

	contexts = {
		Flight = flight,
		Ride = ride,
		Cyclic = cyclic,
		Yaw = yaw,
		Collective = collective,
	}
end

function Module.enableFlight()
	if contexts then
		contexts.Flight.Enabled = true
	end
end

function Module.enableRide()
	if contexts then
		contexts.Ride.Enabled = true
	end
end

function Module.disable()
	if contexts then
		contexts.Flight.Enabled = false
		contexts.Ride.Enabled = false
	end
end

--[[
	The cyclic (X is roll, Y is pitch), the yaw, and the collective input, each
	from -1 to 1.
]]
function Module.read(): (Vector2, number, number)
	if not contexts then
		return Vector2.zero, 0, 0
	end
	return contexts.Cyclic:GetState() :: Vector2,
		contexts.Yaw:GetState() :: number,
		contexts.Collective:GetState() :: number
end

return Module
