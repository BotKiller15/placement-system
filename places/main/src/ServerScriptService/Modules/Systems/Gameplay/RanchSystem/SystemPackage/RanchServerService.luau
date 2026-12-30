--!strict

const PlotAllocator = require("./PlotAllocator")

const OWNER_ATTRIBUTE = "OwnerUserId"
const OWNER_LABEL_NAME = "OwnerName"
const NO_OWNER = 0

local Module = {}

local ranches: { Model } = {}
local allocator = PlotAllocator.new(0)

local function setOwner(ranch: Model, userId: number, displayName: string)
	ranch:SetAttribute(OWNER_ATTRIBUTE, userId)
	for _, descendant in ranch:GetDescendants() do
		if descendant:IsA("TextLabel") and descendant.Name == OWNER_LABEL_NAME then
			descendant.Text = displayName
		end
	end
end

--[[
	Builds one ranch per plot, facing the way the plot's front does. The template
	needs a SpawnLocation named Spawn, and shows its owner's name on every
	TextLabel named OwnerName. Call it once, before any player claims a ranch.
]]
function Module:BuildRanches(template: Model, plots: { BasePart }, parent: Instance)
	for index, plot in plots do
		local ranch = template:Clone()
		ranch.Name = `Ranch{index}`
		ranch:PivotTo(plot.CFrame)
		setOwner(ranch, NO_OWNER, "")
		ranch.Parent = parent
		ranches[index] = ranch
	end
	allocator = PlotAllocator.new(#ranches)
end

--[[
	Gives the player a free ranch and makes it their respawn point. Returns nil
	when every ranch has an owner.
]]
function Module:ClaimRanch(player: Player): Model?
	local index = allocator:Claim(player)
	if not index then
		return nil
	end
	local ranch = ranches[index]
	setOwner(ranch, player.UserId, player.DisplayName)
	player.RespawnLocation = ranch:FindFirstChild("Spawn") :: SpawnLocation
	return ranch
end

function Module:GetRanch(player: Player): Model?
	local index = allocator:GetIndex(player)
	return if index then ranches[index] else nil
end

function Module:ReleaseRanch(player: Player)
	local ranch = Module:GetRanch(player)
	if ranch then
		allocator:Release(player)
		setOwner(ranch, NO_OWNER, "")
	end
end

return Module
