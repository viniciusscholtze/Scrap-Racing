-- Dá uma vaga da oficina a cada jogador e a libera quando ele sai.
local Players = game:GetService("Players")

export type Plot = { Model: Model, Origin: CFrame, Pieces: Folder, Connections: Folder, Index: number }

local PlotService = {}

local plots: { Plot } = {}
local ownerByIndex: { [number]: Player } = {}
local plotByPlayer: { [Player]: Plot } = {}
local releaseCallbacks: { (Player, Plot) -> () } = {}

local function assign(player: Player)
	if plotByPlayer[player] then
		return
	end
	for index, plot in plots do
		if not ownerByIndex[index] then
			ownerByIndex[index] = player
			plotByPlayer[player] = plot
			plot.Model:SetAttribute("OwnerUserId", player.UserId)
			-- Shift é usado para o zoom durante a construção; a trava de Shift do Roblox atrapalharia.
			player.DevEnableMouseLock = false
			player.RespawnLocation = plot.Model:FindFirstChild("Spawn") :: SpawnLocation
			return
		end
	end
	warn(`[PlotService] sem vaga para {player.UserId}`)
end

local function release(player: Player)
	local plot = plotByPlayer[player]
	if not plot then
		return
	end
	for _, callback in releaseCallbacks do
		callback(player, plot)
	end
	plotByPlayer[player] = nil
	ownerByIndex[plot.Index] = nil
	plot.Model:SetAttribute("OwnerUserId", nil)
end

function PlotService.get(player: Player): Plot?
	return plotByPlayer[player]
end

-- A função é chamada antes de a vaga ser liberada, para cada sistema limpar o que é seu.
function PlotService.onRelease(callback: (Player, Plot) -> ())
	table.insert(releaseCallbacks, callback)
end

function PlotService.start(models: { Model })
	for index, model in models do
		local floor = model.PrimaryPart :: BasePart
		plots[index] = {
			Model = model,
			-- Centro da superfície do chão.
			Origin = floor.CFrame * CFrame.new(0, floor.Size.Y / 2, 0),
			Pieces = model:FindFirstChild("Pieces") :: Folder,
			Connections = model:FindFirstChild("Connections") :: Folder,
			Index = index,
		}
	end
	Players.PlayerAdded:Connect(assign)
	Players.PlayerRemoving:Connect(release)
	for _, player in Players:GetPlayers() do
		assign(player)
	end
end

return PlotService
