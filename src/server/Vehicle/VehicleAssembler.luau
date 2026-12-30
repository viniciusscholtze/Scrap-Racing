--[[
	Transforma uma construção (BuildState) em um veículo físico.
	Solda vira WeldConstraint. Eixo vira HingeConstraint com motor, desligado até o piloto acelerar.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildGeometry = require(ReplicatedStorage.Shared.Build.BuildGeometry)
local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local LiftModel = require(ReplicatedStorage.Shared.Vehicle.LiftModel)
local WheelModel = require(ReplicatedStorage.Shared.Vehicle.WheelModel)
local PieceFactory = require(ReplicatedStorage.Shared.Build.PieceFactory)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local BuildState = require(script.Parent.Parent.Build.BuildState)
local Drivetrain = require(script.Parent.Drivetrain)
local Propulsion = require(script.Parent.Propulsion)

export type Vehicle = {
	Model: Model,
	Pieces: { [string]: BuildState.Piece },
	Parts: { [string]: Part },
	-- Só as conexões que ainda não quebraram.
	Connections: { [string]: BuildState.Connection },
	-- O que existe no mundo por causa de cada conexão.
	Joints: { [string]: { Instance } },
	Hinges: { [string]: HingeConstraint },
	-- Vida de cada peça, de 0 a 1.
	Health: { [string]: number },
	Steering: { [string]: boolean },
	-- Banco do motorista.
	CoreId: string,
	-- Na descida sem motor, motores, hélices e propulsores não têm força.
	IsUnpowered: boolean,
	-- Quanto os propulsores e hélices aceleram o veículo, no máximo. Acelerar não é bater.
	ThrustAcceleration: number,
}

local FORWARD = Vector3.new(0, 0, -1)

local VehicleAssembler = {}

local function weld(a: BasePart, b: BasePart): { Instance }
	local constraint = Instance.new("WeldConstraint")
	constraint.Part0 = a
	constraint.Part1 = b
	constraint.Parent = a
	return { constraint }
end

-- A dobradiça gira em torno do eixo X dos Attachments, que é o eixo do cilindro da roda.
local function axle(wheel: BasePart, support: BasePart, up: Vector3): (HingeConstraint, { Instance })
	local onWheel = Instance.new("Attachment")
	onWheel.Name = "AxleWheel"
	onWheel.Parent = wheel
	local onSupport = Instance.new("Attachment")
	onSupport.Name = "AxleSupport"
	onSupport.CFrame = support.CFrame:ToObjectSpace(wheel.CFrame)
	onSupport.Parent = support
	local hinge = Instance.new("HingeConstraint")
	hinge.Name = "Axle"
	hinge.Attachment0 = onSupport
	hinge.Attachment1 = onWheel
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.AngularVelocity = 0
	hinge.MotorMaxTorque = 0
	-- Para virar, o piloto gira onSupport em volta deste eixo, que é o "para cima" do veículo.
	hinge:SetAttribute("SteerAxis", support.CFrame:VectorToObjectSpace(up))
	hinge.Parent = wheel
	return hinge, { hinge, onWheel, onSupport }
end

local function ignoreCollision(a: BasePart, b: BasePart)
	local constraint = Instance.new("NoCollisionConstraint")
	constraint.Part0 = a
	constraint.Part1 = b
	constraint.Parent = a
end

local function setAttributes(target: Instance, values: { [string]: any })
	for name, value in values do
		target:SetAttribute(name, value)
	end
end

-- Quanto cada roda gruda, pelo dano e pelo peso. O aparelho do piloto junta isso com o tipo de chão.
local function updateGrip(vehicle: Vehicle, mass: number, wheels: number)
	local minGrip = VehicleConfig.Damage.MinGrip
	for id, piece in vehicle.Pieces do
		local wheel = piece.Entry.Wheel
		if wheel then
			local worn = minGrip + (1 - minGrip) * vehicle.Health[id]
			local load = if wheels > 0 then mass / wheels else 0
			vehicle.Parts[id]:SetAttribute("Grip", worn * WheelModel.loadGrip(load, wheel.MaxLoad))
		end
	end
end

-- Quanto cada balão puxa para cima; quem aplica é o aparelho do piloto (Balloons).
local function updateLift(vehicle: Vehicle, linked: { [string]: boolean }, mass: number)
	local lifts, total = {}, 0
	for id, piece in vehicle.Pieces do
		if piece.Entry.Lift then
			lifts[id] = piece.Entry.Lift * vehicle.Health[id]
			total += if linked[id] then lifts[id] else 0
		end
	end
	local share = LiftModel.share(total, mass)
	for id, lift in lifts do
		local entry = vehicle.Pieces[id].Entry
		vehicle.Parts[id]:SetAttribute("Lift", if linked[id] then lift * share else entry.Mass * VehicleConfig.LooseLift)
	end
end

-- Atualiza a força, o freio e a direção de cada eixo e hélice.
-- Os valores chegam ao piloto por atributos.
function VehicleAssembler.updateDrivetrain(vehicle: Vehicle)
	local linked = ConnectionGraph.linkedTo(vehicle.CoreId, vehicle.Connections)
	local mass, wheels = 0, 0
	for id in linked do
		mass += vehicle.Pieces[id].Entry.Mass
		wheels += if vehicle.Pieces[id].Entry.Behavior == "Wheel" then 1 else 0
	end
	local thrust = 0
	for id, output in Propulsion.compute(vehicle.Pieces, linked, vehicle.Health) do
		if vehicle.IsUnpowered then
			output.Thrust = 0
		end
		thrust += output.Thrust
		setAttributes(vehicle.Parts[id], output :: any)
	end
	vehicle.ThrustAcceleration = thrust / mass
	updateGrip(vehicle, mass, wheels)
	updateLift(vehicle, linked, mass)
	local axles = Drivetrain.compute(
		vehicle.Pieces,
		vehicle.Connections,
		vehicle.CoreId,
		vehicle.Health,
		vehicle.Steering
	)
	for key, values in axles do
		if vehicle.IsUnpowered then
			values.Torque = 0
		end
		setAttributes(vehicle.Hinges[key], values :: any)
	end
end

-- Devolve o veículo montado e parado; release o solta para a física. Origin equivale ao centro do chão da vaga.
function VehicleAssembler.assemble(state: BuildState.BuildState, origin: CFrame, name: string, parent: Instance, isUnpowered: boolean): Vehicle
	local model = Instance.new("Model")
	model.Name = name
	local parts: { [string]: Part } = {}
	local health: { [string]: number } = {}
	for id, piece in state.pieces do
		local part = PieceFactory.create(piece.Entry)
		part.CFrame = origin * piece.CFrame
		part:SetAttribute("PieceId", id)
		part.Parent = model
		parts[id] = part
		health[id] = 1
	end

	local joints: { [string]: { Instance } } = {}
	local hinges: { [string]: HingeConstraint } = {}
	for key, connection in state.connections do
		if connection.Kind == "Weld" then
			joints[key] = weld(parts[connection.A], parts[connection.B])
		else
			local wheel = Drivetrain.wheelOf(connection, state.pieces)
			local support = if wheel == connection.A then connection.B else connection.A
			hinges[key], joints[key] = axle(parts[wheel], parts[support], origin.YVector)
		end
	end

	-- Sem isto, a roda travaria raspando na própria peça em que está montada.
	for id, piece in state.pieces do
		if piece.Entry.Behavior ~= "Wheel" then
			continue
		end
		for otherId, other in state.pieces do
			if
				otherId ~= id
				and BuildGeometry.gap(piece.CFrame, piece.Entry.Size, other.CFrame, other.Entry.Size)
					<= BuildConfig.ConnectionTolerance
			then
				ignoreCollision(parts[id], parts[otherId])
			end
		end
	end

	local coreId = assert(state:driver(), "veículo sem banco do motorista")
	local core = parts[coreId]
	model.PrimaryPart = core
	model:SetAttribute("Forward", core.CFrame:VectorToObjectSpace(origin:VectorToWorldSpace(FORWARD)))
	model:SetAttribute("Condition", 1)
	model:SetAttribute("Unpowered", isUnpowered)
	model:SetAttribute("StartPosition", core.Position)
	local vehicle: Vehicle = {
		Model = model,
		Pieces = table.clone(state.pieces),
		Parts = parts,
		Connections = table.clone(state.connections),
		Joints = joints,
		Hinges = hinges,
		Health = health,
		Steering = Drivetrain.steeringWheels(state.pieces),
		CoreId = coreId,
		IsUnpowered = isUnpowered,
		ThrustAcceleration = 0,
	}
	VehicleAssembler.updateDrivetrain(vehicle)

	for _, part in parts do
		part.Anchored = true
	end
	model.Parent = parent
	return vehicle
end

function VehicleAssembler.release(vehicle: Vehicle)
	for _, part in vehicle.Parts do
		part.Anchored = false
	end
end

return VehicleAssembler
