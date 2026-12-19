--!strict

const HelicopterConfig = require("../HelicopterConfig")
const HelicopterFlight = require("../HelicopterFlight")
const HelicopterTypes = require("../HelicopterTypes")

--[[
	What this client sees and hears of one helicopter: spinning rotors and
	engine sound, worked out from the engine state the server replicates.
]]
local Module = {}

const DISC_NAME = "BlurDisc"
const BLADE_NAME = "Blade"
const MAIN_ROTOR_RATE = 25 -- radians per second
const TAIL_ROTOR_RATE = 40
const BLUR_START = 0.4
const DISC_TRANSPARENCY = 0.75
const BLADE_TRANSPARENCY = 0.6
const MIN_PLAYBACK_SPEED = 0.4
const COLLECTIVE_PITCH = 0.15
const COLLECTIVE_VOLUME = 0.4
const SILENT_ROTOR_SPEED = 0.02

type Rotor = {
	Motor: Motor6D,
	Rate: number,
	Angle: number,
	Blades: { BasePart },
	Disc: BasePart?,
}

local methods = {}
local metatable = { __index = methods }

type Fields = {
	RotorSpeed: number,
	_Model: Model,
	_Rotors: { Rotor },
	_Sound: AudioPlayer,
	_Emitter: AudioEmitter,
	_Blur: number,
}

export type HelicopterView = typeof(setmetatable({} :: Fields, metatable))

local function findRotor(model: Model, root: BasePart, name: string, rate: number): Rotor?
	const rotor = model:FindFirstChild(name)
	const motor = root:FindFirstChild(name .. HelicopterTypes.MotorSuffix)
	if not rotor or not motor or not motor:IsA("Motor6D") then
		return nil
	end

	const blades: { BasePart } = {}
	for _, child in rotor:GetChildren() do
		if child:IsA("BasePart") and child.Name == BLADE_NAME then
			table.insert(blades, child)
		end
	end
	return {
		Motor = motor,
		Rate = rate,
		Angle = 0,
		Blades = blades,
		Disc = rotor:FindFirstChild(DISC_NAME) :: BasePart?,
	}
end

local function createSound(root: BasePart): (AudioPlayer, AudioEmitter)
	const sound = Instance.new("AudioPlayer")
	sound.Name = "RotorSound"
	sound.Asset = HelicopterConfig.RotorSoundId
	sound.Looping = true
	sound.Volume = 0

	const emitter = Instance.new("AudioEmitter")
	emitter.Name = "RotorEmitter"
	emitter:SetDistanceAttenuation({
		[0] = 1,
		[40] = 0.8,
		[HelicopterConfig.RotorSoundRange / 2] = 0.2,
		[HelicopterConfig.RotorSoundRange] = 0,
	})

	const wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = emitter
	wire.Parent = emitter

	sound.Parent = root
	emitter.Parent = root
	return sound, emitter
end

function Module.new(model: Model, root: BasePart): HelicopterView
	const rotors: { Rotor } = {}
	const mainRotor = findRotor(model, root, HelicopterTypes.MainRotorName, MAIN_ROTOR_RATE)
	if mainRotor then
		table.insert(rotors, mainRotor)
	end
	const tailRotor = findRotor(model, root, HelicopterTypes.TailRotorName, TAIL_ROTOR_RATE)
	if tailRotor then
		table.insert(rotors, tailRotor)
	end

	const sound, emitter = createSound(root)
	const isEngineOn = model:GetAttribute(HelicopterTypes.EngineAttribute) == true
	return setmetatable({
		-- A helicopter already running when it streams in starts at full speed.
		RotorSpeed = if isEngineOn then 1 else 0,
		_Model = model,
		_Rotors = rotors,
		_Sound = sound,
		_Emitter = emitter,
		_Blur = 0,
	}, metatable)
end

--[[
	Call it before physics, which is when the engine reads motor transforms.
]]
function methods.Step(self: HelicopterView, collective: number, deltaTime: number)
	const isEngineOn = self._Model:GetAttribute(HelicopterTypes.EngineAttribute) == true
	self.RotorSpeed = HelicopterFlight.stepRotorSpeed(self.RotorSpeed, isEngineOn, deltaTime)
	self:_UpdateRotors(deltaTime)
	self:_UpdateSound(collective)
end

function methods._UpdateRotors(self: HelicopterView, deltaTime: number)
	const blur = math.clamp((self.RotorSpeed - BLUR_START) / (1 - BLUR_START), 0, 1)
	const hasBlurChanged = blur ~= self._Blur
	self._Blur = blur

	for _, rotor in self._Rotors do
		if self.RotorSpeed > 0 then
			const turn = rotor.Rate * self.RotorSpeed * deltaTime
			rotor.Angle = (rotor.Angle + turn) % (2 * math.pi)
			rotor.Motor.Transform = CFrame.Angles(0, rotor.Angle, 0)
		end
		if hasBlurChanged then
			for _, blade in rotor.Blades do
				blade.Transparency = blur * BLADE_TRANSPARENCY
			end
			if rotor.Disc then
				rotor.Disc.Transparency = 1 - blur * (1 - DISC_TRANSPARENCY)
			end
		end
	end
end

function methods._UpdateSound(self: HelicopterView, collective: number)
	const sound = self._Sound
	if self.RotorSpeed <= SILENT_ROTOR_SPEED then
		if sound.IsPlaying then
			sound:Stop()
		end
		return
	end

	const load = 1 - COLLECTIVE_VOLUME + COLLECTIVE_VOLUME * collective
	sound.Volume = HelicopterConfig.RotorSoundVolume * self.RotorSpeed * load
	sound.PlaybackSpeed = MIN_PLAYBACK_SPEED
		+ (1 - MIN_PLAYBACK_SPEED) * self.RotorSpeed
		+ COLLECTIVE_PITCH * collective
	if not sound.IsPlaying then
		sound:Play()
	end
end

function methods.Destroy(self: HelicopterView)
	self._Sound:Destroy()
	self._Emitter:Destroy()
end

return Module
