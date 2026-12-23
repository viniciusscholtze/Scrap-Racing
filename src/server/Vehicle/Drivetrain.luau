--[[
	Decide o que cada eixo de roda faz: força recebida, sentido, se vira e quanto freia. Módulo puro.
	Regras provisórias:
	  - Só funciona o que está ligado, por qualquer caminho de conexões, ao banco do piloto.
	  - A força de todos os motores é dividida igualmente entre as rodas ligadas.
	  - As rodas da metade da frente viram. A frente é -Z, o lado da faixa amarela.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ConnectionGraph = require(ReplicatedStorage.Shared.Build.ConnectionGraph)
local VehicleConfig = require(ReplicatedStorage.Shared.Config.VehicleConfig)
local BuildState = require(script.Parent.Parent.Build.BuildState)

type Pieces = { [string]: BuildState.Piece }
type Connections = { [string]: BuildState.Connection }
export type Axle = {
	Torque: number,
	MaxSpeed: number, -- rad/s
	BrakeTorque: number,
	-- 1 ou -1: para que lado o eixo gira ao andar para a frente. 0: a roda está deitada ou de lado.
	Direction: number,
	Steers: boolean,
}

local Drivetrain = {}

-- Rodas mais próximas do que isto, no comprimento, contam como um eixo só.
local MIN_WHEELBASE = 1
local FALLBACK_SPEED = 1

function Drivetrain.wheelOf(connection: BuildState.Connection, pieces: Pieces): string
	return if pieces[connection.A].Entry.Behavior == "Wheel" then connection.A else connection.B
end

-- As rodas que viram. Calculado uma vez, com o veículo inteiro, para não mudar quando ele perde peças.
function Drivetrain.steeringWheels(pieces: Pieces): { [string]: boolean }
	local front, back = math.huge, -math.huge
	for _, piece in pieces do
		if piece.Entry.Behavior == "Wheel" then
			front = math.min(front, piece.CFrame.Z)
			back = math.max(back, piece.CFrame.Z)
		end
	end
	local steering: { [string]: boolean } = {}
	if back - front < MIN_WHEELBASE then
		return steering
	end
	for id, piece in pieces do
		if piece.Entry.Behavior == "Wheel" and piece.CFrame.Z < (front + back) / 2 then
			steering[id] = true
		end
	end
	return steering
end

-- driver é o banco do piloto, ou nil se não há. health vai de 0 a 1 por peça.
function Drivetrain.compute(
	pieces: Pieces,
	connections: Connections,
	driver: string?,
	health: { [string]: number },
	steering: { [string]: boolean }
): { [string]: Axle }
	local linked = if driver then ConnectionGraph.linkedTo(driver, connections) else {}
	local torque, maxSpeed, mass = 0, 0, 0
	for id in linked do
		local entry = pieces[id].Entry
		mass += entry.Mass
		if entry.Motor then
			torque += entry.Motor.Torque * health[id]
			maxSpeed = math.max(maxSpeed, entry.Motor.MaxSpeed)
		end
	end

	-- Uma roda presa a duas peças tem dois eixos, mas só o primeiro recebe força e freio.
	local keys = {}
	for key, connection in connections do
		if connection.Kind == "Axle" then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	local mainAxle: { [string]: string } = {}
	local driven, wheels = 0, 0
	local function direction(wheel: string): number
		local sideways = pieces[wheel].CFrame.XVector.X
		return if math.abs(sideways) < 0.5 then 0 else -math.sign(sideways)
	end
	for _, key in keys do
		local wheel = Drivetrain.wheelOf(connections[key], pieces)
		if linked[wheel] and not mainAxle[wheel] then
			mainAxle[wheel] = key
			wheels += 1
			driven += math.abs(direction(wheel))
		end
	end

	local axles: { [string]: Axle } = {}
	for _, key in keys do
		local wheel = Drivetrain.wheelOf(connections[key], pieces)
		local isMain = mainAxle[wheel] == key
		local radius = pieces[wheel].Entry.Size.Y / 2
		axles[key] = {
			Torque = if isMain and driven > 0 and direction(wheel) ~= 0 then torque / driven else 0,
			MaxSpeed = math.max(maxSpeed, FALLBACK_SPEED),
			BrakeTorque = if isMain then VehicleConfig.Drive.BrakeDeceleration * mass * radius / wheels else 0,
			Direction = direction(wheel),
			Steers = linked[wheel] == true and steering[wheel] == true,
		}
	end
	return axles
end

return Drivetrain
