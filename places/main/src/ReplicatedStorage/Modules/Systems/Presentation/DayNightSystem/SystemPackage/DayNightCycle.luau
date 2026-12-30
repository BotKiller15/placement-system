--!strict

const HOURS_PER_DAY = 24

-- Hours are on the 24-hour clock. Daytime runs from SunriseHour to SunsetHour in DaySeconds of
-- real time, and the rest of the clock runs in NightSeconds.
export type Settings = {
	SunriseHour: number,
	SunsetHour: number,
	StartHour: number,
	DaySeconds: number,
	NightSeconds: number,
}

export type Look = { [string]: number | Color3 }
export type Keyframe = {
	Hour: number,
	Look: Look,
}

local Module = {}

--[[
	Returns the hour of the day after the given real seconds. StartHour has to be
	in the daytime.
]]
function Module.getHour(settings: Settings, seconds: number): number
	local dayHours = settings.SunsetHour - settings.SunriseHour
	local startSeconds = (settings.StartHour - settings.SunriseHour)
		/ dayHours
		* settings.DaySeconds
	local elapsed = (seconds + startSeconds) % (settings.DaySeconds + settings.NightSeconds)
	if elapsed < settings.DaySeconds then
		return settings.SunriseHour + elapsed / settings.DaySeconds * dayHours
	end
	local nightProgress = (elapsed - settings.DaySeconds) / settings.NightSeconds
	return (settings.SunsetHour + nightProgress * (HOURS_PER_DAY - dayHours)) % HOURS_PER_DAY
end

local function blend(from: number | Color3, to: number | Color3, alpha: number): number | Color3
	if typeof(from) == "Color3" and typeof(to) == "Color3" then
		return from:Lerp(to, alpha)
	end
	return math.lerp(from :: number, to :: number, alpha)
end

--[[
	Blends the two keyframes around the hour, across midnight too. Keyframes are
	sorted by hour, and every look has the same keys.
]]
function Module.getLook(keyframes: { Keyframe }, hour: number): Look
	local previous = keyframes[#keyframes]
	local following = keyframes[1]
	for index, keyframe in keyframes do
		if keyframe.Hour > hour then
			following = keyframe
			previous = keyframes[if index > 1 then index - 1 else #keyframes]
			break
		end
	end

	local span = (following.Hour - previous.Hour) % HOURS_PER_DAY
	local alpha = (hour - previous.Hour) % HOURS_PER_DAY / span
	local look: Look = {}
	for key, value in previous.Look do
		look[key] = blend(value, following.Look[key], alpha)
	end
	return look
end

return Module
