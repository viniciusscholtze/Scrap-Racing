--[[
	O caminho da pista, visto de cima: uma linha com os cantos arredondados. Módulo puro.
	Serve para montar a pista e para saber quanto cada veículo já percorreu dela.
]]
export type Point = { X: number, Z: number, Surface: string }
export type Section = { From: Vector3, To: Vector3, Start: number, Length: number, Surface: string }
type Data = { sections: { Section }, length: number }

local TrackPath = {}
TrackPath.__index = TrackPath
export type TrackPath = typeof(setmetatable({} :: Data, TrackPath))

local function flat(point: Point): Vector3
	return Vector3.new(point.X, 0, point.Z)
end

function TrackPath.new(points: { Point }, radius: number, stepDegrees: number): TrackPath
	local sections: { Section } = {}
	local total = 0
	local last = flat(points[1])
	local function add(to: Vector3, surface: string)
		local length = (to - last).Magnitude
		if length > 1e-3 then
			table.insert(sections, { From = last, To = to, Start = total, Length = length, Surface = surface })
			total += length
			last = to
		end
	end
	for index = 2, #points - 1 do
		local corner = flat(points[index])
		local incoming = (corner - flat(points[index - 1])).Unit
		local outgoing = (flat(points[index + 1]) - corner).Unit
		local turn = math.acos(math.clamp(incoming:Dot(outgoing), -1, 1))
		local tangent = radius * math.tan(turn / 2)
		local side = math.sign(incoming:Cross(outgoing).Y)
		local before, after = points[index - 1].Surface, points[index].Surface
		add(corner - incoming * tangent, before)
		-- O centro do arco fica para o lado da curva.
		local center = last + Vector3.new(0, side, 0):Cross(incoming) * radius
		local arm = last - center
		local steps = math.max(1, math.ceil(math.deg(turn) / stepDegrees))
		for step = 1, steps do
			local rotated = CFrame.Angles(0, side * turn * step / steps, 0) * arm
			add(center + rotated, if step <= steps / 2 then before else after)
		end
	end
	add(flat(points[#points]), points[#points - 1].Surface)
	return setmetatable({ sections = sections, length = total }, TrackPath)
end

-- O ponto da pista a essa distância do começo, com -Z apontando para onde se corre.
function TrackPath.frameAt(self: TrackPath, distance: number): CFrame
	local found = self.sections[#self.sections]
	for _, section in self.sections do
		if distance < section.Start + section.Length then
			found = section
			break
		end
	end
	local direction = (found.To - found.From).Unit
	local position = found.From + direction * (distance - found.Start)
	return CFrame.lookAt(position, position + direction)
end

-- Quanto da pista fica para trás de position e a que distância do meio ela está. Só procura a até
-- reach de near: assim, pular para outra parte da pista não conta como avançar.
function TrackPath.locate(self: TrackPath, position: Vector3, near: number, reach: number): (number?, number)
	local point = Vector3.new(position.X, 0, position.Z)
	local best: number?, bestOffset = nil, math.huge
	for _, section in self.sections do
		if section.Start > near + reach or section.Start + section.Length < near - reach then
			continue
		end
		local direction = (section.To - section.From).Unit
		local along = math.clamp((point - section.From):Dot(direction), 0, section.Length)
		local offset = (section.From + direction * along - point).Magnitude
		if offset < bestOffset and math.abs(section.Start + along - near) <= reach then
			best, bestOffset = section.Start + along, offset
		end
	end
	return best, bestOffset
end

return TrackPath
