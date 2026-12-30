--[[
	Os eventos de uma corrida: um principal, avisado antes, e às vezes um raro. Acontecem em um lugar da pista
	por onde todos passam, e nunca fecham a pista inteira. O aviso vai por atributos da pasta Match, e o lugar
	fica marcado no chão.
]]
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local PartCatalog = require(ReplicatedStorage.Shared.Config.PartCatalog)
local PieceFactory = require(ReplicatedStorage.Shared.Build.PieceFactory)
local ScrapRaceConfig = require(ReplicatedStorage.Shared.Config.ScrapRaceConfig)
local EffectNet = require(script.Parent.Parent.Net.EffectNet)
local DamageService = require(script.Parent.Parent.Vehicle.DamageService)
local WorldParts = require(script.Parent.Parent.World.WorldParts)
local Courses = require(script.Parent.Courses)

type Zone = { Frame: CFrame, Side: number, Tower: { Part } }
type Run = {
	Course: Courses.Course,
	Board: Instance,
	Folder: Folder,
	Zones: { Zone },
	IsOver: boolean,
	getCores: () -> { BasePart },
}
export type EventDirector = { start: () -> (), stop: () -> (), clear: () -> () }

local CONFIG = ScrapRaceConfig.Events
local BASE_WIDTH, MAX_SCALE = 190, 3 -- em um lugar mais largo que este, os eventos se espalham e aumentam
local RARE = "Ducks"
local rgb = Color3.fromRGB
local RED, BLACK = rgb(230, 45, 35), rgb(35, 35, 38)
local JUNK = { rgb(134, 86, 58), rgb(66, 116, 122), rgb(180, 48, 40), rgb(52, 98, 160) }
local TOWER_GAP = 12 -- da borda da pista até o meio da torre
local TOWER_FALL = 1.3
local BALE_FALL = 0.55
local BLINK = 0.25
local FREE_CHECK, FREE_TRIES = 0.25, 40

local EventDirector = {}

local block, paint = WorldParts.block, WorldParts.paint
local random = Random.new()

-- Torna o destroço sólido só quando não há veículo dentro dele: se não, a física jogaria o carro longe.
local function solidify(run: Run, part: BasePart)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace:FindFirstChild("TestVehicles") :: Instance }
	for _ = 1, FREE_TRIES do
		if run.IsOver or #workspace:GetPartBoundsInBox(part.CFrame, part.Size, params) == 0 then
			break
		end
		task.wait(FREE_CHECK)
	end
	part.CanCollide = true
end

-- Leva a peça de um lugar a outro, cada vez mais rápido. move recebe de 0 a 1.
local function animate(run: Run, seconds: number, move: (share: number) -> ())
	local startedAt = os.clock()
	while not run.IsOver do
		local share = math.min(1, (os.clock() - startedAt) / seconds)
		move(share * share)
		if share >= 1 then
			return
		end
		RunService.Heartbeat:Wait()
	end
end

