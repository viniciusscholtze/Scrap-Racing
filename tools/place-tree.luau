--[[
	Monta os scripts de src em um lugar do Roblox, com as mesmas regras de nomes da
	Sincronização de Script do Studio (name.luau, name.server.luau, name.local.luau, pastas).
]]
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local PlaceTree = {}

-- Pasta no disco -> pasta no Studio. São as três pastas ligadas à Sincronização de Script.
PlaceTree.Roots = {
	{ Disk = "src/shared", Service = "ReplicatedStorage", Name = "Shared" },
	{ Disk = "src/server", Service = "ServerScriptService", Name = "Server" },
	{ Disk = "src/client", Service = "StarterPlayer", Container = "StarterPlayerScripts", Name = "Client" },
}

function PlaceTree.addScript(path, fileName, parent)
	local name, kind = string.match(fileName, "^(.-)%.(%a+)%.luau$")
	local className = "ModuleScript"
	if kind == "server" then
		className = "Script"
	elseif kind == "local" then
		className = "LocalScript"
	else
		assert(kind == nil, `sufixo não previsto: {fileName}`)
		name = string.match(fileName, "^(.-)%.luau$")
	end
	local created = roblox.Instance.new(className)
	created.Name = name
	created.Source = fs.readFile(path)
	if kind == "server" then
		created.RunContext = roblox.Enum.RunContext.Server
	end
	created.Parent = parent
	return { name = name, className = className, filePaths = { path } }
end

local function addFolder(path, name, parent)
	local folder = roblox.Instance.new("Folder")
	folder.Name = name
	local children = {}
	for _, item in fs.readDir(path) do
		local itemPath = `{path}/{item}`
		if fs.isDir(itemPath) then
			table.insert(children, addFolder(itemPath, item, folder))
		elseif string.match(item, "%.luau$") then
			table.insert(children, PlaceTree.addScript(itemPath, item, folder))
		end
	end
	folder.Parent = parent
	return { name = name, className = "Folder", children = children }
end

-- Devolve o lugar e o mapa de arquivos usado pelo verificador de tipos.
function PlaceTree.build()
	local game = roblox.Instance.new("DataModel")
	local services = {}
	for _, root in PlaceTree.Roots do
		local service = game:GetService(root.Service)
		local parent = service
		if root.Container then
			parent = roblox.Instance.new(root.Container)
			parent.Name = root.Container
			parent.Parent = service
		end
		local node = addFolder(root.Disk, root.Name, parent)
		if root.Container then
			node = { name = root.Container, className = root.Container, children = { node } }
		end
		table.insert(services, { name = root.Service, className = root.Service, children = { node } })
	end

	local workspace = game:GetService("Workspace")
	-- A oficina é pequena; o streaming será configurado junto com os mapas (Fase 7).
	workspace.StreamingEnabled = false
	local lighting = game:GetService("Lighting")
	-- Sem isto o arquivo conta como iluminação antiga, e o Studio abre um aviso por cima do jogo.
	lighting.Technology = roblox.Enum.Technology.Voxel
	lighting.ClockTime = 14
	lighting.Brightness = 3.13
	lighting.Ambient = roblox.Color3.fromRGB(110, 110, 115)
	return game, { name = "ScrapRacing", className = "DataModel", children = services }
end

return PlaceTree
