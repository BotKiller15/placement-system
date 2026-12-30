--!strict

const Players = game:GetService("Players")

const ProfileStore = require("@game/ServerStorage/ServerPackages/ProfileStore")

-- Slot: each game provides this module. It returns the default data and exports PlayerData.
const PlayerDataTemplate = require("../Implementation/PlayerDataTemplate")

const STORE_NAME = "PlayerData"
const LOAD_FAILED_MESSAGE =
	"No pudimos cargar tus datos. Vuelve a entrar.\nWe couldn't load your data. Please rejoin."
const SESSION_ENDED_MESSAGE =
	"Tus datos se abrieron en otro servidor. Vuelve a entrar.\nYour data was opened on another server. Please rejoin."

type PlayerData = PlayerDataTemplate.PlayerData
type LoadedCallback = (player: Player, data: PlayerData) -> ()

local Module = {}

local store = ProfileStore.New(STORE_NAME, PlayerDataTemplate)
local profiles: { [Player]: ProfileStore.Profile<PlayerData>? } = {}
local loadedCallbacks: { LoadedCallback } = {}

local function loadProfileAsync(player: Player)
	-- Roblox deletes a player's data on request only from keys in this fixed pattern.
	local profile = store:StartSessionAsync(`User_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		player:Kick(LOAD_FAILED_MESSAGE)
		return
	end

	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick(SESSION_ENDED_MESSAGE)
	end)
	if player.Parent ~= Players then
		profile:EndSession()
		return
	end

	-- luau-lsp sees the library's Profile type as a different type than the same one named here.
	profiles[player] = profile :: any
	for _, callback in loadedCallbacks do
		task.spawn(callback, player, profile.Data)
	end
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile then
		profile:EndSession()
	end
end

function Module:Start()
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	Players.PlayerAdded:Connect(loadProfileAsync)
	for _, player in Players:GetPlayers() do
		task.spawn(loadProfileAsync, player)
	end
end

--[[
	Runs the callback for every player whose data loads, including players whose
	data has loaded already.
]]
function Module:ObserveLoaded(callback: LoadedCallback)
	table.insert(loadedCallbacks, callback)
	for player, profile in profiles do
		if profile then
			task.spawn(callback, player, profile.Data)
		end
	end
end

--[[
	Returns the player's live data, or nil before it loads and after it's
	released. Changes to the table are saved, so fetch it again after a yield.
]]
function Module:GetData(player: Player): PlayerData?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

return Module
