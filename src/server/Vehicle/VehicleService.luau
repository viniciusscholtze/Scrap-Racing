--[[
	O veículo que cada jogador tem no mundo, seja no teste ou na corrida: coloca, segura, solta e tira.
	Cada jogador tem no máximo um. A vaga avisa o cliente pelo atributo Testing.
]]
local BuildState = require(script.Parent.Parent.Build.BuildState)
local BuildService = require(script.Parent.Parent.Build.BuildService)
local PlotService = require(script.Parent.Parent.Build.PlotService)
local DamageService = require(script.Parent.DamageService)
local VehicleAssembler = require(script.Parent.VehicleAssembler)

export type Vehicle = VehicleAssembler.Vehicle
export type Place = "Land" | "Water" | "Hill" | "Scrapyard" | "Race"

-- State: a construção a montar; sem ela, a que está na vaga. IsHeld: parado até o release.
-- IsUnpowered: motores, hélices e propulsores não têm força.
export type Options = { State: BuildState.BuildState?, IsHeld: boolean, IsUnpowered: boolean }

local RELEASE_SECONDS = 0.1

local VehicleService = {}

local vehicles: { [Player]: Vehicle } = {}
local vehicleFolder: Folder
local isHillReserved = false

local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

-- Só o dono pode ficar no banco.
local function reserveSeat(seat: Seat, player: Player)
	seat:GetPropertyChangedSignal("Occupant"):Connect(function()
		local occupant = seat.Occupant
		if occupant and occupant ~= getHumanoid(player) then
			occupant.Sit = false
		end
	end)
end

local function seatOwner(vehicle: Vehicle, player: Player)
	for _, part in vehicle.Parts do
		if part:IsA("Seat") then
			reserveSeat(part, player)
		end
	end
	local core: BasePart = vehicle.Parts[vehicle.CoreId]
	local humanoid = getHumanoid(player)
	if core:IsA("Seat") and humanoid and humanoid.Health > 0 then
		core:Sit(humanoid)
	end
end

-- O aparelho do piloto simula o veículo, para os comandos responderem na hora.
local function giveControl(vehicle: Vehicle, player: Player)
	for _, part in vehicle.Parts do
		if part:CanSetNetworkOwnership() then
			part:SetNetworkOwner(player)
		end
	end
end

local function clear(player: Player, plot: PlotService.Plot)
	local vehicle = vehicles[player]
	vehicles[player] = nil
	plot.Model:SetAttribute("Testing", nil)
	if vehicle then
		DamageService.unwatch(vehicle)
		vehicle.Model:Destroy()
	end
end

local function returnToPlot(player: Player, plot: PlotService.Plot)
	local character = player.Character
	local spawnPad = plot.Model:FindFirstChild("Spawn")
	if not character or not spawnPad or not spawnPad:IsA("BasePart") then
		return
	end
	character:PivotTo(spawnPad.CFrame * CFrame.new(0, 4, 0))
	-- Sem zerar, o personagem continuaria na velocidade em que o veículo estava.
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

function VehicleService.get(player: Player): Vehicle?
	return vehicles[player]
end

-- Solta para a física um veículo que estava seguro.
function VehicleService.release(player: Player)
	local vehicle = vehicles[player]
	if vehicle then
		VehicleAssembler.release(vehicle)
		giveControl(vehicle, player)
		DamageService.watch(vehicle, player.UserId)
	end
end

-- Monta uma cópia da construção e senta o dono nela. originFor recebe o ponto mais baixo do veículo
-- e devolve onde fica o centro do chão da vaga.
function VehicleService.launch(
	player: Player,
	place: Place,
	originFor: (plotX: number, lowest: number) -> CFrame,
	options: Options
): (boolean, string?)
	local plot = PlotService.get(player)
	local state = options.State or BuildService.getState(player)
	if not plot or not state then
		return false, "NoPlot"
	elseif vehicles[player] then
		return false, "Testing"
	elseif place == "Hill" and isHillReserved then
		return false, "HillBusy"
	elseif state.pieceCount == 0 then
		return false, "EmptyBuild"
	elseif not state:driver() then
		return false, "NoDriver"
	end
	local origin = originFor(plot.Origin.Position.X, state:lowestPoint())
	local vehicle = VehicleAssembler.assemble(state, origin, `Vehicle_{player.UserId}`, vehicleFolder, options.IsUnpowered)
	vehicles[player] = vehicle
	plot.Model:SetAttribute("TestPlace", place)
	plot.Model:SetAttribute("Testing", true)
	if not options.IsHeld then
		VehicleService.release(player)
	end
	seatOwner(vehicle, player)
	return true, nil
end

-- Tira o veículo do mundo e leva o dono de volta à vaga. Com expected, só se ainda for aquele.
function VehicleService.remove(player: Player, expected: Vehicle?): boolean
	local plot = PlotService.get(player)
	local vehicle = vehicles[player]
	if not plot or not vehicle or (expected and expected ~= vehicle) then
		return false
	end
	local humanoid = getHumanoid(player)
	if humanoid then
		humanoid.Sit = false
	end
	clear(player, plot)
	-- Espera o banco soltar o personagem antes de trazê-lo de volta.
	task.wait(RELEASE_SECONDS)
	-- Se nesse instante ele já largou de novo, levar o personagem arrastaria o veículo novo junto.
	if not vehicles[player] then
		returnToPlot(player, plot)
	end
	return true
end

-- Durante uma corrida na descida, quem está só treinando nela volta para a vaga.
function VehicleService.reserveHill(isReserved: boolean)
	isHillReserved = isReserved
	if isReserved then
		for player in table.clone(vehicles) do
			local plot = PlotService.get(player)
			if plot and plot.Model:GetAttribute("TestPlace") == "Hill" then
				task.spawn(function()
					VehicleService.remove(player)
				end)
			end
		end
	end
end

function VehicleService.start()
	vehicleFolder = Instance.new("Folder")
	vehicleFolder.Name = "TestVehicles"
	vehicleFolder.Parent = workspace
	PlotService.onRelease(clear)
end

return VehicleService
