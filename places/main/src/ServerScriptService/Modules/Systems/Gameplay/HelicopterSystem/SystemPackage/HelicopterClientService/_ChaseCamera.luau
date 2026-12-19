--!strict

const Players = game:GetService("Players")
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

--[[
	The pilot's camera. It trails the helicopter's heading, the right mouse
	button orbits it, and the wheel zooms.
]]
local Module = {}

const RENDER_STEP_NAME = "HelicopterChaseCamera"
const FOCUS_HEIGHT = 6
const DEFAULT_PITCH = math.rad(-14)
const MIN_PITCH = math.rad(-75)
const MAX_PITCH = math.rad(35)
const MIN_DISTANCE = 22
const MAX_DISTANCE = 80
const DEFAULT_DISTANCE = 42
const ZOOM_STEP = 5
const ORBIT_SENSITIVITY = math.rad(0.35) -- per pixel
const HEADING_SMOOTHING = 0.3
const ZOOM_SMOOTHING = 0.12
const RECENTER_DELAY = 2
const RECENTER_SMOOTHING = 0.6
const WALL_MARGIN = 1

local connections: { RBXScriptConnection } = {}
local isOrbiting = false

local function approachAngle(current: number, goal: number, blend: number): number
	const difference = (goal - current + math.pi) % (2 * math.pi) - math.pi
	return current + difference * blend
end

local function getBlend(deltaTime: number, smoothing: number): number
	return 1 - math.exp(-deltaTime / smoothing)
end

local function setOrbiting(shouldOrbit: boolean)
	isOrbiting = shouldOrbit
	UserInputService.MouseBehavior = if shouldOrbit
		then Enum.MouseBehavior.LockCurrentPosition
		else Enum.MouseBehavior.Default
end

--[[
	Takes over the camera until Module.stop.
]]
function Module.start(model: Model, root: BasePart)
	local _, heading = root.CFrame:ToOrientation()
	local yawOffset = 0
	local pitch = DEFAULT_PITCH
	local distance = DEFAULT_DISTANCE
	local distanceGoal = DEFAULT_DISTANCE
	local timeSinceOrbit = RECENTER_DELAY

	const raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = { model, Players.LocalPlayer.Character :: Instance }
	raycastParams.RespectCanCollide = true

	local function onInputBegan(input: InputObject, wasProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseButton2 and not wasProcessed then
			setOrbiting(true)
		end
	end

	local function onInputEnded(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			setOrbiting(false)
		end
	end

	local function onInputChanged(input: InputObject, wasProcessed: boolean)
		if input.UserInputType == Enum.UserInputType.MouseWheel and not wasProcessed then
			const goal = distanceGoal - input.Position.Z * ZOOM_STEP
			distanceGoal = math.clamp(goal, MIN_DISTANCE, MAX_DISTANCE)
		end
	end

	table.insert(connections, UserInputService.InputBegan:Connect(onInputBegan))
	table.insert(connections, UserInputService.InputEnded:Connect(onInputEnded))
	table.insert(connections, UserInputService.InputChanged:Connect(onInputChanged))

	local function update(deltaTime: number)
		const camera = workspace.CurrentCamera
		if not camera or not root:IsDescendantOf(workspace) then
			return
		end
		-- The default camera scripts can set this back while the pilot is seated.
		camera.CameraType = Enum.CameraType.Scriptable

		if isOrbiting then
			const delta = UserInputService:GetMouseDelta() * ORBIT_SENSITIVITY
			yawOffset -= delta.X
			pitch = math.clamp(pitch - delta.Y, MIN_PITCH, MAX_PITCH)
			timeSinceOrbit = 0
		else
			timeSinceOrbit += deltaTime
		end
		if timeSinceOrbit >= RECENTER_DELAY then
			const blend = getBlend(deltaTime, RECENTER_SMOOTHING)
			yawOffset = approachAngle(yawOffset, 0, blend)
			pitch += (DEFAULT_PITCH - pitch) * blend
		end

		const _, rootYaw = root.CFrame:ToOrientation()
		heading = approachAngle(heading, rootYaw, getBlend(deltaTime, HEADING_SMOOTHING))
		distance += (distanceGoal - distance) * getBlend(deltaTime, ZOOM_SMOOTHING)

		const focus = root.Position + Vector3.yAxis * FOCUS_HEIGHT
		const rotation = CFrame.fromOrientation(pitch, heading + yawOffset, 0)
		const backward = -rotation.LookVector
		const wall = workspace:Raycast(focus, backward * distance, raycastParams)
		const reach = if wall then math.max(wall.Distance - WALL_MARGIN, 0) else distance
		camera.CFrame = rotation + focus + backward * reach
		camera.Focus = CFrame.new(focus)
	end
	RunService:BindToRenderStep(RENDER_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, update)
end

function Module.stop()
	RunService:UnbindFromRenderStep(RENDER_STEP_NAME)
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	setOrbiting(false)

	const camera = workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
end

return Module
