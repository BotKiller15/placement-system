--!strict

const HelicopterTypes = require("../HelicopterTypes")

const ROOT_NAME = "Body"
const HUB_NAME = "Hub"

local function getParts(container: Instance): { BasePart }
	local parts = {}
	for _, descendant in container:GetDescendants() do
		if descendant:IsA("BasePart") then
			table.insert(parts, descendant)
		end
	end
	return parts
end

local function weld(part: BasePart, anchorPart: BasePart)
	const constraint = Instance.new("WeldConstraint")
	constraint.Part0 = anchorPart
	constraint.Part1 = part
	constraint.Parent = part
end

-- Clients spin the rotor through the motor's Transform, around the hub's Y axis.
local function rigRotor(rotor: Instance, root: BasePart)
	const hub = rotor:FindFirstChild(HUB_NAME) :: BasePart
	for _, part in getParts(rotor) do
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		if part ~= hub then
			weld(part, hub)
		end
	end

	const motor = Instance.new("Motor6D")
	motor.Name = rotor.Name .. HelicopterTypes.MotorSuffix
	motor.Part0 = root
	motor.Part1 = hub
	motor.C0 = root.CFrame:ToObjectSpace(hub.CFrame)
	motor.Parent = root
end

local function addActuators(root: BasePart)
	const attachment = Instance.new("Attachment")
	attachment.Name = "FlightAttachment"
	attachment.Parent = root

	const force = Instance.new("VectorForce")
	force.Name = HelicopterTypes.ForceName
	force.Attachment0 = attachment
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.zero
	force.Parent = root

	const attitude = Instance.new("AlignOrientation")
	attitude.Name = HelicopterTypes.AttitudeName
	attitude.Mode = Enum.OrientationAlignmentMode.OneAttachment
	attitude.Attachment0 = attachment
	attitude.Responsiveness = 12
	attitude.MaxAngularVelocity = 3
	attitude.MaxTorque = 0
	attitude.Parent = root
end

--[[
	Joins a template's loose parts into one flyable assembly. The template needs
	a part named "Body", and may have "MainRotor" and "TailRotor" models that
	each hold a part named "Hub".
]]
local function rigHelicopter(model: Model): BasePart
	const root = model:FindFirstChild(ROOT_NAME)
	if not root or not root:IsA("BasePart") then
		error(`Helicopter template {model.Name} needs a part named {ROOT_NAME}`)
	end
	model.PrimaryPart = root

	local rotorParts: { [Instance]: true? } = {}
	for _, name in { HelicopterTypes.MainRotorName, HelicopterTypes.TailRotorName } do
		const rotor = model:FindFirstChild(name)
		if rotor then
			rigRotor(rotor, root)
			for _, part in getParts(rotor) do
				rotorParts[part] = true
			end
		end
	end

	local lowestPoint = math.huge
	for _, part in getParts(model) do
		if part ~= root and not rotorParts[part] then
			weld(part, root)
		end
		if part.CanCollide then
			const halfSize = part.Size / 2
			const _, _, _, _, _, _, m10, m11, m12 = part.CFrame:GetComponents()
			const halfHeight = math.abs(m10) * halfSize.X
				+ math.abs(m11) * halfSize.Y
				+ math.abs(m12) * halfSize.Z
			lowestPoint = math.min(lowestPoint, part.Position.Y - halfHeight)
		end
	end
	model:SetAttribute(HelicopterTypes.GroundOffsetAttribute, root.Position.Y - lowestPoint)

	addActuators(root)

	for _, part in getParts(model) do
		part.Anchored = false
	end
	return root
end

return rigHelicopter
