--!strict

const CollectionService = game:GetService("CollectionService")
const Lighting = game:GetService("Lighting")

const DayNightCycle = require("./DayNightCycle")

const UPDATE_INTERVAL = 0.1

export type Configuration = {
	Cycle: DayNightCycle.Settings,
	Keyframes: { DayNightCycle.Keyframe },
	LanternTag: string,
	LanternsOnHour: number,
	LanternsOffHour: number,
}

local Module = {}

local configuration: Configuration?
local areLanternsLit = false

local function setLantern(lantern: Instance, isLit: boolean)
	if not lantern:IsA("BasePart") then
		return
	end
	lantern.Material = if isLit then Enum.Material.Neon else Enum.Material.Glass
	local light = lantern:FindFirstChildWhichIsA("Light")
	if light then
		light.Enabled = isLit
	end
end

local function updateLanterns(config: Configuration, hour: number)
	local shouldBeLit = hour >= config.LanternsOnHour or hour < config.LanternsOffHour
	if shouldBeLit == areLanternsLit then
		return
	end
	areLanternsLit = shouldBeLit
	for _, lantern in CollectionService:GetTagged(config.LanternTag) do
		setLantern(lantern, shouldBeLit)
	end
end

local function getOrCreateEffect(className: "Atmosphere" | "ColorCorrectionEffect"): Instance
	local existing = Lighting:FindFirstChildOfClass(className)
	if existing then
		return existing
	end
	local effect = Instance.new(className)
	effect.Parent = Lighting
	return effect
end

local function runCycle(config: Configuration)
	local atmosphere = getOrCreateEffect("Atmosphere") :: Atmosphere
	local colorCorrection = getOrCreateEffect("ColorCorrectionEffect") :: ColorCorrectionEffect
	while true do
		-- Under Server Authority, time() is the same clock on every client, so nothing replicates.
		local hour = DayNightCycle.getHour(config.Cycle, time())
		local look = DayNightCycle.getLook(config.Keyframes, hour) :: any
		Lighting.ClockTime = hour
		Lighting.Brightness = look.Brightness
		Lighting.ExposureCompensation = look.Exposure
		Lighting.Ambient = look.Ambient
		Lighting.OutdoorAmbient = look.OutdoorAmbient
		Lighting.ColorShift_Top = look.SunTint
		atmosphere.Color = look.HazeColor
		atmosphere.Decay = look.HazeDecay
		atmosphere.Density = look.HazeDensity
		colorCorrection.TintColor = look.Tint
		colorCorrection.Saturation = look.Saturation
		colorCorrection.Contrast = look.Contrast
		updateLanterns(config, hour)
		task.wait(UPDATE_INTERVAL)
	end
end

--[[
	Sets the clock, the looks, and the lanterns, which are parts with an optional
	Light child. Call it from an Init.
]]
function Module:Configure(newConfiguration: Configuration)
	configuration = newConfiguration
end

function Module:Start()
	local config = configuration
	if not config then
		return
	end
	-- Streaming brings lanterns in at any hour.
	CollectionService:GetInstanceAddedSignal(config.LanternTag):Connect(function(lantern)
		setLantern(lantern, areLanternsLit)
	end)
	task.spawn(runCycle, config)
end

return Module
