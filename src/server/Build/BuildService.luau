--[[
	Atende os pedidos de construção: valida em BuildState e espelha o resultado no mundo.
	Na oficina todas as peças ficam ancoradas; a física só liga no teste (TestDriveService).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local PieceFactory = require(ReplicatedStorage.Shared.Build.PieceFactory)
local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local AutoJoin = require(script.Parent.AutoJoin)
local BuildHistory = require(script.Parent.BuildHistory)
local BuildProject = require(script.Parent.BuildProject)
local BuildState = require(script.Parent.BuildState)
local PlotService = require(script.Parent.PlotService)
local ServerNet = require(script.Parent.Parent.Net.ServerNet)

type Build = {
	State: BuildState.BuildState,
	History: BuildHistory.BuildHistory,
	Plot: PlotService.Plot,
	Parts: { [string]: Part },
	-- A última versão de cada peça que foi mostrada no mundo.
	Shown: { [string]: BuildState.Piece },
	Markers: { [string]: Part },
	-- A última subida ou descida, para vários passos seguidos contarem como uma ação só no desfazer.
	LastLift: { Key: string, Time: number }?,
	-- Na partida sem motor: motores, hélices e propulsores saem assim que aparecem.
	IsMotorless: boolean,
}

local BuildService = {}

local LIFT_MERGE_SECONDS = 1

local builds: { [Player]: Build } = {}

local MARKER_COLORS = {
	Weld = Color3.fromRGB(255, 160, 40),
	Axle = Color3.fromRGB(70, 200, 255),
}
local ATTRIBUTES = { "PieceCount", "TotalMass", "ConnectionCount", "CanUndo", "CanRedo", "HasDriver", "Motors", "Wheels", "Propellers", "Rockets", "Overloaded", "Floats", "Loose", "Motorless" }

local function getBuild(player: Player): Build?
	local existing = builds[player]
	if existing then
		return existing
	end
	local plot = PlotService.get(player)
	if not plot then
		return nil
	end
	local build: Build = {
		State = BuildState.new(),
		History = BuildHistory.new(BuildConfig.HistorySize),
		Plot = plot,
		Parts = {},
		Shown = {},
		Markers = {},
		IsMotorless = false,
	}
	builds[player] = build
	return build
end

local function createPart(piece: BuildState.Piece): Part
	local part = PieceFactory.create(piece.Entry)
	part:SetAttribute("PieceId", piece.Id)
	if part:IsA("Seat") then
		part.Disabled = true -- ninguém senta no banco durante a construção
	end
	return part
end

local function showPieces(build: Build)
	for id, part in table.clone(build.Parts) do
		if not build.State.pieces[id] then
			part:Destroy()
			build.Parts[id] = nil
			build.Shown[id] = nil
		end
	end
	for id, piece in build.State.pieces do
		if build.Shown[id] == piece then
			continue
		end
		local part = build.Parts[id] or createPart(piece)
		part.CFrame = build.Plot.Origin * piece.CFrame
		part:SetAttribute("GroupId", piece.Group)
		part.Parent = build.Plot.Pieces
		build.Parts[id] = part
		build.Shown[id] = piece
	end
end

-- Bolinha colorida no ponto de contato: laranja é solda, azul é eixo de roda.
local function createMarker(connection: BuildState.Connection): Part
	local marker = Instance.new("Part")
	marker.Name = "Connection"
	marker.Shape = Enum.PartType.Ball
	marker.Size = Vector3.one * 0.7
	marker.Material = Enum.Material.Neon
	marker.Color = MARKER_COLORS[connection.Kind]
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanTouch = false
	marker.CanQuery = false
	marker.CastShadow = false
	marker:SetAttribute("A", connection.A)
	marker:SetAttribute("B", connection.B)
	return marker
end

local function showConnections(build: Build)
	for key, marker in table.clone(build.Markers) do
		if not build.State.connections[key] then
			marker:Destroy()
			build.Markers[key] = nil
		end
	end
	for key, connection in build.State.connections do
		local a = build.State.pieces[connection.A]
		local b = build.State.pieces[connection.B]
		local point = BuildGeometry.contactPoint(a.CFrame, a.Entry.Size, b.CFrame, b.Entry.Size)
		local marker = build.Markers[key] or createMarker(connection)
		marker.CFrame = build.Plot.Origin * CFrame.new(point)
		marker.Parent = build.Plot.Connections
		build.Markers[key] = marker
	end
end

local function publish(build: Build)
	showPieces(build)
	showConnections(build)
	local model = build.Plot.Model
	local status = build.State:status()
	for id, part in build.Parts do
		part:SetAttribute("Loose", if status.Driver and not status.Linked[id] then true else nil)
	end
	model:SetAttribute("HasDriver", status.Driver ~= nil)
	for _, name in { "Motors", "Wheels", "Propellers", "Rockets", "Overloaded", "Floats", "Loose" } do
		model:SetAttribute(name, (status :: any)[name])
	end
	model:SetAttribute("PieceCount", build.State.pieceCount)
	model:SetAttribute("TotalMass", build.State.mass)
	model:SetAttribute("ConnectionCount", build.State.connectionCount)
	model:SetAttribute("CanUndo", build.History:canUndo())
	model:SetAttribute("CanRedo", build.History:canRedo())
end

local function getEditable(player: Player): (Build?, string?)
	local build = getBuild(player)
	if not build then
		return nil, "NoPlot"
	elseif build.Plot.Model:GetAttribute("Testing") then
		return nil, "Testing"
	end
	return build, nil
end

-- Toda alteração passa por aqui: se der certo, vai para o histórico e aparece no mundo.
-- A ação devolve também se nada mudou, para não ocupar o histórico. liftKey: ver Build.LastLift.
local function edit(player: Player, action: (BuildState.BuildState) -> (boolean, any, boolean?), liftKey: string?): (boolean, any)
	local build, reason = getEditable(player)
	if not build then
		return false, reason
	end
	local before = build.State:snapshot()
	local ok, result, isSame = action(build.State)
	if ok and not isSame then
		if build.IsMotorless then
			build.State:removePropulsion()
		end
		local last = build.LastLift
		if not (liftKey and last and last.Key == liftKey and os.clock() - last.Time < LIFT_MERGE_SECONDS) then
			build.History:record(before)
		end
		build.LastLift = if liftKey then { Key = liftKey, Time = os.clock() } else nil
		publish(build)
	end
	return ok, result
end

-- O cliente poderia mandar uma matriz torta; isto garante uma rotação válida.
local function cleanCFrame(cframe: CFrame): CFrame?
	local clean = cframe:Orthonormalize()
	for _, component in { clean:GetComponents() } do
		if component ~= component then
			return nil
		end
	end
	return clean
end

-- O deslocamento que leva a primeira peça da lista até target. As outras acompanham.
local function transformTo(state: BuildState.BuildState, ids: { string }, target: CFrame): (CFrame?, string?)
	local anchor = state.pieces[ids[1]]
	local cframe = cleanCFrame(target)
	if not anchor then
		return nil, "UnknownPiece"
	elseif not cframe then
		return nil, "BadRequest"
	end
	return cframe * anchor.CFrame:Inverse(), nil
end

-- Uma roda presa embaixo de um veículo que está no chão precisa de espaço. Em vez de recusar,
-- levanta o veículo até a roda ficar apoiada. Devolve quanto levantou.
local function makeRoom(state: BuildState.BuildState, catalogId: string, cframe: CFrame, target: string?): number
	local entry = PartCatalog.get(catalogId)
	if not entry or entry.Behavior ~= "Wheel" or not target or not state.pieces[target] then
		return 0
	end
	local sunk = BuildGeometry.extentAlong(cframe, entry.Size, Vector3.yAxis) - cframe.Y
	if sunk <= BuildConfig.BoundsTolerance or sunk > entry.Size.Y then
		return 0
	end
	local vehicle = {}
	for id in ConnectionGraph.linkedTo(target, state.connections) do
		table.insert(vehicle, id)
	end
	return if state:movePieces(vehicle, CFrame.new(0, sunk, 0)) then sunk else 0
end

local function isConnected(state: BuildState.BuildState, id: string): boolean
	for _, connection in state.connections do
		if connection.A == id or connection.B == id then
			return true
		end
	end
	return false
end

local function placePiece(player: Player, catalogId: string, target: CFrame, join: boolean?, pointedAt: string?): (boolean, any)
	local entry, build = PartCatalog.get(catalogId), getBuild(player)
	if entry and build and build.IsMotorless and PartCatalog.isPropulsion(entry) then
		return false, "NoMotors"
	end
	return edit(player, function(state)
		local cframe = cleanCFrame(target)
		if not cframe then
			return false, "BadRequest"
		end
		local before = state:snapshot()
		local raised = if join then makeRoom(state, catalogId, cframe, pointedAt) else 0
		local piece, reason = state:addPiece(catalogId, CFrame.new(0, raised, 0) * cframe)
		if not piece then
			state:restore(before)
			return false, reason
		end
		local warning: string? = nil
		if join then
			AutoJoin.joinTouching(state, { piece.Id })
			if pointedAt and not isConnected(state, piece.Id) then
				warning = if state.connectionCount >= state.limits.MaxConnections then "ConnectionLimit" else "NotTouching"
			elseif pointedAt and BuildState.isSidewaysWheel(piece) then
				warning = "SidewaysWheel"
			end
		end
		return true, { PieceId = piece.Id, Warning = warning }
	end)
end

local function movePieces(player: Player, ids: { string }, target: CFrame, join: boolean?): (boolean, any)
	local build = getBuild(player)
	local anchor = if build then build.State.pieces[ids[1]] else nil
	local liftKey: string? = nil
	if anchor then
		local step = anchor.CFrame:ToObjectSpace(target)
		local offset = target.Position - anchor.CFrame.Position
		local isOnlyLift = Vector3.new(offset.X, 0, offset.Z).Magnitude < 1e-3 and step.XVector.X > 0.9999 and step.YVector.Y > 0.9999
		liftKey = if isOnlyLift then table.concat(ids, ",") else nil
	end
	return edit(player, function(state)
		local transform, badTarget = transformTo(state, ids, target)
		if not transform then
			return false, badTarget
		end
		local dropped, reason = state:movePieces(ids, transform)
		if not dropped then
			return false, reason
		end
		if join then
			AutoJoin.joinTouching(state, ids)
		end
		return true, { Dropped = dropped }
	end, liftKey)
end

local function duplicatePieces(player: Player, ids: { string }, target: CFrame, join: boolean?): (boolean, any)
	return edit(player, function(state)
		local transform, badTarget = transformTo(state, ids, target)
		if not transform then
			return false, badTarget
		end
		local pieces, reason = state:duplicatePieces(ids, transform)
		if not pieces then
			return false, reason
		end
		if join then
			local created = {}
			for _, piece in pieces do
				table.insert(created, piece.Id)
			end
			AutoJoin.joinTouching(state, created)
		end
		return true, { Count = #pieces }
	end)
end

-- Sem ids, une tudo ao banco do motorista. Com ids, prende essas peças umas às outras e passa a
-- selecioná-las juntas: agrupar e conectar são a mesma ação para o jogador.
local function unifyPieces(player: Player, ids: { string }?): (boolean, any)
	local build, reason = getEditable(player)
	if not build then
		return false, reason
	elseif not ids and not build.State:driver() then
		return false, "NoDriver"
	end
	return edit(player, function(state)
		if ids then
			return AutoJoin.unite(state, ids)
		end
		local result = AutoJoin.unify(state)
		return true, result, result.Joined == 0 and result.Moved == 0
	end)
end

local function separatePieces(player: Player, ids: { string }): (boolean, any)
	return edit(player, function(state)
		return state:separatePieces(ids)
	end)
end

local function removePieces(player: Player, ids: { string }): (boolean, any)
	return edit(player, function(state)
		local dropped, reason = state:removePieces(ids)
		return dropped ~= nil, reason
	end)
end

local function travel(player: Player, direction: "undo" | "redo"): (boolean, any)
	local build, reason = getEditable(player)
	if not build then
		return false, reason
	end
	local current = build.State:snapshot()
	local snapshot = if direction == "undo" then build.History:undo(current) else build.History:redo(current)
	if not snapshot then
		return false, if direction == "undo" then "NothingToUndo" else "NothingToRedo"
	end
	build.LastLift = nil
	build.State:restore(snapshot)
	if build.IsMotorless then
		build.State:removePropulsion()
	end
	publish(build)
	return true, nil
end

function BuildService.getState(player: Player): BuildState.BuildState?
	local build = getBuild(player)
	return if build then build.State else nil
end

-- Liga e desliga a regra do modo sem motor. Ao ligar, tira o que a vaga já tem; o Desfazer, depois
-- da partida, traz de volta. A vaga avisa a tela pelo atributo Motorless.
function BuildService.setMotorless(player: Player, isMotorless: boolean)
	local build = getBuild(player)
	if not build or build.IsMotorless == isMotorless then
		return
	end
	build.IsMotorless = isMotorless
	build.Plot.Model:SetAttribute("Motorless", if isMotorless then true else nil)
	local before = build.State:snapshot()
	if isMotorless and build.State:removePropulsion() > 0 then
		build.History:record(before)
		build.LastLift = nil
		publish(build)
	end
end

-- Troca a construção por uma guardada. Conta como uma ação só no desfazer.
function BuildService.load(player: Player, project: BuildProject.Project): (boolean, any)
	local build = getBuild(player)
	local isMotorless = build ~= nil and build.IsMotorless
	return edit(player, function(state)
		local missing, reason = BuildProject.apply(state, project)
		if not missing then
			return false, reason
		end
		-- Os motores saem logo depois, em edit; quem carregou precisa saber que faltou algo.
		return true, { Missing = missing, Motors = if isMotorless then state:removePropulsion() else 0 }
	end)
end

function BuildService.start()
	PlotService.onRelease(function(player, plot)
		builds[player] = nil
		plot.Pieces:ClearAllChildren()
		plot.Connections:ClearAllChildren()
		for _, name in ATTRIBUTES do
			plot.Model:SetAttribute(name, nil)
		end
	end)
	ServerNet.handle("PlacePiece", placePiece)
	ServerNet.handle("MovePieces", movePieces)
	ServerNet.handle("DuplicatePieces", duplicatePieces)
	ServerNet.handle("RemovePieces", removePieces)
	ServerNet.handle("UnifyPieces", unifyPieces)
	ServerNet.handle("SeparatePieces", separatePieces)
	ServerNet.handle("Undo", function(player)
		return travel(player, "undo")
	end)
	ServerNet.handle("Redo", function(player)
		return travel(player, "redo")
	end)
end

return BuildService
