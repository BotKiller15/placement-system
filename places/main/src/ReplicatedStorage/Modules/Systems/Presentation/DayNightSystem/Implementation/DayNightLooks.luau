--!strict

const DayNightCycle = require("../SystemPackage/DayNightCycle")

const NIGHT: DayNightCycle.Look = {
	Brightness = 1.6,
	Exposure = 0.35,
	Ambient = Color3.fromRGB(74, 82, 122),
	OutdoorAmbient = Color3.fromRGB(92, 104, 152),
	SunTint = Color3.fromRGB(70, 90, 150),
	HazeColor = Color3.fromRGB(86, 100, 150),
	HazeDecay = Color3.fromRGB(38, 46, 84),
	HazeDensity = 0.26,
	Tint = Color3.fromRGB(222, 230, 255),
	Saturation = 0.05,
	Contrast = 0.05,
}
const DAY: DayNightCycle.Look = {
	Brightness = 3,
	Exposure = 0.1,
	Ambient = Color3.fromRGB(104, 94, 84),
	OutdoorAmbient = Color3.fromRGB(134, 126, 118),
	SunTint = Color3.fromRGB(40, 26, 8),
	HazeColor = Color3.fromRGB(222, 206, 180),
	HazeDecay = Color3.fromRGB(148, 122, 96),
	HazeDensity = 0.22,
	Tint = Color3.fromRGB(255, 250, 240),
	Saturation = 0.12,
	Contrast = 0.06,
}
const LOW_SUN: DayNightCycle.Look = {
	Brightness = 2.4,
	Exposure = 0.15,
	Ambient = Color3.fromRGB(116, 86, 80),
	OutdoorAmbient = Color3.fromRGB(148, 108, 98),
	SunTint = Color3.fromRGB(130, 62, 14),
	HazeColor = Color3.fromRGB(250, 176, 122),
	HazeDecay = Color3.fromRGB(176, 88, 66),
	HazeDensity = 0.28,
	Tint = Color3.fromRGB(255, 238, 220),
	Saturation = 0.16,
	Contrast = 0.08,
}

const KEYFRAMES: { DayNightCycle.Keyframe } = {
	{ Hour = 5, Look = NIGHT },
	{ Hour = 6.5, Look = LOW_SUN },
	{ Hour = 8.5, Look = DAY },
	{ Hour = 16, Look = DAY },
	{ Hour = 17.75, Look = LOW_SUN },
	{ Hour = 19.25, Look = NIGHT },
}

return KEYFRAMES
