--!strict

const HelicopterServerService = require("../SystemPackage/HelicopterServerService")

const PAD_TAG = "HelicopterPad"

local Module = {}

function Module:Init()
	HelicopterServerService:RegisterPadTag(PAD_TAG, script.Helicopter :: Model)
end

return Module
