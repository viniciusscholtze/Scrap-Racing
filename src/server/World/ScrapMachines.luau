--[[
	As máquinas e os objetos do ferro-velho, usados no lugar de teste e na corrida: impulso, rampa de salto,
	martelo giratório, prensa e pilha de caixas. ground é o ponto do chão, com -Z para onde os carros vão.
]]
local CollectionService = game:GetService("CollectionService")

local EffectNet = require(script.Parent.Parent.Net.EffectNet)
local DamageService = require(script.Parent.Parent.Vehicle.DamageService)
local PropService = require(script.Parent.PropService)
local WorldParts = require(script.Parent.WorldParts)

export type Press = { Size: Vector3, Height: number, OpenSeconds: number, ClosedSeconds: number, Power: number }

local ScrapMachines = {}

local block, paint = WorldParts.block, WorldParts.paint
local rgb = Color3.fromRGB
local YELLOW, BLACK, RED = rgb(235, 185, 45), rgb(35, 35, 38), rgb(200, 60, 50)
local PRESS_FALL = 0.18 -- segundos

-- Posições em fila, centradas, de spacing em spacing.
function ScrapMachines.spread(count: number, spacing: number): { number }
	local result = {}
	for index = 1, count do
		result[index] = (index - (count + 1) / 2) * spacing
	end
	return result
end
local spread = ScrapMachines.spread

-- Listras amarelas e pretas em volta de um perigo.
function ScrapMachines.hazardStripes(center: CFrame, width: number, depth: number, parent: Instance)
	for index, x in spread(width // 10, 10) do
		for _, side in { -1, 1 } do
			paint("Stripe", Vector3.new(10, 0.1, 5), center * CFrame.new(x, 0, side * (depth / 2 + 2.5)), if index % 2 == 0 then YELLOW else BLACK, parent)
		end
	end
end

-- center fica no meio da faixa.
function ScrapMachines.boost(center: CFrame, width: number, length: number, parent: Instance)
	local pad = paint("Boost", Vector3.new(width, 0.1, length), center, rgb(40, 170, 220), parent)
	pad.Material = Enum.Material.Neon
	pad.Transparency = 0.35
	CollectionService:AddTag(pad, "BoostPad")
	for step = 1, 4 do
		for _, side in { -1, 1 } do
			local arrow = center * CFrame.new(side * 3.2, 0.06, length / 2 - step * length / 5) * CFrame.Angles(0, side * math.rad(40), 0)
			paint("BoostArrow", Vector3.new(9, 0.1, 2), arrow, rgb(240, 250, 255), parent)
		end
	end
end

function ScrapMachines.kicker(ground: CFrame, width: number, length: number, degrees: number, parent: Instance)
	local angle = math.rad(degrees)
	local height, run = length * math.sin(angle), length * math.cos(angle)
	local wedge = Instance.new("WedgePart")
	wedge.Name = "Kicker"
	wedge.Anchored = true
	wedge.Size = Vector3.new(width, height, run)
	-- A parte alta da cunha fica em +Z; virada, ela fica para onde os carros vão.
	wedge.CFrame = ground * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.pi, 0)
	wedge.Color = YELLOW
	wedge.Material = Enum.Material.DiamondPlate
	wedge.Parent = parent
end

-- Um carro velho amassado, sobre o qual não dá para passar.
function ScrapMachines.wreck(ground: CFrame, color: Color3, parent: Instance)
	block("Wreck", Vector3.new(44, 7, 17), ground * CFrame.new(0, 3.5, 0), color, Enum.Material.CorrodedMetal, parent)
	block("Wreck", Vector3.new(22, 7, 15), ground * CFrame.new(-2, 10, 0) * CFrame.Angles(0, 0, math.rad(4)), color, Enum.Material.CorrodedMetal, parent)
	for _, x in { -14, 14 } do
		local wheel = block("Wreck", Vector3.new(19, 8, 8), ground * CFrame.new(x, 3.4, 0) * CFrame.Angles(0, math.rad(90), 0), rgb(30, 30, 32), Enum.Material.Rubber, parent)
		wheel.Shape = Enum.PartType.Cylinder
	end
end

