-- Desfazer e refazer: duas pilhas com cópias da construção. Módulo puro.
local BuildState = require(script.Parent.BuildState)

type Snapshot = BuildState.Snapshot
type Data = { undoStack: { Snapshot }, redoStack: { Snapshot }, size: number }

local BuildHistory = {}
BuildHistory.__index = BuildHistory
export type BuildHistory = typeof(setmetatable({} :: Data, BuildHistory))

function BuildHistory.new(size: number): BuildHistory
	return setmetatable({ undoStack = {}, redoStack = {}, size = size }, BuildHistory)
end

-- before é a construção como estava antes da alteração. Uma alteração nova apaga o que havia para refazer.
function BuildHistory.record(self: BuildHistory, before: Snapshot)
	table.insert(self.undoStack, before)
	if #self.undoStack > self.size then
		table.remove(self.undoStack, 1)
	end
	table.clear(self.redoStack)
end

-- Recebe a construção atual e devolve a que deve voltar, ou nil se não há nada para desfazer.
function BuildHistory.undo(self: BuildHistory, current: Snapshot): Snapshot?
	local previous = table.remove(self.undoStack)
	if previous then
		table.insert(self.redoStack, current)
	end
	return previous
end

function BuildHistory.redo(self: BuildHistory, current: Snapshot): Snapshot?
	local following = table.remove(self.redoStack)
	if following then
		table.insert(self.undoStack, current)
	end
	return following
end

function BuildHistory.canUndo(self: BuildHistory): boolean
	return #self.undoStack > 0
end

function BuildHistory.canRedo(self: BuildHistory): boolean
	return #self.redoStack > 0
end

return BuildHistory
