--!strict

-- Distances are in studs, times in seconds, and angles in radians.
return {
	-- Flight
	MaxTilt = math.rad(25),
	MaxForwardSpeed = 120,
	MaxClimbSpeed = 35,
	AutorotationSpeed = 25, -- descent speed with the engine off
	Ceiling = 1000,
	CeilingFadeStart = 800,
	HoverCollective = 0.6,
	CollectiveRate = 0.5, -- share of full travel per second
	YawRate = 1.2,
	CyclicSmoothing = 0.35,
	SpoolUpTime = 4,
	SpoolDownTime = 6,

	-- Server checks
	SpeedLimit = 220,
	LagAllowance = 1, -- seconds of late movement accepted at once
	CeilingMargin = 150,
	CorrectionHoldTime = 1,

	-- Seating and reset
	PromptDistance = 12,
	FlippedResetTime = 8,
	AbandonedResetTime = 60,
	AbandonedDistance = 20,
	FallResetDepth = 250, -- below the helipad

	-- Presentation
	RotorSoundId = "rbxassetid://111668130447933",
	RotorSoundVolume = 0.6,
	RotorSoundRange = 600,
}
