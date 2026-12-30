--!strict

const CollectionService = game:GetService("CollectionService")

const TownsfolkCatalog = require("./TownsfolkCatalog")
const TownsfolkServerService = require("../SystemPackage/TownsfolkServerService")

const SPOT_TAG = "NpcSpot"
const NAME_ATTRIBUTE = "Npc"

local Module = {}

function Module:Start()
	local folder = Instance.new("Folder")
	folder.Name = "Townsfolk"
	folder.Parent = workspace
	for _, spot in CollectionService:GetTagged(SPOT_TAG) do
		local name = spot:GetAttribute(NAME_ATTRIBUTE) :: string
		local outfit = TownsfolkCatalog[name]
		if outfit then
			task.spawn(function()
				TownsfolkServerService:SpawnAsync(name, outfit, spot :: BasePart, folder)
			end)
		else
			warn(`No outfit in TownsfolkCatalog for the NPC spot "{name}"`)
		end
	end
end

return Module
