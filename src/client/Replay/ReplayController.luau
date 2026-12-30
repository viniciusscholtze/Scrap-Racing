--[[
	Mostra o último clipe do Recorder em câmera lenta, de três câmeras e com a tela limpa, para gravar.
	É um teatro com cópias: o jogo de verdade continua por trás, escondido. Começa e termina com P ou
	pelo botão.
]]
local CollectionService = game:GetService("CollectionService")
local LocalizationService = game:GetService("LocalizationService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local ReplayTimeline = require(ReplicatedStorage.Shared.Replay.ReplayTimeline)
local Texts = require(ReplicatedStorage.Shared.Config.Texts)
local BlastVisuals = require(script.Parent.Parent.Effects.BlastVisuals)
local CameraShake = require(script.Parent.Parent.Effects.CameraShake)
local PieceFire = require(script.Parent.Parent.Effects.PieceFire)
local PieceVisuals = require(script.Parent.Parent.Build.PieceVisuals)
local ReplayUI = require(script.Parent.Parent.UI.ReplayUI)
local Recorder = require(script.Parent.Recorder)
local ReplayState = require(script.Parent.ReplayState)

local KEY = Enum.KeyCode.P
local BINDING = "Replay"
local HIDE_SECONDS = 0.5 -- de quanto em quanto tempo procura o que esconder
local FOCUS_SPEED = 20
local CLEAR_OF_BLAST = 1.8 -- distância mínima da câmera, em raios da maior explosão
local CORE_GUI = { Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Chat, Enum.CoreGuiType.Backpack, Enum.CoreGuiType.EmotesMenu, Enum.CoreGuiType.Health }

local ReplayController = {}

local player = Players.LocalPlayer
local translate = Texts.translator(LocalizationService.RobloxLocaleId)
local ui: ReplayUI.ReplayUI
local clip: Recorder.Clip? = nil
local stopCurrent: (() -> ())? = nil

local function isRacing(): boolean
	return player:GetAttribute("RaceStatus") == "Racing"
end

local function refresh()
	ui:setAvailable(clip ~= nil and not ReplayState.isPlaying and not isRacing(), not UserInputService.KeyboardEnabled)
end

-- Cópias paradas de tudo o que aparece no clipe. move põe cada uma no lugar, ou a esconde.
-- wear mostra o dano e o fogo da peça; só as do catálogo têm.
type Actor = { Move: (CFrame?) -> (), Wear: ((damage: number, isBurning: boolean, speed: number) -> ())? }

local function pieceActor(catalog: string, parent: Instance): Actor
	local model = PieceVisuals.createModel({ { Catalog = catalog, CFrame = CFrame.identity } })
	model.WorldPivot = CFrame.identity
	local shown, burning = 0, false
	return {
		Wear = function(damage: number, isBurning: boolean, speed: number)
			if damage ~= shown then
				shown = damage
				PieceVisuals.batter(model, catalog, damage)
			end
			local body = model:FindFirstChildWhichIsA("BasePart")
			if isBurning ~= burning and body then
				burning = isBurning
				if isBurning then
					PieceFire.light(body, model:GetExtentsSize().Magnitude, speed)
				else
					PieceFire.putOut(body)
				end
			end
		end,
		Move = function(cframe: CFrame?)
			if cframe then
				model:PivotTo(cframe)
				model.Parent = parent
			else
				model.Parent = nil
			end
		end,
	}
end

local function partActor(copy: BasePart, parent: Instance): Actor
	copy:RemoveTag("ReplayProp")
	copy.LocalTransparencyModifier = 0
	copy.Anchored = true
	copy.CanCollide, copy.CanTouch, copy.CanQuery = false, false, false
	return {
		Move = function(cframe: CFrame?)
			if cframe then
				copy.CFrame = cframe
				copy.Parent = parent
			else
				copy.Parent = nil
			end
		end,
	}
end

-- Copia o personagem inteiro, e não parte por parte: roupa e rosto dependem do Humanoid.
local function addCharacter(character: Model, actors: { [BasePart]: Actor }, parent: Instance)
	local wasArchivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = wasArchivable
	if not copy then
		return
	end
	local humanoid = copy:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.RequiresNeck = false
		humanoid.BreakJointsOnDeath = false
		humanoid.EvaluateStateMachine = false
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("BasePart") then
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			-- Só as partes do corpo são movidas quadro a quadro; os acessórios vão soldados nelas.
			item.Anchored = item.Parent == copy
			item.LocalTransparencyModifier = 0
		elseif item:IsA("Motor6D") or item:IsA("Constraint") or item:IsA("BaseScript") then
			if not item:IsA("RigidConstraint") then
				item:Destroy()
			end
		end
	end
	copy.Parent = parent
	for _, part in character:GetChildren() do
		local double = if part:IsA("BasePart") then copy:FindFirstChild(part.Name) else nil
		if part:IsA("BasePart") and double and double:IsA("BasePart") then
			actors[part] = {
				Move = function(cframe: CFrame?)
					if cframe then
						double.CFrame = cframe
					end
				end,
			}
		end
	end
end

local function buildActors(source: Recorder.Clip, parent: Instance): { [BasePart]: Actor }
	local actors: { [BasePart]: Actor } = {}
	local characters: { [Model]: boolean } = {}
	for _, frame in source.Frames do
		for part in frame.Poses do
			if actors[part] then
				continue
			end
			local character = part.Parent
			if source.Catalogs[part] then
				actors[part] = pieceActor(source.Catalogs[part], parent)
			elseif source.Copies[part] then
				actors[part] = partActor(source.Copies[part]:Clone(), parent)
			elseif character and character:IsA("Model") and character:FindFirstChildOfClass("Humanoid") and not characters[character] then
				characters[character] = true
				addCharacter(character, actors, parent)
			end
		end
	end
	return actors
end

-- Esconde o jogo de verdade enquanto o teatro está no ar. Devolve como mostrar tudo de volta.
local function hideLive(): (() -> (), () -> ())
	local hidden: { [BasePart]: boolean } = {}
	local paused: { [any]: boolean } = {}
	local roots: { Instance } = {}
	local function search()
		roots = CollectionService:GetTagged("ReplayProp")
		local vehicles = workspace:FindFirstChild("TestVehicles")
		if vehicles then
			table.insert(roots, vehicles)
		end
		for _, other in Players:GetPlayers() do
			if other.Character then
				table.insert(roots, other.Character)
			end
		end
		for _, root in roots do
			local items = root:GetDescendants()
			table.insert(items, root)
			for _, item in items do
				if item:IsA("BasePart") then
					hidden[item] = true
				elseif (item:IsA("Fire") or item:IsA("Smoke") or item:IsA("Light")) and item.Enabled then
					item.Enabled = false
					paused[item] = true
				end
			end
		end
	end
	local nextSearch = 0
	local function update()
		if os.clock() >= nextSearch then
			nextSearch = os.clock() + HIDE_SECONDS
			search()
		end
		for part in hidden do
			part.LocalTransparencyModifier = 1
		end
	end
	return update, function()
		for part in hidden do
			part.LocalTransparencyModifier = 0
		end
		for item in paused do
			item.Enabled = true
		end
	end
end

-- Tira toda a interface da tela. Guardar as telas em outro lugar, em vez de desligá-las, deixa cada
-- controlador continuar ligando e desligando a sua sem saber do replay.
local function hideInterface(): () -> ()
	local store = Instance.new("Folder")
	local moved = {}
	for _, screen in (player :: any).PlayerGui:GetChildren() do
		if screen:IsA("ScreenGui") and not screen.ResetOnSpawn and screen.Name ~= "ReplayUI" and screen.Name ~= "TouchGui" then
			screen.Parent = store
			table.insert(moved, screen)
		end
	end
	local enabled = {}
	for _, kind in CORE_GUI do
		enabled[kind] = StarterGui:GetCoreGuiEnabled(kind)
		StarterGui:SetCoreGuiEnabled(kind, false)
	end
	return function()
		for _, screen in moved do
			screen.Parent = (player :: any).PlayerGui
		end
		for kind, wasEnabled in enabled do
			StarterGui:SetCoreGuiEnabled(kind, wasEnabled)
		end
		store:Destroy()
	end
end

-- Põe as cópias onde estavam naquele instante, entre dois quadros gravados.
local function pose(source: Recorder.Clip, actors: { [BasePart]: Actor }, moment: ReplayTimeline.Moment): Vector3
	local time, speed = source.Peak + moment.Time, moment.Speed
	local frames = source.Frames
	local index = 1
	while frames[index + 1] and frames[index + 1].Time <= time do
		index += 1
	end
	local now, after = frames[index], frames[index + 1] or frames[index]
	local alpha = if after.Time > now.Time then math.clamp((time - now.Time) / (after.Time - now.Time), 0, 1) else 0
	for part, actor in actors do
		local from = now.Poses[part]
		local to = after.Poses[part]
		if from and actor.Wear then
			actor.Wear(now.Damage[part] or 0, now.Fires[part] == true, speed)
		end
		actor.Move(if from and to then from:Lerp(to, alpha) else from)
	end
	-- A primeira câmera segue o piloto; as outras duas ficam com o que sobrou do veículo.
	if moment.Camera ~= "Side" then
		return now.Wreck:Lerp(after.Wreck, alpha)
	end
	return now.Focus:Lerp(after.Focus, alpha)
end

local function cameraOffset(moment: ReplayTimeline.Moment, heading: number): Vector3
	local turn = CFrame.Angles(0, heading, 0)
	if moment.Camera == "Side" then
		return turn * Vector3.new(22, 9, 8 - moment.CameraTime * 1.5)
	elseif moment.Camera == "Orbit" then
		return CFrame.Angles(0, heading + 0.6 + moment.CameraTime * 0.28, 0) * Vector3.new(0, 6, 17)
	end
	return turn * Vector3.new(-11, 1.5, -24)
end

-- Se há parede no meio, chega mais perto. Os objetos escondidos não contam.
local function clearView(focus: Vector3, offset: Vector3): Vector3
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignored: { Instance } = CollectionService:GetTagged("ReplayProp")
	for _, name in { "TestVehicles", "ReplayStage", "Effects" } do
		local item = workspace:FindFirstChild(name)
		if item then
			table.insert(ignored, item)
		end
	end
	for _, other in Players:GetPlayers() do
		if other.Character then
			table.insert(ignored, other.Character)
		end
	end
	params.FilterDescendantsInstances = ignored
	local hit = workspace:Raycast(focus, offset, params)
	return if hit then hit.Position - offset.Unit * 1.5 else focus + offset
end

-- A maior explosão do clipe. A câmera fica fora dela, para a bola de fogo não tapar a tela.
local function largestBlast(source: Recorder.Clip): number
	local radius = 0
	for _, event in source.Events do
		if event.Kind == "Explosion" then
			radius = math.max(radius, event.Data.Blast.Radius)
		end
	end
	return radius
end

local function headingOf(source: Recorder.Clip): number
	-- Para onde o veículo ia logo antes da batida; a câmera se arruma por isso.
	local first, last = source.Frames[1].Focus, source.Frames[1].Focus
	for _, frame in source.Frames do
		if frame.Time <= source.Peak then
			last = frame.Focus
		end
	end
	local way = last - first
	return if Vector3.new(way.X, 0, way.Z).Magnitude > 1 then math.atan2(-way.X, -way.Z) else 0
end

local function play(source: Recorder.Clip)
	ReplayState.isPlaying = true
	refresh()
	local stage = Instance.new("Folder")
	stage.Name = "ReplayStage"
	stage.Parent = workspace
	local camera = workspace.CurrentCamera :: Camera
	local oldType, oldFrame = camera.CameraType, camera.CFrame
	local actors = buildActors(source, stage)
	local updateHidden, showLive = hideLive()
	local showInterface = hideInterface()
	local heading = headingOf(source)
	local nearest = largestBlast(source) * CLEAR_OF_BLAST
	camera.CameraType = Enum.CameraType.Scriptable
	ui:showHint(translate(if UserInputService.KeyboardEnabled then "replay.hint" else "replay.hintTouch"))

	-- Uma batida logo depois da largada tem menos cena antes dela: o replay começa onde a gravação começa.
	local elapsed = math.max(0, source.Frames[1].Time - source.Peak + ReplayTimeline.Before)
	local lastTime = -math.huge
	local lastCamera: string? = nil
	local focus = source.Frames[1].Focus

	local function stop()
		RunService:UnbindFromRenderStep(BINDING)
		stopCurrent = nil
		stage:Destroy()
		showLive()
		showInterface()
		camera.CameraType = oldType
		camera.CFrame = oldFrame
		ReplayState.isPlaying = false
		ui:hideHint()
		refresh()
	end
	stopCurrent = stop

	RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value + 10, function(dt)
		elapsed += dt
		local moment = ReplayTimeline.at(elapsed)
		if not moment then
			stop()
			return
		end
		local time = source.Peak + moment.Time
		updateHidden()
		local target = pose(source, actors, moment)
		if moment.Camera ~= lastCamera then
			lastCamera = moment.Camera
			BlastVisuals.clear()
			focus, lastTime = target, time -- corte seco para a outra câmera
		end
		for _, event in source.Events do
			if event.Time > lastTime and event.Time <= time then
				if event.Kind == "Explosion" then
					BlastVisuals.explode(event.Data, moment.Speed)
					CameraShake.add(0.7)
				elseif event.Kind == "Crash" then
					BlastVisuals.crash(event.Data, moment.Speed)
				end
			end
		end
		lastTime = time
		focus = focus:Lerp(target, 1 - math.exp(-FOCUS_SPEED * dt))
		local offset = cameraOffset(moment, heading)
		offset *= math.max(1, nearest / offset.Magnitude)
		local from = clearView(focus + Vector3.new(0, 2, 0), offset) + CameraShake.offset() * 0.4
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = CFrame.lookAt(from, focus + Vector3.new(0, 1, 0))
		camera.Focus = CFrame.new(focus)
	end)
end

local function toggle()
	if stopCurrent then
		stopCurrent()
	elseif clip and not isRacing() then
		play(clip)
	end
end

function ReplayController.start()
	ui = ReplayUI.new(translate("replay.watch"), KEY.Name, toggle)
	Recorder.start()
	Recorder.onClip(function(newClip: Recorder.Clip)
		clip = newClip
		refresh()
	end)
	player:GetAttributeChangedSignal("RaceStatus"):Connect(function()
		-- A largada não espera ninguém terminar de assistir.
		if isRacing() and stopCurrent then
			stopCurrent()
		end
		refresh()
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == KEY and not processed and not UserInputService:GetFocusedTextBox() then
			toggle()
		elseif stopCurrent and input.UserInputType == Enum.UserInputType.Touch then
			toggle()
		end
	end)
end

return ReplayController