-- A torre de sucata ao lado da pista. Ela já está lá desde a largada, em todos os lugares possíveis.
local function buildTower(frame: CFrame, side: number, halfWidth: number, parent: Instance): { Part }
	local config = CONFIG.Tower
	local foot = frame * CFrame.new(side * (halfWidth + TOWER_GAP), 0, 0)
	local parts = {}
	local bales = 7
	local height = config.Height / bales
	for index = 1, bales do
		local bale = block("EventTower", Vector3.new(config.Side, height, config.Side), foot * CFrame.new(0, (index - 0.5) * height, 0), JUNK[index % #JUNK + 1], Enum.Material.CorrodedMetal, parent)
		CollectionService:AddTag(bale, "ReplayProp")
		table.insert(parts, bale)
	end
	return parts
end

local function mark(run: Run, zone: Zone): { Part }
	local width, length = run.Course.Width, CONFIG.ZoneLength
	local marks = {}
	for index = -2, 2 do
		local stripe = paint("EventZone", Vector3.new(width, 0.1, 8), zone.Frame * CFrame.new(0, 0.04, index * length / 4), RED, run.Folder)
		stripe.Material = Enum.Material.Neon
		table.insert(marks, stripe)
	end
	-- Colunas de luz, para ver de longe.
	for _, side in { -1, 1 } do
		for _, ahead in { -1, 1 } do
			local beam = block("EventZone", Vector3.new(3, 160, 3), zone.Frame * CFrame.new(side * (width / 2 + 3), 80, ahead * length / 2), RED, Enum.Material.Neon, run.Folder)
			beam.CanCollide, beam.CanQuery, beam.CanTouch, beam.CastShadow = false, false, false, false
			beam.Transparency = 0.4
			table.insert(marks, beam)
		end
	end
	return marks
end

local function announce(run: Run, kind: string, seconds: number)
	run.Board:SetAttribute("EventKind", kind)
	run.Board:SetAttribute("EventAt", workspace:GetServerTimeNow() + seconds)
	-- Muda por último: é o que avisa a tela.
	run.Board:SetAttribute("EventCount", ((run.Board:GetAttribute("EventCount") :: number?) or 0) + 1)
end

local acts: { [string]: (run: Run, zone: Zone) -> () } = {
	-- A torre tomba para dentro da pista e fica lá, atravessada em metade da largura.
	Tower = function(run, zone)
		local config = CONFIG.Tower
		local half = run.Course.Width / 2
		-- O pé da torre, do lado da pista: é em volta dele que ela gira.
		local hinge = zone.Frame * CFrame.new(zone.Side * (half + TOWER_GAP - config.Side / 2), 0, 0)
		local offsets = {}
		for index, part in zone.Tower do
			offsets[index] = hinge:ToObjectSpace(part.CFrame)
			part.CanCollide = false
		end
		animate(run, TOWER_FALL, function(share)
			local turned = hinge * CFrame.Angles(0, 0, zone.Side * share * math.rad(90))
			for index, part in zone.Tower do
				part.CFrame = turned * offsets[index]
			end
		end)
		if run.IsOver then
			return
		end
		local size = Vector3.new(config.Height, 18, config.Side + 6)
		local center = hinge * CFrame.new(-zone.Side * config.Height / 2, 0, 0)
		EffectNet.slam({ Position = center.Position, Size = size })
		DamageService.crush(center * CFrame.new(0, size.Y / 2, 0), size, config.Power)
		for _, part in zone.Tower do
			task.spawn(solidify, run, part)
		end
	end,
	-- Explosões em ziguezague pela pista.
	Blast = function(run, zone)
		local config = CONFIG.Blast
		local wide = run.Course.Width / BASE_WIDTH
		local count = math.floor(config.Count * math.min(wide, MAX_SCALE))
		for index = 1, count do
			if run.IsOver then
				return
			end
			local side = (if index % 2 == 0 then 1 else -1) * random:NextNumber(15, 65) * wide
			local ahead = (index / count - 0.5) * CONFIG.ZoneLength
			DamageService.explode((zone.Frame * CFrame.new(side, 4, -ahead)).Position, config.Blast :: PartCatalog.Blast)
			-- Mais explosões, no mesmo tempo.
			task.wait(config.Every * config.Count / count)
		end
	end,
	-- Fardos que caem do céu. Os de um lado ficam; os do outro se desfazem, para sobrar passagem.
	Fall = function(run, zone)
		local config = CONFIG.Fall
		local wide = run.Course.Width / BASE_WIDTH
		local scale = math.min(wide, MAX_SCALE)
		for index = 1, math.floor(config.Bales * scale) do
			if run.IsOver then
				return
			end
			local stays = index % 2 == 0
			local side = (if stays then 1 else -1) * zone.Side * random:NextNumber(20, 80) * wide
			local ahead = random:NextNumber(-0.5, 0.5) * CONFIG.ZoneLength
			local ground = zone.Frame * CFrame.new(side, 0, ahead) * CFrame.Angles(0, random:NextNumber(0, 3), 0)
			task.spawn(function()
				local size = Vector3.one * config.Size
				local shadow = paint("EventShadow", Vector3.new(size.X + 4, 0.1, size.Z + 4), ground * CFrame.new(0, 0.1, 0), BLACK, run.Folder)
				shadow.Transparency = 0.3
				local down = ground * CFrame.new(0, size.Y / 2, 0)
				local up = down * CFrame.new(0, config.Height, 0)
				local bale = block("EventBale", size, up, JUNK[random:NextInteger(1, #JUNK)], Enum.Material.CorrodedMetal, run.Folder)
				bale.CanCollide = false
				CollectionService:AddTag(bale, "ReplayProp")
				task.wait(0.9)
				animate(run, BALE_FALL, function(share)
					bale.CFrame = up:Lerp(down, share)
				end)
				shadow:Destroy()
				if run.IsOver then
					return
				end
				EffectNet.slam({ Position = ground.Position, Size = size })
				DamageService.crush(down, size + Vector3.new(4, 4, 4), config.Power)
				if stays then
					solidify(run, bale)
				else
					task.wait(1.5)
					bale:Destroy()
				end
			end)
			task.wait(0.35 / scale)
		end
	end,
	-- Raro: chovem patos de borracha em volta de cada um. Atrapalham mais do que machucam.
	Ducks = function(run)
		local config = CONFIG.Ducks
		local entry = assert(PartCatalog.get("RubberDuck"))
		local endsAt = os.clock() + config.Seconds
		while os.clock() < endsAt and not run.IsOver do
			local cores = run.getCores()
			for _, core in cores do
				local ahead = core.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * 1.2
				local place = core.Position + ahead + Vector3.new(random:NextNumber(-35, 35), config.Height, random:NextNumber(-35, 35))
				local duck = PieceFactory.create(entry)
				duck.CFrame = CFrame.new(place) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
				duck.Anchored = false
				CollectionService:AddTag(duck, "ReplayProp")
				duck.Parent = run.Folder
				task.delay(config.Life, duck.Destroy, duck)
			end
			-- Com mais gente, cada um recebe menos, para o total não pesar.
			task.wait(math.max(config.Every, #cores * config.Life / config.MaxAlive))
		end
	end,
}

local function perform(run: Run, kind: string)
	local zone = run.Zones[random:NextInteger(1, #run.Zones)]
	announce(run, kind, CONFIG.WarningSeconds)
	local marks = if kind == RARE then {} else mark(run, zone)
	local actsAt = os.clock() + CONFIG.WarningSeconds
	local isLit = true
	while os.clock() < actsAt and not run.IsOver do
		task.wait(BLINK)
		isLit = not isLit
		for _, part in marks do
			part.Transparency = if isLit then 0.4 else 0.85
		end
	end
	for _, part in marks do
		part:Destroy()
	end
	if not run.IsOver then
		acts[kind](run, zone)
	end
end

-- Prepara os eventos de uma corrida. getCores devolve os bancos de quem ainda está correndo.
-- forced, só para testes: o evento que vai acontecer logo depois da largada, ou "None".
function EventDirector.new(course: Courses.Course, board: Instance, getCores: () -> { BasePart }, forced: string?): EventDirector
	local folder = Instance.new("Folder")
	folder.Name = "RaceEvents"
	folder.Parent = workspace
	local run: Run = { Course = course, Board = board, Folder = folder, Zones = {}, IsOver = false, getCores = getCores }
	for index, distance in course.Zones do
		local side = if index % 2 == 0 then 1 else -1
		local frame = course.frameAt(distance)
		run.Zones[index] = { Frame = frame, Side = side, Tower = if table.find(course.Events, "Tower") then buildTower(frame, side, course.Width / 2, folder) else {} }
	end
	board:SetAttribute("EventKind", nil)

	local function play()
		if #run.Zones == 0 or forced == "None" then
			return
		end
		task.wait(if forced then 2 else random:NextNumber(course.EventSeconds.First, course.EventSeconds.Last) - CONFIG.WarningSeconds)
		if run.IsOver then
			return
		end
		perform(run, forced or course.Events[random:NextInteger(1, #course.Events)])
		if forced or random:NextNumber() > CONFIG.RareChance then
			return
		end
		task.wait(CONFIG.RareAfter)
		if not run.IsOver then
			perform(run, RARE)
		end
	end
	return {
		start = function()
			task.spawn(play)
		end,
		-- A corrida acabou: nada mais acontece, mas o que caiu fica no lugar.
		stop = function()
			run.IsOver = true
		end,
		clear = function()
			run.IsOver = true
			folder:Destroy()
		end,
	}
end

return EventDirector
