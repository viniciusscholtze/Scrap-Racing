--[[
	O que se vê em uma explosão ou em uma peça despedaçada. Só enfeite: nada aqui bate em nada.
	speed é a velocidade do tempo: no replay em câmera lenta, tudo anda mais devagar.
]]
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local EffectTypes = require(ReplicatedStorage.Shared.Net.EffectTypes)
local PieceShapes = require(ReplicatedStorage.Shared.Build.PieceShapes)
local Sounds = require(script.Parent.Sounds)

local FIRE, SMOKE = "rbxasset://textures/particles/fire_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local rgb = Color3.fromRGB
local HOT, ORANGE, SOOT = rgb(255, 244, 200), rgb(255, 130, 30), rgb(45, 42, 40)
local FLAME = rgb(255, 80, 20)
local PARTY = { rgb(255, 70, 90), rgb(255, 215, 60), rgb(80, 220, 120), rgb(80, 160, 255), rgb(215, 100, 255) }
local MAX_CHUNKS = if UserInputService.KeyboardEnabled then 260 else 120 -- cacos ao mesmo tempo, para não pesar
local MAX_SCARS = 14 -- manchas de queimado no chão
local SCAR_SECONDS = 12
local BOUNCE = 0.35 -- velocidade que sobra a um caco depois de quicar
local MAX_BOUNCES = 2
local FULL_BLASTS, CROWD_SECONDS = 2, 1.2

local BlastVisuals = {}

local random = Random.new()
local chunkCount = 0
local scars: { Part } = {}
local recent: { number } = {} -- quando foram as últimas explosões
local scene = 0 -- muda a cada clear: o que estava marcado para depois não acontece mais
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
	scene += 1
	table.clear(scars)
	table.clear(recent)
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

local function later(seconds: number, action: () -> ())
	local current = scene
	task.delay(seconds, function()
		if scene == current then
			action()
		end
	end)
end

local function groundBelow(position: Vector3): RaycastResult?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = { folder }
	for _, name in { "TestVehicles", "ReplayStage", "Props" } do
		local item = workspace:FindFirstChild(name)
		if item then
			table.insert(ignored, item)
		end
	end
	params.FilterDescendantsInstances = ignored
	return workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -200, 0), params)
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

-- Rastro de fogo atrás de um caco.
local function addTrail(part: Part, speed: number)
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(0, 0.5, 0), Vector3.new(0, -0.5, 0)
	a.Parent, b.Parent = part, part
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.55 / speed
	trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, HOT), ColorSequenceKeypoint.new(0.3, ORANGE), ColorSequenceKeypoint.new(1, SOOT) })
	trail.Transparency = NumberSequence.new(0.1, 1)
	trail.WidthScale = NumberSequence.new(1, 2.5)
	trail.LightEmission = 0.6
	trail.FaceCamera = true
	trail.Parent = part
end

-- Um caco que voa girando, quica e some. A trajetória é calculada, não simulada: assim ela obedece à câmera lenta.
local function chunk(position: Vector3, velocity: Vector3, size: Vector3, color: Color3, material: Enum.Material, speed: number, seconds: number, isBurning: boolean?)
	if chunkCount >= MAX_CHUNKS then
		return
	end
	chunkCount += 1
	local part = ghost(Enum.PartType.Block, size, CFrame.new(position), color, material)
	if isBurning then
		addTrail(part, speed)
	end
	local spin = Vector3.new(random:NextNumber(-14, 14), random:NextNumber(-14, 14), random:NextNumber(-14, 14))
	task.spawn(function()
		local ground = groundBelow(position)
		local floorY = if ground then ground.Position.Y + size.Y / 2 else -math.huge
		local from, launch = position, velocity
		local flight, total, bounces = 0, 0, 0
		local turned = CFrame.identity
		while total < seconds and part.Parent do
			local dt = task.wait() * speed
			flight += dt
			total += dt
			turned *= CFrame.Angles(spin.X * dt, spin.Y * dt, spin.Z * dt)
			local height = from.Y + launch.Y * flight - workspace.Gravity * 0.5 * flight * flight
			local at = Vector3.new(from.X + launch.X * flight, math.max(height, floorY), from.Z + launch.Z * flight)
			part.CFrame = CFrame.new(at) * turned
			if height <= floorY then
				bounces += 1
				local impact = workspace.Gravity * flight - launch.Y
				if bounces > MAX_BOUNCES or impact < 15 then
					break
				end
				from, flight = at, 0
				launch = Vector3.new(launch.X * 0.5, impact * BOUNCE, launch.Z * 0.5)
			end
		end
		task.wait(1.5 / speed)
		chunkCount -= 1
		part:Destroy()
	end)
end

