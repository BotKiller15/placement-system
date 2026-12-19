--!strict

const CollectionService = game:GetService("CollectionService")
const Players = game:GetService("Players")
const ProximityPromptService = game:GetService("ProximityPromptService")
const RunService = game:GetService("RunService")

const Vide = require("@game/ReplicatedStorage/Packages/vide")
const create = Vide.create
const source = Vide.source

const HelicopterFlight = require("./HelicopterFlight")
const HelicopterFlightDriver = require("./HelicopterFlightDriver")
const HelicopterNetwork = require("./HelicopterNetwork")
const HelicopterTypes = require("./HelicopterTypes")
const _ChaseCamera = require("@self/_ChaseCamera")
const _FlightHud = require("@self/_FlightHud")
const _FlightInput = require("@self/_FlightInput")
const _HelicopterView = require("@self/_HelicopterView")
const _placeBesideSeat = require("@self/_placeBesideSeat")

const REPORT_INTERVAL = 0.1
const REFERENCE_SHORT_SIDE = 1080 -- the screen height the HUD is sized for

type Flight = {
	Model: Model,
	Root: BasePart,
	Driver: HelicopterFlightDriver.FlightDriver,
	Collective: number,
	ReportedCollective: number,
	TimeSinceReport: number,
}

local Module = {}

local views: { [Model]: _HelicopterView.HelicopterView? } = {}
local currentSeat: BasePart? = nil
local currentFlight: Flight? = nil
local pilotHumanoid: Humanoid? = nil

const isSeated = source(false)
const isPilot = source(false)
const altitude = source(0)
const speed = source(0)
const climbRate = source(0)
const shownCollective = source(0)
const engineState = source("Off" :: _FlightHud.EngineState)

local function getHelicopter(seat: BasePart): Model?
	const model = seat:FindFirstAncestorWhichIsA("Model")
	if model and model:HasTag(HelicopterTypes.HelicopterTag) then
		return model
	end
	return nil
end

local function isEngineOn(model: Model): boolean
	return model:GetAttribute(HelicopterTypes.EngineAttribute) == true
end

local function startFlight(model: Model)
	const root = model.PrimaryPart
	if not root then
		return
	end
	const driver = HelicopterFlightDriver.new(model)
	driver:Reset()
	currentFlight = {
		Model = model,
		Root = root,
		Driver = driver,
		Collective = 0,
		ReportedCollective = 0,
		TimeSinceReport = 0,
	}
	_FlightInput.enableFlight()
	_ChaseCamera.start(model, root)
end

local function leaveSeat()
	if not currentSeat then
		return
	end
	currentSeat = nil
	_FlightInput.disable()
	ProximityPromptService.Enabled = true
	if currentFlight then
		currentFlight = nil
		_ChaseCamera.stop()
	end
	if pilotHumanoid then
		pilotHumanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		pilotHumanoid = nil
	end
	isSeated(false)
end

local function stepOut(humanoid: Humanoid, seat: BasePart)
	const model = getHelicopter(seat)
	const character = humanoid.Parent
	if humanoid.Health <= 0 or not model or not model.PrimaryPart then
		return
	end
	if character and character:IsA("Model") then
		_placeBesideSeat(character, seat, model, model.PrimaryPart)
	end
end

local function onSeatPartChanged(humanoid: Humanoid)
	const previousSeat = currentSeat
	leaveSeat()
	const seat = humanoid.SeatPart
	if previousSeat and not seat then
		stepOut(humanoid, previousSeat)
	end
	const model = seat and getHelicopter(seat)
	if not seat or not model then
		return
	end

	currentSeat = seat
	-- The prompts share the E key with turning, and nobody needs them aboard.
	ProximityPromptService.Enabled = false
	const isPilotSeat = seat:GetAttribute(HelicopterTypes.SeatRoleAttribute) == "Pilot"
	if isPilotSeat then
		-- A jump would throw the pilot out of the seat.
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		pilotHumanoid = humanoid
		startFlight(model)
	else
		_FlightInput.enableRide()
	end
	isPilot(isPilotSeat)
	isSeated(true)
end

local function onCharacterAddedAsync(character: Model)
	leaveSeat()
	const humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		onSeatPartChanged(humanoid)
	end)
	humanoid.Died:Connect(leaveSeat)
	onSeatPartChanged(humanoid)
end

