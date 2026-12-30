--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const PlotAllocator = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/RanchSystem/SystemPackage/PlotAllocator"
)

local function fakePlayer(): Player
	return {} :: any
end

describe("PlotAllocator", function()
	it("never gives two owners the same plot", function()
		local allocator = PlotAllocator.new(2)

		local first = allocator:Claim(fakePlayer())
		local second = allocator:Claim(fakePlayer())

		expect(first).never.toBeNil()
		expect(second).never.toBeNil()
		expect(first).never.toBe(second)
	end)

	it("gives nothing when every plot is taken", function()
		local allocator = PlotAllocator.new(1)
		allocator:Claim(fakePlayer())

		local index = allocator:Claim(fakePlayer())

		expect(index).toBeNil()
	end)

	it("keeps an owner on one plot when they claim again", function()
		local allocator = PlotAllocator.new(2)
		local owner = fakePlayer()
		local first = allocator:Claim(owner)

		local again = allocator:Claim(owner)

		expect(again).toBe(first)
	end)

	it("frees a plot for the next owner when its owner leaves", function()
		local allocator = PlotAllocator.new(1)
		local owner = fakePlayer()
		local index = allocator:Claim(owner)

		allocator:Release(owner)

		expect(allocator:Claim(fakePlayer())).toBe(index)
	end)
end)
