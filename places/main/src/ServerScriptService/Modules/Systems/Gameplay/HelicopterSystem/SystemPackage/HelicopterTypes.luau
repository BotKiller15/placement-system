--!strict

export type SeatRole = "Pilot" | "Passenger"

--[[
	What the pilot asks for. Pitch, Roll, and Yaw run from -1 to 1, where
	positive is nose down, right, and right. Collective runs from 0 to 1.
]]
export type Controls = {
	Pitch: number,
	Roll: number,
	Yaw: number,
	Collective: number,
}

local Module = {}

Module.HelicopterTag = "Helicopter"

Module.SeatRoleAttribute = "SeatRole"
Module.EngineAttribute = "EngineOn"
Module.CollectiveAttribute = "Collective"
Module.GroundOffsetAttribute = "GroundOffset"

Module.ForceName = "FlightForce"
Module.AttitudeName = "FlightAttitude"
Module.MainRotorName = "MainRotor"
Module.TailRotorName = "TailRotor"
Module.MotorSuffix = "Motor"

return Module