-- Pilha de caixas em pirâmide. Com group, ela não volta depois de derrubada (ver PropService).
function ScrapMachines.pile(ground: CFrame, rows: number, group: string?)
	local size = 3 -- lado do Crate; as de papelão são um pouco menores
	local boxes = {}
	for row = 1, rows do
		for _, x in spread(rows - row + 2, size + 0.3) do
			local catalog = if (row + #boxes) % 3 == 0 then "CardboardBox" else "Crate"
			local half = if catalog == "Crate" then 1.5 else 1.25
			-- Caixas de papelão só no alto, para a pilha ficar de pé.
			if catalog == "CardboardBox" and row < rows then
				catalog, half = "Crate", 1.5
			end
			table.insert(boxes, { Catalog = catalog, Home = ground * CFrame.new(x, (row - 1) * size + half + 0.02, 0) })
		end
	end
	PropService.addPile(boxes, group)
end

-- Um motor de física gira o martelo: assim ele empurra de verdade o que encontra. speed negativo gira ao contrário.
function ScrapMachines.hammer(center: CFrame, reach: number, speed: number, parent: Instance)
	local post = block("HammerPost", Vector3.new(8, 14, 8), center * CFrame.new(0, 7, 0), BLACK, Enum.Material.Metal, parent)
	local arm = block("HammerArm", Vector3.new(reach * 2, 3, 4), center * CFrame.new(0, 3, 0), YELLOW, Enum.Material.DiamondPlate, parent)
	for _, side in { -1, 1 } do
		local head = block("HammerHead", Vector3.new(9, 7, 10), arm.CFrame * CFrame.new(side * reach, 1, 0), RED, Enum.Material.Metal, parent)
		head.CustomPhysicalProperties = PhysicalProperties.new(8, 0.3, 0.2)
		head.Anchored = false
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = arm, head
		weld.Parent = head
		CollectionService:AddTag(head, "ReplayProp")
	end
	arm.CustomPhysicalProperties = PhysicalProperties.new(8, 0.3, 0.2)
	CollectionService:AddTag(arm, "ReplayProp")
	local onPost, onArm = Instance.new("Attachment"), Instance.new("Attachment")
	-- O eixo da dobradiça é o X do Attachment: aqui ele aponta para cima.
	local upright = CFrame.Angles(0, 0, math.rad(90))
	onPost.CFrame = CFrame.new(0, -4, 0) * upright
	onArm.CFrame = upright
	onPost.Parent, onArm.Parent = post, arm
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0, hinge.Attachment1 = onPost, onArm
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.MotorMaxTorque = math.huge
	hinge.AngularVelocity = speed
	hinge.Parent = post
	local ignore = Instance.new("NoCollisionConstraint")
	ignore.Part0, ignore.Part1 = post, arm
	ignore.Parent = post
	arm.Anchored = false
	for step = 0, 7 do
		local ringAt = center * CFrame.Angles(0, step * math.pi / 4, 0) * CFrame.new(0, 0, reach + 8)
		paint("Stripe", Vector3.new(reach * 0.4, 0.1, 3), ringAt, YELLOW, parent)
	end
end

local function runPress(plate: Part, ground: CFrame, config: Press, delaySeconds: number)
	local thickness = config.Size.Y
	local up = ground * CFrame.new(0, config.Height + thickness / 2, 0)
	local down = ground * CFrame.new(0, thickness / 2 + 1, 0)
	task.wait(delaySeconds)
	while plate.Parent do
		plate.CFrame = up
		task.wait(config.OpenSeconds - 0.8)
		-- Aviso: treme antes de cair.
		for tick = 1, 8 do
			plate.CFrame = up * CFrame.new(0, if tick % 2 == 0 then 0.8 else -0.8, 0)
			task.wait(0.1)
		end
		local startedAt = os.clock()
		while os.clock() - startedAt < PRESS_FALL do
			plate.CFrame = up:Lerp(down, ((os.clock() - startedAt) / PRESS_FALL) ^ 2)
			task.wait()
		end
		if not plate.Parent then
			return -- o cenário foi desmontado enquanto ela caía
		end
		plate.CFrame = down
		local zone = Vector3.new(config.Size.X, 16, config.Size.Z)
		EffectNet.slam({ Position = ground.Position, Size = zone })
		DamageService.crush(ground * CFrame.new(0, zone.Y / 2, 0), zone, config.Power)
		task.wait(config.ClosedSeconds)
		for step = 1, 20 do
			plate.CFrame = down:Lerp(up, step / 20)
			task.wait(0.05)
		end
	end
end

function ScrapMachines.press(ground: CFrame, config: Press, delaySeconds: number, parent: Instance)
	local size = config.Size
	local plate = block("PressPlate", size, ground * CFrame.new(0, config.Height, 0), RED, Enum.Material.DiamondPlate, parent)
	plate.CanCollide = false -- quem está embaixo é danificado pelo servidor, não empurrado
	CollectionService:AddTag(plate, "ReplayProp")
	for _, side in { -1, 1 } do
		block("PressPost", Vector3.new(6, config.Height + 24, 10), ground * CFrame.new(side * (size.X / 2 + 4), (config.Height + 24) / 2, 0), BLACK, Enum.Material.Metal, parent)
	end
	block("PressBeam", Vector3.new(size.X + 14, 8, 14), ground * CFrame.new(0, config.Height + 24, 0), YELLOW, Enum.Material.Metal, parent)
	paint("PressFloor", Vector3.new(size.X, 0.1, size.Z), ground, rgb(70, 60, 55), parent)
	ScrapMachines.hazardStripes(ground, size.X, size.Z, parent)
	task.spawn(runPress, plate, ground, config, delaySeconds)
end

return ScrapMachines
