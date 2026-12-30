--!strict

const Players = game:GetService("Players")

const IDLE_ANIMATION_ID = "rbxassetid://507766388"
const WAVE_ANIMATION_ID = "rbxassetid://507770239"
const MIN_WAVE_DELAY = 6
const MAX_WAVE_DELAY = 20
-- Stands a hat's cylinders, which lie along X, upright.
const UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

export type Outfit = {
	Skin: Color3,
	Shirt: Color3,
	Pants: Color3,
	Hat: Color3?,
	Bandana: Color3?,
	Mustache: Color3?,
	Vest: Color3?,
	HasBadge: boolean?,
}

local Module = {}

local function attachPart(
	limb: BasePart,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	shape: Enum.PartType?
): Part
	local part = Instance.new("Part")
	part.Size = size
	part.Color = color
	part.Shape = shape or Enum.PartType.Block
	part.Material = Enum.Material.Fabric
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CFrame = limb.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = limb
	weld.Part1 = part
	weld.Parent = part
	part.Parent = limb
	return part
end

local function dress(character: Model, outfit: Outfit)
	local head = character:FindFirstChild("Head") :: BasePart
	local torso = character:FindFirstChild("UpperTorso") :: BasePart
	local headTop = head.Size.Y / 2
	local headFront = -head.Size.Z / 2
	local torsoFront = -torso.Size.Z / 2

	if outfit.Hat then
		local cylinder = Enum.PartType.Cylinder
		local band = outfit.Hat:Lerp(Color3.new(), 0.5)
		attachPart(
			head,
			Vector3.new(0.14, 2.7, 2.7),
			CFrame.new(0, headTop - 0.2, 0) * UPRIGHT,
			outfit.Hat,
			cylinder
		)
		attachPart(
			head,
			Vector3.new(0.2, 1.5, 1.5),
			CFrame.new(0, headTop - 0.05, 0) * UPRIGHT,
			band,
			cylinder
		)
		attachPart(
			head,
			Vector3.new(0.75, 1.42, 1.42),
			CFrame.new(0, headTop + 0.3, 0) * UPRIGHT,
			outfit.Hat,
			cylinder
		)
	end
	if outfit.Mustache then
		attachPart(
			head,
			Vector3.new(0.7, 0.16, 0.14),
			CFrame.new(0, -0.17, headFront),
			outfit.Mustache
		)
	end
	if outfit.Bandana then
		attachPart(
			torso,
			Vector3.new(1.3, 0.34, torso.Size.Z + 0.12),
			CFrame.new(0, torso.Size.Y / 2 - 0.1, 0),
			outfit.Bandana
		)
	end
	if outfit.Vest then
		for _, side in { -1, 1 } do
			attachPart(
				torso,
				Vector3.new(0.68, torso.Size.Y - 0.1, torso.Size.Z + 0.1),
				CFrame.new(side * 0.64, 0, 0),
				outfit.Vest
			)
		end
	end
	if outfit.HasBadge then
		local badge = attachPart(
			torso,
			Vector3.new(0.34, 0.34, 0.1),
			CFrame.new(-0.6, 0.35, torsoFront - 0.08) * CFrame.Angles(0, 0, math.rad(45)),
			Color3.fromRGB(246, 196, 68)
		)
		badge.Material = Enum.Material.Metal
	end
end

local function createAnimation(id: string): Animation
	local animation = Instance.new("Animation")
	animation.AnimationId = id
	return animation
end

local function animate(humanoid: Humanoid)
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local idle = animator:LoadAnimation(createAnimation(IDLE_ANIMATION_ID))
	idle.Looped = true
	idle.Priority = Enum.AnimationPriority.Idle
	idle:Play()

	local wave = animator:LoadAnimation(createAnimation(WAVE_ANIMATION_ID))
	wave.Looped = false
	wave.Priority = Enum.AnimationPriority.Action
	task.spawn(function()
		while humanoid.Parent do
			task.wait(math.random(MIN_WAVE_DELAY, MAX_WAVE_DELAY))
			wave:Play()
		end
	end)
end

--[[
	Builds a dressed dummy that stands on the spot, facing the way the spot's
	front does. Yields while Roblox builds the body.
]]
function Module:SpawnAsync(name: string, outfit: Outfit, spot: BasePart, parent: Instance)
	local description = Instance.new("HumanoidDescription")
	description.HeadColor = outfit.Skin
	description.TorsoColor = outfit.Shirt
	description.LeftArmColor = outfit.Shirt
	description.RightArmColor = outfit.Shirt
	description.LeftLegColor = outfit.Pants
	description.RightLegColor = outfit.Pants
	local character =
		Players:CreateHumanoidModelFromDescriptionAsync(description, Enum.HumanoidRigType.R15)
	character.Name = name
	-- The default Animate script runs only for players' own characters.
	local animateScript = character:FindFirstChild("Animate")
	if animateScript then
		animateScript:Destroy()
	end
	for _, handName in { "LeftHand", "RightHand" } do
		(character:FindFirstChild(handName) :: BasePart).Color = outfit.Skin
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart
	-- An anchored dummy with no state machine skips the Humanoid's physics cost.
	root.Anchored = true
	humanoid.EvaluateStateMachine = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	dress(character, outfit)

	local height = -spot.Size.Y / 2 + humanoid.HipHeight + root.Size.Y / 2
	character:PivotTo(spot.CFrame * CFrame.new(0, height, 0))
	character.Parent = parent
	animate(humanoid)
end

return Module
