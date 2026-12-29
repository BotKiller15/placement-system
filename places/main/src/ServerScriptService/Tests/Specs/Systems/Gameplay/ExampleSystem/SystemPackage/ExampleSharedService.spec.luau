--!strict

const JestGlobals = require("@game/ServerScriptService/Tests/Packages/JestGlobals")
const describe = JestGlobals.describe
const expect = JestGlobals.expect
const it = JestGlobals.it

const ExampleSharedService = require(
	"@game/ServerScriptService/Modules/Systems/Gameplay/ExampleSystem/SystemPackage/ExampleSharedService"
)

describe("ExampleSharedService", function()
	it("puts the player's name everywhere the greeting asks for it", function()
		ExampleSharedService:SetGreeting("Hi {name}, bye {name}")

		local message = ExampleSharedService:FormatGreeting("Ana")

		expect(message).toBe("Hi Ana, bye Ana")
	end)

	it("keeps a percent sign in the player's name", function()
		ExampleSharedService:SetGreeting("Hi {name}")

		local message = ExampleSharedService:FormatGreeting("100%1")

		expect(message).toBe("Hi 100%1")
	end)
end)
