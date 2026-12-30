--!strict

const TownsfolkServerService = require("../SystemPackage/TownsfolkServerService")

const LIGHT_SKIN = Color3.fromRGB(234, 184, 146)
const TAN_SKIN = Color3.fromRGB(204, 142, 105)
const DARK_SKIN = Color3.fromRGB(124, 92, 70)
const DENIM = Color3.fromRGB(62, 78, 118)
const BROWN = Color3.fromRGB(104, 66, 42)
const BLACK = Color3.fromRGB(44, 40, 42)
const WHITE = Color3.fromRGB(236, 230, 216)
const RED = Color3.fromRGB(176, 52, 46)

-- Keyed by the Npc attribute of the spots in the map.
const CATALOG: { [string]: TownsfolkServerService.Outfit? } = {
	Sheriff = {
		Skin = LIGHT_SKIN,
		Shirt = Color3.fromRGB(196, 168, 120),
		Pants = BROWN,
		Hat = BROWN,
		Vest = BLACK,
		Mustache = BROWN,
		HasBadge = true,
	},
	Bartender = { Skin = TAN_SKIN, Shirt = WHITE, Pants = BLACK, Vest = RED, Mustache = BLACK },
	Cowboy = { Skin = DARK_SKIN, Shirt = RED, Pants = DENIM, Hat = BLACK, Bandana = WHITE },
	Shopkeeper = {
		Skin = LIGHT_SKIN,
		Shirt = WHITE,
		Pants = BROWN,
		Vest = Color3.fromRGB(72, 132, 136),
	},
	Banker = { Skin = DARK_SKIN, Shirt = WHITE, Pants = BLACK, Hat = BLACK, Vest = BLACK },
	StableHand = { Skin = TAN_SKIN, Shirt = DENIM, Pants = BROWN, Hat = BROWN, Bandana = RED },
	Auctioneer = {
		Skin = LIGHT_SKIN,
		Shirt = WHITE,
		Pants = BLACK,
		Hat = RED,
		Vest = RED,
		Mustache = BLACK,
	},
	Rancher = {
		Skin = TAN_SKIN,
		Shirt = Color3.fromRGB(104, 136, 66),
		Pants = DENIM,
		Hat = Color3.fromRGB(196, 168, 120),
	},
	Lady = {
		Skin = DARK_SKIN,
		Shirt = Color3.fromRGB(150, 84, 140),
		Pants = Color3.fromRGB(150, 84, 140),
		Hat = WHITE,
	},
	Vendor = {
		Skin = LIGHT_SKIN,
		Shirt = Color3.fromRGB(232, 160, 70),
		Pants = BROWN,
		Hat = Color3.fromRGB(222, 196, 120),
		Bandana = RED,
	},
	Farmer = { Skin = DARK_SKIN, Shirt = RED, Pants = DENIM, Hat = Color3.fromRGB(222, 196, 120) },
	Farmhand = { Skin = TAN_SKIN, Shirt = WHITE, Pants = DENIM, Hat = BROWN, Bandana = DENIM },
}

return CATALOG
