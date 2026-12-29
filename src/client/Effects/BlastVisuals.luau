--[[
	O que se vê em uma explosão ou em uma peça despedaçada. Só enfeite: nada aqui bate em nada.
	speed é a velocidade do tempo: no replay em câmera lenta, tudo anda mais devagar.
]]
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local EffectTypes = require(ReplicatedStorage.Shared.Net.EffectTypes)
local PieceShapes = require(ReplicatedStorage.Shared.Build.PieceShapes)
local Sounds = require(script.Parent.Sounds)

local FIRE, SMOKE = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local rgb = Color3.fromRGB
local HOT, ORANGE, SOOT = rgb(255, 244, 200), rgb(255, 130, 30), rgb(45, 42, 40)
local PARTY = { rgb(255, 70, 90), rgb(255, 215, 60), rgb(80, 220, 120), rgb(80, 160, 255), rgb(215, 100, 255) }
local MAX_CHUNKS = 160 -- cacos ao mesmo tempo, para não pesar

local BlastVisuals = {}

local random = Random.new()
local chunkCount = 0
local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace

-- Um ponto no mundo de onde saem partículas e luz.
local function spot(position: Vector3, seconds: number): Attachment
	local at = Instance.new("Attachment")
	at.Name = "EffectSpot"
	at.WorldPosition = position
	at.Parent = workspace.Terrain
	Debris:AddItem(at, seconds)
	return at
end

-- Some com tudo de uma vez. O replay usa ao trocar de câmera, para a fumaça de uma cena não cobrir a outra.
function BlastVisuals.clear()
	for _, part in folder:GetChildren() do
		part:Destroy()
	end
	for _, at in workspace.Terrain:GetChildren() do
		if at.Name == "EffectSpot" then
			at:Destroy()
		end
	end
end

local function ghost(shape: Enum.PartType, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = folder
	return part
end

local function grow(part: Part, size: Vector3, seconds: number)
	TweenService:Create(part, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = size, Transparency = 1 }):Play()
	Debris:AddItem(part, seconds + 0.1)
end

local function burst(at: Attachment, texture: string, count: number, size: number, life: number, launch: number, speed: number, colors: ColorSequence, glow: number, pull: number)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = texture
	emitter.Color = colors
	emitter.LightEmission = glow
	emitter.Lifetime = NumberRange.new(life * 0.6, life)
	emitter.Speed = NumberRange.new(launch * 0.3, launch)
	emitter.Drag = 2
	emitter.Acceleration = Vector3.new(0, pull, 0)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(0.3, size), NumberSequenceKeypoint.new(1, size * 1.3) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) })
	emitter.TimeScale = speed
	emitter.Parent = at
	emitter:Emit(count)
end

-- Um caco que voa girando e some. A trajetória é calculada, não simulada: assim ela obedece à câmera lenta.
local function chunk(position: Vector3, velocity: Vector3, size: Vector3, color: Color3, material: Enum.Material, speed: number, seconds: number)
	if chunkCount >= MAX_CHUNKS then
		return
	end
	chunkCount += 1
	local part = ghost(Enum.PartType.Block, size, CFrame.new(position), color, material)
	local spin = Vector3.new(random:NextNumber(-9, 9), random:NextNumber(-9, 9), random:NextNumber(-9, 9))
	task.spawn(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { folder }
		local ground = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -200, 0), params)
		local floorY = if ground then ground.Position.Y + size.Y / 2 else -math.huge
		local time = 0
		while time < seconds do
			time += task.wait() * speed
			local height = position.Y + velocity.Y * time - workspace.Gravity * 0.5 * time * time
			local at = Vector3.new(position.X + velocity.X * time, math.max(height, floorY), position.Z + velocity.Z * time)
			part.CFrame = CFrame.new(at) * CFrame.Angles(spin.X * time, spin.Y * time, spin.Z * time)
			if height <= floorY then
				break
			end
		end
		task.wait(1 / speed)
		chunkCount -= 1
		part:Destroy()
	end)
end

local function scatter(power: number): Vector3
	return Vector3.new(random:NextNumber(-1, 1), random:NextNumber(0.5, 1.6), random:NextNumber(-1, 1)).Unit * random:NextNumber(0.4, 1) * power
end