local function scatter(power: number): Vector3
	return Vector3.new(random:NextNumber(-1, 1), random:NextNumber(0.5, 1.6), random:NextNumber(-1, 1)).Unit * random:NextNumber(0.4, 1) * power
end

-- Uma bola de fogo que cresce, sobe e vira fumaça.
local function fireball(position: Vector3, size: number, seconds: number, color: Color3, speed: number)
	local ball = ghost(Enum.PartType.Ball, Vector3.one * size * 0.25, CFrame.new(position), HOT, Enum.Material.Neon)
	local info = TweenInfo.new(seconds / speed, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ball, info, { Size = Vector3.one * size, Position = position + Vector3.new(0, size * 0.5, 0) }):Play()
	TweenService:Create(ball, TweenInfo.new(seconds * 0.45 / speed), { Color = color }):Play()
	later(seconds * 0.45 / speed, function()
		TweenService:Create(ball, TweenInfo.new(seconds * 0.55 / speed), { Color = SOOT, Transparency = 1 }):Play()
	end)
	Debris:AddItem(ball, seconds / speed + 0.1)
end

local function around(radius: number): Vector3
	return Vector3.new(random:NextNumber(-1, 1), random:NextNumber(0, 1), random:NextNumber(-1, 1)) * radius
end

-- Coluna de fumaça que continua subindo depois do fogo.
local function smokeColumn(at: Attachment, radius: number, speed: number)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = SMOKE
	smoke.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, ORANGE), ColorSequenceKeypoint.new(0.12, SOOT), ColorSequenceKeypoint.new(1, rgb(95, 92, 90)) })
	smoke.Lifetime = NumberRange.new(2.5, 4)
	smoke.Rate = 10
	smoke.Speed = NumberRange.new(radius * 0.8, radius * 1.3)
	smoke.SpreadAngle = Vector2.new(12, 12)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-30, 30)
	smoke.Size = NumberSequence.new(radius * 0.3, radius * 0.9)
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) })
	smoke.TimeScale = speed
	smoke.Parent = at
	task.delay(2.2 / speed, function()
		smoke.Enabled = false
	end)
end

-- Em uma reação em cadeia, só as primeiras explosões têm todos os detalhes: juntas, elas já enchem a tela.
local function isCrowded(speed: number): boolean
	local now = os.clock()
	while recent[1] and now - recent[1] > CROWD_SECONDS / speed do
		table.remove(recent, 1)
	end
	table.insert(recent, now)
	return #recent > FULL_BLASTS
end

