--!strict

const Players = game:GetService("Players")

const PlayerDataServerService = require(
	"@game/ServerScriptService/Modules/Systems/Core/PlayerDataSystem/SystemPackage/PlayerDataServerService"
)
const RanchServerService = require("../SystemPackage/RanchServerService")

const RESPAWN_DELAY = 5
const SERVER_FULL_MESSAGE =
	"No quedan ranchos libres en este servidor.\nThis server has no free ranches."

local Module = {}

local function loadCharacterAsync(player: Player)
	if player.Parent == Players then
		player:LoadCharacterAsync()
	end
end

-- CharacterAutoLoads is off so nobody spawns before their ranch is ready, which also turns off
-- Roblox's own respawning.
local function onCharacterAdded(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		task.wait(RESPAWN_DELAY)
		if player.Character == character then
			loadCharacterAsync(player)
		end
	end)
end

-- PlayerAdded can fire while the player is still loading or watching an ad.
local function waitUntilConnectedAsync(player: Player)
	while player.Parent == Players and player.Presence ~= Enum.PlayerPresence.Connected do
		player:GetPropertyChangedSignal("Presence"):Wait()
	end
end

local function onDataLoaded(player: Player)
	if not RanchServerService:ClaimRanch(player) then
		player:Kick(SERVER_FULL_MESSAGE)
		return
	end
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	waitUntilConnectedAsync(player)
	loadCharacterAsync(player)
end

function Module:Init()
	Players.PlayerRemoving:Connect(function(player)
		RanchServerService:ReleaseRanch(player)
	end)
	PlayerDataServerService:ObserveLoaded(onDataLoaded)
end

return Module
