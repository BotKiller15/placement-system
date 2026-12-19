--!strict

const EXIT_DISTANCE = 8
const EXIT_HEIGHT = 2

--[[
	Moves this player's character from a seat it just left to the outside of
	the helicopter, on the seat's side unless something blocks it there. It
	runs on the client because the client owns the character's physics as soon
	as it stands up, and would undo a move made by the server.
]]
local function placeBesideSeat(character: Model, seat: BasePart, model: Model, root: BasePart)
	const right = root.CFrame.RightVector * Vector3.new(1, 0, 1)
	const sideways = if right.Magnitude > 0.1 then right.Unit else Vector3.xAxis
	const isOnLeft = root.CFrame:PointToObjectSpace(seat.Position).X < 0
	local direction = if isOnLeft then -sideways else sideways

	const raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = { model, character }
	raycastParams.RespectCanCollide = true
	if workspace:Raycast(seat.Position, direction * EXIT_DISTANCE, raycastParams) then
		direction = -direction
	end

	const velocity = root.AssemblyLinearVelocity
	const position = seat.Position + direction * EXIT_DISTANCE + Vector3.yAxis * EXIT_HEIGHT
	character:PivotTo(CFrame.lookAlong(position, direction))
	if character.PrimaryPart then
		character.PrimaryPart.AssemblyLinearVelocity = velocity
	end
end

return placeBesideSeat