local function scar(ground: RaycastResult, radius: number)
	local mark = ghost(Enum.PartType.Cylinder, Vector3.new(0.06, radius * 1.3, radius * 1.3), CFrame.new(ground.Position, ground.Position + ground.Normal) * CFrame.Angles(0, math.rad(90), 0), rgb(18, 16, 15), Enum.Material.Slate)
	mark.Transparency = 0.25
	table.insert(scars, mark)
	if #scars > MAX_SCARS then
		scars[1]:Destroy()
		table.remove(scars, 1)
	end
	later(SCAR_SECONDS * 0.6, function()
		TweenService:Create(mark, TweenInfo.new(SCAR_SECONDS * 0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(mark, SCAR_SECONDS)
end

function BlastVisuals.explode(data: EffectTypes.Explosion, speed: number)
	local position, radius = data.Position, data.Blast.Radius
	local isParty = data.Blast.IsFirework == true
	local origin = CFrame.new(position)
	local isLight = isCrowded(speed)
	local color = if isParty then PARTY[random:NextInteger(1, #PARTY)] else ORANGE
	-- Clarão, e depois várias bolas de fogo que se embolam.
	grow(ghost(Enum.PartType.Ball, Vector3.one * 2, origin, HOT, Enum.Material.Neon), Vector3.one * radius * 1.5, 0.18 / speed)
	fireball(position, radius * 1.3, 0.55, color, speed)
	for _ = 1, if isLight then 3 else 6 do
		local tint = if isParty then PARTY[random:NextInteger(1, #PARTY)] else ORANGE:Lerp(FLAME, random:NextNumber())
		fireball(position + around(radius * 0.55), radius * random:NextNumber(0.5, 0.95), random:NextNumber(0.5, 0.9), tint, speed)
	end
	-- Estouros menores logo depois.
	for index = 1, if isLight then 0 else 3 do
		later(index * random:NextNumber(0.1, 0.2) / speed, function()
			fireball(position + around(radius * 0.9), radius * random:NextNumber(0.35, 0.6), 0.45, color, speed)
			Sounds.play("explosion", position, 0.5, random:NextNumber(1.5, 2.1) * (0.5 + speed / 2))
		end)
	end
	-- Onda de choque rente ao chão. O cilindro deitado fica com o eixo X para cima.
	for index, reach in { 4.5, 3 } do
		local wave = ghost(Enum.PartType.Cylinder, Vector3.new(0.8 / index, 2, 2), origin * CFrame.Angles(0, 0, math.rad(90)), if index == 1 then HOT else color, Enum.Material.Neon)
		wave.Transparency = 0.45
		grow(wave, Vector3.new(0.2, radius * reach, radius * reach), 0.45 * index / speed)
	end
	local ground = groundBelow(position)
	if ground and position.Y - ground.Position.Y < radius then
		scar(ground, radius)
	end

	local at = spot(position, 7 / speed)
	local glow = Instance.new("PointLight")
	glow.Color = color
	glow.Range = 60
	glow.Brightness = 18
	glow.Parent = at
	TweenService:Create(glow, TweenInfo.new(1 / speed), { Brightness = 0 }):Play()
	burst(at, FIRE, if isLight then 25 else 60, radius * 0.5, 1.1, radius * 3.5, speed, ColorSequence.new(HOT, ORANGE), 0.8, 14)
	burst(at, SMOKE, if isLight then 10 else 25, radius * 0.7, 3.2, radius * 1.6, speed, ColorSequence.new(SOOT, rgb(110, 106, 102)), 0, 12)
	if not isLight then
		smokeColumn(at, radius, speed)
	end
	if isParty then
		for _, tint in PARTY do
			burst(at, SPARK, if isLight then 20 else 50, 1.8, 2.6, radius * 6, speed, ColorSequence.new(tint), 1, -30)
		end
	else
		burst(at, SPARK, 60, 1, 1.8, radius * 6, speed, ColorSequence.new(HOT, ORANGE), 1, -60)
	end
	for index = 1, if isLight then 6 else 16 do
		local tint = if isParty then PARTY[random:NextInteger(1, #PARTY)] else SOOT
		local size = Vector3.new(random:NextNumber(0.4, 1.6), random:NextNumber(0.2, 0.7), random:NextNumber(0.4, 1.6))
		chunk(position, scatter(radius * 6), size, tint, Enum.Material.Metal, speed, 4, index <= if isLight then 3 else 8)
	end
	-- Explosão menor é mais aguda. O estrondo grave por baixo dá o peso.
	local pitch = math.clamp(18 / radius, 0.75, 1.6) * (0.5 + speed / 2) * random:NextNumber(0.92, 1.08)
	Sounds.play("explosion", position, 1.8, pitch)
	Sounds.play("explosion", position, 1.4, pitch * 0.45)
end

-- A peça deixa de existir e vira cacos com as cores dela.
function BlastVisuals.shatter(piece: EffectTypes.Shattered, strength: number, speed: number)
	local shapes = PieceShapes.get(piece.Catalog) or {}
	local entry = PartCatalog.get(piece.Catalog)
	if entry and entry.Lift then
		-- Balão: estoura com confete e um estalo.
		burst(spot(piece.CFrame.Position, 1.5 / speed), SPARK, 25, 0.8, 0.8, 30, speed, ColorSequence.new(entry.Color), 0.6, -40)
		Sounds.play("explosion", piece.CFrame.Position, 0.5, 3 * (0.5 + speed / 2))
	end
	local count = math.min(10, #shapes)
	for index = 1, count do
		local shape = shapes[math.ceil(index * #shapes / count)]
		local size = shape.Size
		local function smaller(side: number): number
			return math.clamp(side * 0.6, 0.2, 2)
		end
		local small = Vector3.new(smaller(size.X), smaller(size.Y), smaller(size.Z))
		chunk((piece.CFrame * shape.CFrame).Position, scatter(math.clamp(strength * 0.75, 30, 110)), small, shape.Color, shape.Material, speed, 4)
	end
end

function BlastVisuals.crash(data: EffectTypes.Crash, speed: number)
	for _, piece in data.Shattered do
		BlastVisuals.shatter(piece, data.Strength, speed)
	end
	local at = spot(data.Position, 1.5 / speed)
	burst(at, SPARK, math.clamp(math.round(data.Strength / 3), 8, 55), 0.9, 0.9, 65, speed, ColorSequence.new(HOT, ORANGE), 1, -60)
	burst(at, SMOKE, 14, 6, 1.6, 18, speed, ColorSequence.new(rgb(170, 160, 148)), 0, 4)
	local loud = math.clamp(data.Strength / 120, 0.4, 1.6)
	Sounds.play("thud", data.Position, loud * 1.6, random:NextNumber(0.45, 0.65) * (0.5 + speed / 2))
	Sounds.play("explosion", data.Position, loud * 0.35, random:NextNumber(2, 2.6) * (0.5 + speed / 2))
end

return BlastVisuals
