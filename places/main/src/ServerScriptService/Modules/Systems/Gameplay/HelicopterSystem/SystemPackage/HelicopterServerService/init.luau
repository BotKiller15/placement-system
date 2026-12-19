--!strict

const CollectionService = game:GetService("CollectionService")
const Players = game:GetService("Players")
const RunService = game:GetService("RunService")

const HelicopterConfig = require("./HelicopterConfig")
const HelicopterFlight = require("./HelicopterFlight")
const HelicopterFlightDriver = require("./HelicopterFlightDriver")
const HelicopterMotionGuard = require("./HelicopterMotionGuard")
const HelicopterNetwork = require("./HelicopterNetwork")
const HelicopterTypes = require("./HelicopterTypes")
const rigHelicopter = require("@self/_rigHelicopter")

const CHECK_INTERVAL = 0.1
const ENGINE_COOLDOWN = 0.25
const COLLECTIVE_COOLDOWN = 0.05
-- Below this, the up axis is far enough over that it can't take off again.
const FLIPPED_UPRIGHT = 0.35
const IDLE_CONTROLS: HelicopterTypes.Controls = { Pitch = 0, Roll = 0, Yaw = 0, Collective = 0 }

type Helicopter = {
	Pad: BasePart,
	Model: Model,
	Root: BasePart,
	PilotSeat: Seat,
	Seats: { Seat },
	Pilot: Player?,
	CouldPilotLockMouse: boolean,
	Driver: HelicopterFlightDriver.FlightDriver,
	Guard: HelicopterMotionGuard.MotionGuard,
	SafeCFrame: CFrame,
	RotorSpeed: number,
	HoldTime: number,
	FlippedTime: number,
	AbandonedTime: number,
	LastEngineChange: number,
	LastCollectiveChange: number,
}

local Module = {}

local helicoptersByPad: { [BasePart]: Helicopter? } = {}
local timeSinceCheck = 0

local function getPilotedHelicopter(player: Player): Helicopter?
	for _, helicopter in helicoptersByPad do
		if helicopter and helicopter.Pilot == player then
			return helicopter
		end
	end
	return nil
end

local function getOccupiedSeat(player: Player): Seat?
	const humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	for _, helicopter in helicoptersByPad do
		if helicopter then
			for _, seat in helicopter.Seats do
				if seat.Occupant == humanoid then
					return seat
				end
			end
		end
	end
	return nil
end

local function getParkedCFrame(pad: BasePart, model: Model): CFrame
	const groundOffset = model:GetAttribute(HelicopterTypes.GroundOffsetAttribute) :: number
	return pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + groundOffset, 0)
end

-- Seating can hand ownership back to the engine, so this also runs on every
-- check and not only when the pilot changes.
local function applyNetworkOwner(helicopter: Helicopter)
	const root = helicopter.Root
	if root.Anchored or not root:IsDescendantOf(workspace) then
		return
	end
	if root:GetNetworkOwnershipAuto() or root:GetNetworkOwner() ~= helicopter.Pilot then
		root:SetNetworkOwner(helicopter.Pilot)
	end
end

-- The occupant's client then moves its character out of the cabin.
local function ejectOccupant(seat: Seat)
	const humanoid = seat.Occupant
	if not humanoid then
		return
	end
	const seatWeld = seat:FindFirstChild("SeatWeld")
	if seatWeld then
		seatWeld:Destroy()
	end
	humanoid.Sit = false
end

local function setPilot(helicopter: Helicopter, pilot: Player?)
	if pilot == helicopter.Pilot then
		return
	end

	-- Left Shift lowers the collective, so it can't also toggle Shift Lock.
	-- Only the server may change this setting.
	if helicopter.Pilot then
		helicopter.Pilot.DevEnableMouseLock = helicopter.CouldPilotLockMouse
	end
	if pilot then
		helicopter.CouldPilotLockMouse = pilot.DevEnableMouseLock
		pilot.DevEnableMouseLock = false
	end

	helicopter.Pilot = pilot
	helicopter.Model:SetAttribute(HelicopterTypes.EngineAttribute, false)
	helicopter.Model:SetAttribute(HelicopterTypes.CollectiveAttribute, 0)
	helicopter.Driver:Reset()
	helicopter.Guard:Reset(helicopter.Root.Position)
	helicopter.SafeCFrame = helicopter.Root.CFrame
	applyNetworkOwner(helicopter)
