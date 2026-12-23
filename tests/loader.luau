-- Carrega os módulos puros de src fora do Studio.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")

local load

-- Imita o Explorer: script.Parent.X e game...X viram caminhos no disco.
local function node(path)
	return setmetatable({}, {
		__index = function(_, name)
			if name == "Path" then
				return `{path}.luau`
			elseif name == "Parent" then
				return node(string.match(path, "^(.*)/[^/]+$"))
			end
			return node(`{path}/{name}`)
		end,
	})
end

local fakeGame = {
	GetService = function(_, name)
		assert(name == "ReplicatedStorage", `módulo puro não deveria usar {name}`)
		return { Shared = node("src/shared") }
	end,
}

local cache = {}
function load(path)
	if cache[path] == nil then
		cache[path] = luau.load(fs.readFile(path), {
			debugName = path,
			environment = {
				game = fakeGame,
				script = node((string.gsub(path, "%.luau$", ""))),
				require = function(target)
					return load(target.Path)
				end,
				Vector2 = roblox.Vector2,
				Vector3 = roblox.Vector3,
				CFrame = roblox.CFrame,
				Color3 = roblox.Color3,
				Enum = roblox.Enum,
				typeof = roblox.typeof or typeof,
				warn = print,
			},
		})()
	end
	return cache[path]
end

return { load = load }
