--!strict

local Module = {}

local PlotAllocator = {}
PlotAllocator.__index = PlotAllocator

type PlotAllocatorData = {
	_Count: number,
	_OwnerByIndex: { [number]: Player? },
}
export type PlotAllocator = typeof(setmetatable({} :: PlotAllocatorData, PlotAllocator))

function Module.new(count: number): PlotAllocator
	local data: PlotAllocatorData = {
		_Count = count,
		_OwnerByIndex = {},
	}
	return setmetatable(data, PlotAllocator)
end

function PlotAllocator.GetIndex(self: PlotAllocator, owner: Player): number?
	for index = 1, self._Count do
		if self._OwnerByIndex[index] == owner then
			return index
		end
	end
	return nil
end

--[[
	Gives the owner the first free plot and returns its index, or nil when every
	plot is taken. An owner who already has a plot keeps it.
]]
function PlotAllocator.Claim(self: PlotAllocator, owner: Player): number?
	local current = self:GetIndex(owner)
	if current then
		return current
	end
	for index = 1, self._Count do
		if not self._OwnerByIndex[index] then
			self._OwnerByIndex[index] = owner
			return index
		end
	end
	return nil
end

function PlotAllocator.Release(self: PlotAllocator, owner: Player)
	local index = self:GetIndex(owner)
	if index then
		self._OwnerByIndex[index] = nil
	end
end

return Module
