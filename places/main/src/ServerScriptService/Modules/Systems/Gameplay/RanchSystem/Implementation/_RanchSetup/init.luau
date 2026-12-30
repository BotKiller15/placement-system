--!strict

const CollectionService = game:GetService("CollectionService")

const RanchServerService = require("../SystemPackage/RanchServerService")

const PLOT_TAG = "RanchPlot"
const PLOT_INDEX_ATTRIBUTE = "PlotIndex"

local Module = {}

local function getPlotIndex(plot: Instance): number
	return plot:GetAttribute(PLOT_INDEX_ATTRIBUTE) :: number
end

function Module:Init()
	local plots = CollectionService:GetTagged(PLOT_TAG) :: { BasePart }
	table.sort(plots, function(a, b)
		return getPlotIndex(a) < getPlotIndex(b)
	end)

	local folder = Instance.new("Folder")
	folder.Name = "Ranches"
	folder.Parent = workspace
	RanchServerService:BuildRanches(script:FindFirstChild("Ranch") :: Model, plots, folder)
end

return Module