local function reportCollective(flight: Flight, deltaTime: number)
	flight.TimeSinceReport += deltaTime
	if flight.TimeSinceReport < REPORT_INTERVAL then
		return
	end
	if flight.Collective == flight.ReportedCollective then
		return
	end
	flight.TimeSinceReport = 0
	flight.ReportedCollective = flight.Collective
	HelicopterNetwork.ReportCollective:FireServer(flight.Collective)
end

local function getEngineState(model: Model, rotorSpeed: number): _FlightHud.EngineState
	if isEngineOn(model) then
		return if rotorSpeed >= 1 then "On" else "Starting"
	end
	return if rotorSpeed > 0 then "Stopping" else "Off"
end

local function updateHud(flight: Flight, rotorSpeed: number)
	const velocity = flight.Root.AssemblyLinearVelocity
	altitude(math.max(math.round(flight.Root.Position.Y), 0))
	speed(math.round((velocity * Vector3.new(1, 0, 1)).Magnitude))
	climbRate(math.round(velocity.Y))
	shownCollective(flight.Collective)
	engineState(getEngineState(flight.Model, rotorSpeed))
end

local function stepFlight(flight: Flight, rotorSpeed: number, deltaTime: number)
	const cyclic, yaw, collectiveInput = _FlightInput.read()
	flight.Collective =
		HelicopterFlight.stepCollective(flight.Collective, collectiveInput, deltaTime)
	const controls: HelicopterTypes.Controls = {
		Pitch = cyclic.Y,
		Roll = cyclic.X,
		Yaw = yaw,
		Collective = flight.Collective,
	}
	flight.Driver:Step(controls, rotorSpeed, deltaTime)
	reportCollective(flight, deltaTime)
	updateHud(flight, rotorSpeed)
end

local function onPreSimulation(deltaTime: number)
	const flight = currentFlight
	for model, view in views do
		if not view then
			continue
		end
		if flight and flight.Model == model then
			view:Step(flight.Collective, deltaTime)
			stepFlight(flight, view.RotorSpeed, deltaTime)
		else
			const collective = model:GetAttribute(HelicopterTypes.CollectiveAttribute)
			view:Step(if typeof(collective) == "number" then collective else 0, deltaTime)
		end
	end
end

local function addView(model: Model)
	const root = model.PrimaryPart
	if root and not views[model] then
		views[model] = _HelicopterView.new(model, root)
	end
end

local function onHelicopterAdded(model: Instance)
	if not model:IsA("Model") then
		return
	end
	addView(model)
	-- The primary part can arrive after the tag does.
	model:GetPropertyChangedSignal("PrimaryPart"):Connect(function()
		addView(model)
	end)
end

local function onHelicopterRemoved(model: Instance)
	const view = views[model :: Model]
	if view then
		views[model :: Model] = nil
		view:Destroy()
	end
end

local function getHudScale(): number
	const camera = workspace.CurrentCamera
	if not camera then
		return 1
	end
	const viewport = camera.ViewportSize
	return math.max(math.min(viewport.X, viewport.Y) / REFERENCE_SHORT_SIDE, 1)
end

local function hudScreen()
	const scale = source(getHudScale())
	const camera = workspace.CurrentCamera
	if camera then
		Vide.cleanup(camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			scale(getHudScale())
		end))
	end

	return create("ScreenGui")({
		Name = "HelicopterHud",
		Enabled = isSeated,

		create("UIScale")({ Scale = scale }),
		_FlightHud({
			IsPilot = isPilot,
			Altitude = altitude,
			Speed = speed,
			ClimbRate = climbRate,
			Collective = shownCollective,
			Engine = engineState,
		}),
	})
end

function Module:Init()
	_FlightInput.setUp({
		EngineToggled = function()
			if currentFlight then
				HelicopterNetwork.SetEngine:FireServer(not isEngineOn(currentFlight.Model))
			end
		end,
		ExitRequested = function()
			HelicopterNetwork.RequestExit:FireServer()
		end,
	})

	const tag = HelicopterTypes.HelicopterTag
	CollectionService:GetInstanceAddedSignal(tag):Connect(onHelicopterAdded)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(onHelicopterRemoved)
	for _, model in CollectionService:GetTagged(tag) do
		onHelicopterAdded(model)
	end
	RunService.PreSimulation:Connect(onPreSimulation)
end

function Module:Start()
	const player = Players.LocalPlayer
	player.CharacterAdded:Connect(onCharacterAddedAsync)
	if player.Character then
		task.spawn(onCharacterAddedAsync, player.Character)
	end

	task.spawn(function()
		Vide.mount(hudScreen, player:WaitForChild("PlayerGui"))
	end)
end

return Module