end

local function setUpSeat(helicopter: Helicopter, seat: Seat)
	-- Players sit through the prompt only, never by brushing against the seat.
	seat.CanTouch = false

	const isPilotSeat = seat == helicopter.PilotSeat
	const prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = if isPilotSeat then "Fly" else "Ride"
	prompt.ObjectText = if isPilotSeat then "Pilot seat" else "Passenger seat"
	prompt.MaxActivationDistance = HelicopterConfig.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = seat

	prompt.Triggered:Connect(function(player)
		const character = player.Character
		const humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or seat.Occupant then
			return
		end
		seat:Sit(humanoid)
	end)

	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		prompt.Enabled = seat.Occupant == nil
		if isPilotSeat then
			const occupant = seat.Occupant
			const pilot = occupant and Players:GetPlayerFromCharacter(occupant.Parent)
			setPilot(helicopter, pilot or nil)
		end
		applyNetworkOwner(helicopter)
	end)
end

local function spawnHelicopter(pad: BasePart, template: Model)
	const model = template:Clone()
	const root = rigHelicopter(model)

	local seats: { Seat } = {}
	local pilotSeat: Seat? = nil
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("Seat") then
			table.insert(seats, descendant)
			if descendant:GetAttribute(HelicopterTypes.SeatRoleAttribute) == "Pilot" then
				pilotSeat = descendant
			end
		end
	end
	if not pilotSeat then
		error(`Helicopter template {template.Name} needs a Seat with SeatRole = "Pilot"`)
	end

	const parkedCFrame = getParkedCFrame(pad, model)
	model:PivotTo(parkedCFrame)
	model:SetAttribute(HelicopterTypes.EngineAttribute, false)
	model:SetAttribute(HelicopterTypes.CollectiveAttribute, 0)

	const helicopter: Helicopter = {
		Pad = pad,
		Model = model,
		Root = root,
		PilotSeat = pilotSeat,
		Seats = seats,
		Pilot = nil,
		CouldPilotLockMouse = true,
		Driver = HelicopterFlightDriver.new(model),
		Guard = HelicopterMotionGuard.new(parkedCFrame.Position),
		SafeCFrame = parkedCFrame,
		RotorSpeed = 0,
		HoldTime = 0,
		FlippedTime = 0,
		AbandonedTime = 0,
		LastEngineChange = 0,
		LastCollectiveChange = 0,
	}
	for _, seat in seats do
		setUpSeat(helicopter, seat)
	end

	model:AddTag(HelicopterTypes.HelicopterTag)
	model.Parent = workspace
	helicoptersByPad[pad] = helicopter
	applyNetworkOwner(helicopter)
end

local function moveTo(helicopter: Helicopter, cframe: CFrame)
	const root = helicopter.Root
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	helicopter.Model:PivotTo(cframe)
	helicopter.Driver:Reset()
	helicopter.Guard:Reset(cframe.Position)
	helicopter.SafeCFrame = cframe
end

local function returnToPad(helicopter: Helicopter)
	for _, seat in helicopter.Seats do
		ejectOccupant(seat)
	end
	helicopter.Root.Anchored = false
	setPilot(helicopter, nil)
	helicopter.RotorSpeed = 0
	helicopter.HoldTime = 0
	helicopter.FlippedTime = 0
	helicopter.AbandonedTime = 0
	moveTo(helicopter, getParkedCFrame(helicopter.Pad, helicopter.Model))
end

local function checkPilotMotion(helicopter: Helicopter, deltaTime: number)
	const root = helicopter.Root
	if helicopter.HoldTime > 0 then
		helicopter.HoldTime -= deltaTime
		if helicopter.HoldTime <= 0 then
			root.Anchored = false
			applyNetworkOwner(helicopter)
		end
		return
	end

	if not helicopter.Pilot then
		return
	end

	if not helicopter.Guard:Check(root.Position, deltaTime) then
		-- Anchoring takes the physics away from the client during the hold, so
		-- its late updates can't undo the correction.
		root.Anchored = true
		moveTo(helicopter, helicopter.SafeCFrame)
		helicopter.HoldTime = HelicopterConfig.CorrectionHoldTime
	elseif helicopter.Guard:IsSettled() then
		helicopter.SafeCFrame = root.CFrame
	end
end

local function hasOccupants(helicopter: Helicopter): boolean
	for _, seat in helicopter.Seats do
		if seat.Occupant then
			return true
		end
	end
	return false
