--!strict

return {
	-- Client to server: (isOn: boolean)
	SetEngine = script.SetEngine :: RemoteEvent,
	-- Client to server: (collective: number)
	ReportCollective = script.ReportCollective :: UnreliableRemoteEvent,
	-- Client to server: ()
	RequestExit = script.RequestExit :: RemoteEvent,
}
