--[[
	Atende os pedidos dos carros salvos: listar, salvar, carregar e apagar. O cliente nunca manda um
	carro: o servidor guarda a construção que ele mesmo já conferiu.
]]
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)
local BuildProject = require(script.Parent.Parent.Build.BuildProject)
local BuildService = require(script.Parent.Parent.Build.BuildService)
local ReadyCars = require(script.Parent.Parent.Build.ReadyCars)
local ServerNet = require(script.Parent.Parent.Net.ServerNet)
local SaveProfile = require(script.Parent.SaveProfile)
local SavedCars = require(script.Parent.SavedCars)

local STORE_NAME = "SavedCars"
local RETRY_SECONDS = 1

local CarSaveService = {}

local source: SaveProfile.Source? = nil
local profiles: { [Player]: SaveProfile.SaveProfile } = {}

-- Um arquivo que nunca foi publicado não tem onde guardar.
local function openStore(): SaveProfile.Source?
	if game.GameId == 0 then
		return nil
	end
	local ok, store = pcall(function(): any
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if not ok then
		warn(`[CarSaveService] sem armazenamento: {store}`)
		return nil
	end
	return store
end

local function addPlayer(player: Player)
	-- No Studio, a recusa costuma ser falta de permissão: insistir só atrasaria o teste.
	local attempts = if RunService:IsStudio() then 1 else 3
	local profile = SaveProfile.open(source, player.UserId, attempts, RETRY_SECONDS)
	if player.Parent == Players then
		profiles[player] = profile
	end
end

-- Espera a leitura terminar. nil se o jogador saiu antes.
local function getProfile(player: Player): SaveProfile.SaveProfile?
	while not profiles[player] and player.Parent == Players do
		task.wait()
	end
	return profiles[player]
end

-- O que o jogador precisa para desenhar um carro na tela.
local function describe(id: string, project: BuildProject.Project): any
	local pieces = {}
	for index, piece in project.Pieces do
		pieces[index] = { Catalog = piece.Catalog, CFrame = BuildProject.cframe(piece) }
	end
	return { Id = id, Pieces = pieces }
end

local function list(profile: SaveProfile.SaveProfile): any
	local cars = {}
	for _, ready in ReadyCars do
		local view = describe(ready.Id, ready.Project)
		view.NameKey = ready.NameKey
		table.insert(cars, view)
	end
	for _, car in profile.cars.Cars do
		local view = describe(SavedCars.idOf(car), car.Project)
		view.Number = car.Number
		table.insert(cars, view)
	end
	return { Cars = cars, Count = #profile.cars.Cars, Max = BuildConfig.MaxSavedCars, IsKept = profile:isKept() }
end

local function saveCar(player: Player): (boolean, any)
	local profile = getProfile(player)
	local state = BuildService.getState(player)
	if not profile or not state then
		return false, "NoPlot"
	elseif state.pieceCount == 0 then
		return false, "NothingToSave"
	elseif not SavedCars.add(profile.cars, BuildProject.encode(state), BuildConfig.MaxSavedCars) then
		return false, "SavesFull"
	end
	profile:save()
	return true, list(profile)
end

local function deleteCar(player: Player, id: string): (boolean, any)
	local profile = getProfile(player)
	if not profile or not SavedCars.remove(profile.cars, id) then
		return false, "UnknownSave"
	end
	profile:save()
	return true, list(profile)
end

local function loadCar(player: Player, id: string): (boolean, any)
	for _, ready in ReadyCars do
		if ready.Id == id then
			return BuildService.load(player, ready.Project)
		end
	end
	local profile = getProfile(player)
	local car = if profile then SavedCars.find(profile.cars, id) else nil
	if not car then
		return false, "UnknownSave"
	end
	return BuildService.load(player, car.Project)
end

function CarSaveService.start()
	source = openStore()
	ServerNet.handle("ListCars", function(player)
		local profile = getProfile(player)
		if not profile then
			return false, "NoPlot"
		end
		return true, list(profile)
	end)
	ServerNet.handle("SaveCar", saveCar)
	ServerNet.handle("LoadCar", loadCar)
	ServerNet.handle("DeleteCar", deleteCar)
	Players.PlayerAdded:Connect(addPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(addPlayer, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if profile then
			profile:flush()
			profiles[player] = nil
		end
	end)
	game:BindToClose(function()
		for _, profile in table.clone(profiles) do
			profile:flush()
		end
	end)
end

return CarSaveService