end

local function needsReset(helicopter: Helicopter, deltaTime: number): boolean
	const root = helicopter.Root
	const pad = helicopter.Pad

	const isFlipped = root.CFrame.UpVector.Y < FLIPPED_UPRIGHT
	helicopter.FlippedTime = if isFlipped then helicopter.FlippedTime + deltaTime else 0

	const isAway = (root.Position - pad.Position).Magnitude > HelicopterConfig.AbandonedDistance
	const isAbandoned = isAway and not hasOccupants(helicopter)
	helicopter.AbandonedTime = if isAbandoned then helicopter.AbandonedTime + deltaTime else 0

	return helicopter.FlippedTime >= HelicopterConfig.FlippedResetTime
		or helicopter.AbandonedTime >= HelicopterConfig.AbandonedResetTime
		or root.Position.Y < pad.Position.Y - HelicopterConfig.FallResetDepth
end

local function checkHelicopters(deltaTime: number)
	for _, helicopter in helicoptersByPad do
		if not helicopter then
			continue
		end
		checkPilotMotion(helicopter, deltaTime)
		if needsReset(helicopter, deltaTime) then
			returnToPad(helicopter)
		end
		applyNetworkOwner(helicopter)
	end
end

local function onPreSimulation(deltaTime: number)
	for _, helicopter in helicoptersByPad do
		if not helicopter then
			continue
		end
		const isEngineOn = helicopter.Model:GetAttribute(HelicopterTypes.EngineAttribute) == true
		helicopter.RotorSpeed =
			HelicopterFlight.stepRotorSpeed(helicopter.RotorSpeed, isEngineOn, deltaTime)
		if not helicopter.Pilot then
			helicopter.Driver:Step(IDLE_CONTROLS, helicopter.RotorSpeed, deltaTime)
		end
	end

	timeSinceCheck += deltaTime
	if timeSinceCheck >= CHECK_INTERVAL then
		checkHelicopters(timeSinceCheck)
		timeSinceCheck = 0
	end
end

local function onSetEngine(player: Player, isOn: unknown)
	const helicopter = getPilotedHelicopter(player)
	if not helicopter or typeof(isOn) ~= "boolean" then
		return
	end
	const now = os.clock()
	if now - helicopter.LastEngineChange < ENGINE_COOLDOWN then
		return
	end
	helicopter.LastEngineChange = now
	helicopter.Model:SetAttribute(HelicopterTypes.EngineAttribute, isOn)
end

local function onReportCollective(player: Player, collective: unknown)
	const helicopter = getPilotedHelicopter(player)
	if not helicopter or typeof(collective) ~= "number" then
		return
	end
	-- Written so that NaN fails it.
	if not (collective >= 0 and collective <= 1) then
		return
	end
	const now = os.clock()
	if now - helicopter.LastCollectiveChange < COLLECTIVE_COOLDOWN then
		return
	end
	helicopter.LastCollectiveChange = now
	helicopter.Model:SetAttribute(HelicopterTypes.CollectiveAttribute, collective)
end

local function onRequestExit(player: Player)
	const seat = getOccupiedSeat(player)
	if seat then
		ejectOccupant(seat)
	end
end

--[[
	Gives every part with the tag a helicopter cloned from the template, now and
	whenever one is added. A pad keeps its helicopter until the pad is removed.
]]
function Module:RegisterPadTag(tag: string, template: Model)
	local function onPadAdded(pad: Instance)
		if not pad:IsA("BasePart") or helicoptersByPad[pad] then
			return
		end
		spawnHelicopter(pad, template)
	end

	CollectionService:GetInstanceAddedSignal(tag):Connect(onPadAdded)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(pad)
		const helicopter = helicoptersByPad[pad :: BasePart]
		if helicopter then
			helicoptersByPad[pad :: BasePart] = nil
			helicopter.Model:Destroy()
		end
	end)
	for _, pad in CollectionService:GetTagged(tag) do
		onPadAdded(pad)
	end
end

function Module:Init()
	HelicopterNetwork.SetEngine.OnServerEvent:Connect(onSetEngine)
	HelicopterNetwork.ReportCollective.OnServerEvent:Connect(onReportCollective)
	HelicopterNetwork.RequestExit.OnServerEvent:Connect(onRequestExit)
	RunService.PreSimulation:Connect(onPreSimulation)
end

return Module
