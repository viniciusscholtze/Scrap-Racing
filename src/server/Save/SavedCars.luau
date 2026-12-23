--[[
	A lista de carros salvos de um jogador, no formato em que é guardada. Módulo puro.
	Se o formato mudar, some 1 a VERSION e converta aqui o que veio da versão anterior.
]]
local BuildProject = require(script.Parent.Parent.Build.BuildProject)

export type Car = { Number: number, Project: BuildProject.Project }
export type Data = { Version: number, Cars: { Car } }

local VERSION = 1

local SavedCars = {}

function SavedCars.new(): Data
	return { Version = VERSION, Cars = {} }
end

-- Lê o que veio do armazenamento. nil se não dá para entender: quem chama não pode gravar por cima.
function SavedCars.parse(raw: any): Data?
	if raw == nil then
		return SavedCars.new()
	elseif type(raw) ~= "table" or raw.Version ~= VERSION or type(raw.Cars) ~= "table" then
		return nil
	end
	for _, car in raw.Cars do
		if type(car) ~= "table" or type(car.Number) ~= "number" or not BuildProject.isValid(car.Project) then
			return nil
		end
	end
	return raw
end

function SavedCars.idOf(car: Car): string
	return `car{car.Number}`
end

function SavedCars.find(data: Data, id: string): (Car?, number?)
	for index, car in data.Cars do
		if SavedCars.idOf(car) == id then
			return car, index
		end
	end
	return nil, nil
end

-- O carro novo recebe o menor número livre. nil se não há espaço.
function SavedCars.add(data: Data, project: BuildProject.Project, max: number): Car?
	if #data.Cars >= max then
		return nil
	end
	local number = 1
	while SavedCars.find(data, `car{number}`) do
		number += 1
	end
	local car: Car = { Number = number, Project = project }
	table.insert(data.Cars, car)
	table.sort(data.Cars, function(a: Car, b: Car)
		return a.Number < b.Number
	end)
	return car
end

function SavedCars.remove(data: Data, id: string): boolean
	local _, index = SavedCars.find(data, id)
	if index then
		table.remove(data.Cars, index)
	end
	return index ~= nil
end

return SavedCars
