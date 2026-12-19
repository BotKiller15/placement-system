--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")

const _FlightHud = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/HelicopterSystem/SystemPackage/HelicopterClientService/_FlightHud"
)

const CONTROLS = {
	IsPilot = true,
	Engine = "On",
	Altitude = 240,
	Speed = 118,
	ClimbRate = -12,
	CollectivePercent = 60,
}

type StoryProps = {
	controls: {
		IsPilot: () -> boolean,
		Engine: () -> string,
		Altitude: () -> number,
		Speed: () -> number,
		ClimbRate: () -> number,
		CollectivePercent: () -> number,
	},
}

local function story(props: StoryProps)
	const controls = props.controls
	return _FlightHud({
		IsPilot = controls.IsPilot,
		Altitude = controls.Altitude,
		Speed = controls.Speed,
		ClimbRate = controls.ClimbRate,
		Engine = controls.Engine :: () -> _FlightHud.EngineState,
		Collective = function()
			return math.clamp(controls.CollectivePercent() / 100, 0, 1)
		end,
	})
end

return {
	summary = "The pilot's instruments and the passenger's exit hint.",
	vide = Vide,
	controls = CONTROLS,
	story = story,
}
