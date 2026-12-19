--!strict

const Vide = require("@game/ReplicatedStorage/Packages/vide")
const create = Vide.create
const show = Vide.show

const HelicopterConfig = require("../HelicopterConfig")

const PANEL_COLOR = Color3.fromRGB(18, 22, 28)
const TRACK_COLOR = Color3.fromRGB(60, 67, 77)
const TEXT_COLOR = Color3.fromRGB(240, 243, 246)
const MUTED_COLOR = Color3.fromRGB(176, 184, 194)
const ACCENT_COLOR = Color3.fromRGB(92, 200, 255)
const WARNING_COLOR = Color3.fromRGB(255, 184, 77)
const LABEL_FONT = Font.fromEnum(Enum.Font.GothamMedium)
const VALUE_FONT = Font.fromEnum(Enum.Font.GothamBold)

type KeyHint = { Key: string, Action: string }

const PILOT_KEYS: { KeyHint } = {
	{ Key = "W S", Action = "Pitch" },
	{ Key = "A D", Action = "Roll" },
	{ Key = "Q E", Action = "Turn" },
	{ Key = "Space / Shift", Action = "Up / down" },
	{ Key = "R", Action = "Engine" },
	{ Key = "F", Action = "Exit" },
}
const PASSENGER_KEYS: { KeyHint } = {
	{ Key = "F", Action = "Exit" },
}

export type EngineState = "Off" | "Starting" | "On" | "Stopping"

export type HudProps = {
	IsPilot: () -> boolean,
	Altitude: () -> number,
	Speed: () -> number,
	ClimbRate: () -> number,
	Collective: () -> number,
	Engine: () -> EngineState,
}

local function label(props: {
	Text: string | () -> string,
	IsValue: boolean?,
	Color: (Color3 | () -> Color3)?,
	TextSize: number?,
	AnchorPoint: Vector2?,
	Position: UDim2?,
	LayoutOrder: number?,
})
	const defaultColor = if props.IsValue then TEXT_COLOR else MUTED_COLOR
	return create("TextLabel")({
		AnchorPoint = props.AnchorPoint or Vector2.zero,
		Position = props.Position or UDim2.new(),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		FontFace = if props.IsValue then VALUE_FONT else LABEL_FONT,
		LayoutOrder = props.LayoutOrder or 0,
		Text = props.Text,
		TextColor3 = props.Color or defaultColor,
		TextSize = props.TextSize or 16,
	})
end

local function panel(props: { LayoutOrder: number, Children: { Instance } })
	return create("Frame")({
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundColor3 = PANEL_COLOR,
		BackgroundTransparency = 0.25,
		LayoutOrder = props.LayoutOrder,

		create("UICorner")({ CornerRadius = UDim.new(0, 10) }),
		create("UIPadding")({
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			PaddingLeft = UDim.new(0, 18),
			PaddingRight = UDim.new(0, 18),
		}),
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 22),
		}),
		props.Children,
	})
end

-- Fixed width, so the row doesn't shift as the digits change.
local function readout(props: {
	Title: string,
	Value: () -> string,
	Color: (() -> Color3)?,
	Width: number,
	LayoutOrder: number,
})
	return create("Frame")({
		Size = UDim2.fromOffset(props.Width, 50),
		BackgroundTransparency = 1,
		LayoutOrder = props.LayoutOrder,

		label({ Text = props.Title }),
		label({
			Position = UDim2.fromOffset(0, 20),
			Text = props.Value,
			IsValue = true,
			Color = props.Color,
			TextSize = 26,
		}),
	})
end

local function collectiveBar(props: { Collective: () -> number, LayoutOrder: number })
	return create("Frame")({
		Size = UDim2.fromOffset(190, 50),
		BackgroundTransparency = 1,
		LayoutOrder = props.LayoutOrder,

		label({ Text = "COLLECTIVE" }),
		label({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			IsValue = true,
			Text = function()
				return `{math.round(props.Collective() * 100)}%`
			end,
		}),
		create("Frame")({
			Position = UDim2.fromOffset(0, 28),
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundColor3 = TRACK_COLOR,

			create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
			create("Frame")({
				Size = function()
					return UDim2.fromScale(props.Collective(), 1)
				end,
				BackgroundColor3 = ACCENT_COLOR,

				create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
			}),
			-- Marks the collective that holds a level hover.
			create("Frame")({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(HelicopterConfig.HoverCollective, 0.5),
				Size = UDim2.new(0, 3, 1, 8),
				BackgroundColor3 = TEXT_COLOR,
				ZIndex = 2,
			}),
		}),
	})
end

local function keyHints(keys: { KeyHint })
	const hints: { Instance } = {}
	for index, hint in keys do
		hints[index] = create("Frame")({
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			LayoutOrder = index,

			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				Padding = UDim.new(0, 6),
			}),
			label({ Text = hint.Key, IsValue = true, LayoutOrder = 1 }),
			label({ Text = hint.Action, LayoutOrder = 2 }),
		})
	end
	return panel({ LayoutOrder = 2, Children = hints })
end

local function instruments(props: HudProps)
	return panel({
		LayoutOrder = 1,
		Children = {
			readout({
				Title = "ENGINE",
				Width = 120,
				LayoutOrder = 1,
				Value = props.Engine,
				Color = function()
					return if props.Engine() == "On" then TEXT_COLOR else WARNING_COLOR
				end,
			}),
			collectiveBar({ Collective = props.Collective, LayoutOrder = 2 }),
			readout({
				Title = "ALTITUDE",
				Width = 90,
				LayoutOrder = 3,
				Value = function()
					return tostring(props.Altitude())
				end,
			}),
			readout({
				Title = "SPEED",
				Width = 70,
				LayoutOrder = 4,
				Value = function()
					return tostring(props.Speed())
				end,
			}),
			readout({
				Title = "CLIMB",
				Width = 70,
				LayoutOrder = 5,
				Value = function()
					return string.format("%+d", props.ClimbRate())
				end,
			}),
		},
	})
end

--[[
	The flight instruments for the pilot, and the exit key for passengers.
]]
local function flightHud(props: HudProps)
	return create("Frame")({
		Name = "FlightHud",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		AutomaticSize = Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,

		create("UIListLayout")({
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
		show(props.IsPilot, function()
			return instruments(props)
		end),
		show(props.IsPilot, function()
			return keyHints(PILOT_KEYS)
		end, function()
			return keyHints(PASSENGER_KEYS)
		end),
	})
end

return flightHud
