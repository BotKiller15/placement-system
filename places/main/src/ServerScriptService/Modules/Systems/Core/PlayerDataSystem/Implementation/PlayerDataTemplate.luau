--!strict

export type PlayerData = {
	Money: number,
}

-- What a new player starts with. Fields added later reach existing saves through Reconcile.
const TEMPLATE: PlayerData = {
	Money = 250,
}

return TEMPLATE