function BlastVisuals.explode(data: EffectTypes.Explosion, speed: number)
	local position, radius = data.Position, data.Blast.Radius
	local isParty = data.Blast.IsFirework == true
	local origin = CFrame.new(position)
	local color = if isParty then PARTY[random:NextInteger(1, #PARTY)] else ORANGE
	grow(ghost(Enum.PartType.Ball, Vector3.one * 2, origin, HOT, Enum.Material.Neon), Vector3.one * radius * 1.1, 0.22 / speed)
	local flame = ghost(Enum.PartType.Ball, Vector3.one * 2, origin, color, Enum.Material.Neon)
	flame.Transparency = 0.25
	grow(flame, Vector3.one * radius * 1.7, 0.4 / speed)
	-- Onda de choque rente ao chão. O cilindro deitado fica com o eixo X para cima.
	local wave = ghost(Enum.PartType.Cylinder, Vector3.new(0.6, 2, 2), origin * CFrame.Angles(0, 0, math.rad(90)), HOT, Enum.Material.Neon)
	wave.Transparency = 0.4
	grow(wave, Vector3.new(0.2, radius * 4, radius * 4), 0.5 / speed)

	local at = spot(position, 3.5 / speed)
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = math.min(60, radius * 3)
	glow.Brightness = 12
	glow.Parent = at
	TweenService:Create(glow, TweenInfo.new(0.6 / speed), { Brightness = 0 }):Play()
	burst(at, FIRE, 45, radius * 0.45, 0.9, radius * 3, speed, ColorSequence.new(HOT, ORANGE), 0.8, 10)
	burst(at, SMOKE, 30, radius * 0.6, 3, radius * 1.4, speed, ColorSequence.new(SOOT, rgb(110, 106, 102)), 0, 12)
	if isParty then
		for _, tint in PARTY do
			burst(at, SPARK, 40, 1.6, 2.2, radius * 5, speed, ColorSequence.new(tint), 1, -30)
		end
	else
		burst(at, SPARK, 30, 0.9, 1.2, radius * 5, speed, ColorSequence.new(ORANGE), 1, -60)
	end
	for _ = 1, 10 do
		local tint = if isParty then PARTY[random:NextInteger(1, #PARTY)] else SOOT
		chunk(position, scatter(radius * 5), Vector3.new(random:NextNumber(0.4, 1.3), random:NextNumber(0.2, 0.6), random:NextNumber(0.4, 1.3)), tint, Enum.Material.Metal, speed, 3)
	end
	-- Explosão menor é mais aguda.
	Sounds.play("explosion", position, 1.6, math.clamp(18 / radius, 0.75, 1.6) * (0.5 + speed / 2) * random:NextNumber(0.92, 1.08))
end

-- A peça deixa de existir e vira cacos com as cores dela.
function BlastVisuals.shatter(piece: EffectTypes.Shattered, strength: number, speed: number)
	local shapes = PieceShapes.get(piece.Catalog) or {}
	local count = math.min(6, #shapes)
	for index = 1, count do
		local shape = shapes[math.ceil(index * #shapes / count)]
		local size = shape.Size
		local function smaller(side: number): number
			return math.clamp(side * 0.6, 0.2, 2)
		end
		local small = Vector3.new(smaller(size.X), smaller(size.Y), smaller(size.Z))
		chunk((piece.CFrame * shape.CFrame).Position, scatter(math.clamp(strength * 0.6, 25, 90)), small, shape.Color, shape.Material, speed, 3)
	end
end

function BlastVisuals.crash(data: EffectTypes.Crash, speed: number)
	for _, piece in data.Shattered do
		BlastVisuals.shatter(piece, data.Strength, speed)
	end
	local at = spot(data.Position, 1.5 / speed)
	burst(at, SPARK, math.clamp(math.round(data.Strength / 5), 6, 30), 0.8, 0.7, 50, speed, ColorSequence.new(HOT, ORANGE), 1, -60)
	burst(at, SMOKE, 8, 4, 1.2, 14, speed, ColorSequence.new(rgb(170, 160, 148)), 0, 4)
	local loud = math.clamp(data.Strength / 120, 0.4, 1.6)
	Sounds.play("thud", data.Position, loud * 1.6, random:NextNumber(0.45, 0.65) * (0.5 + speed / 2))
	Sounds.play("explosion", data.Position, loud * 0.35, random:NextNumber(2, 2.6) * (0.5 + speed / 2))
end

return BlastVisuals
