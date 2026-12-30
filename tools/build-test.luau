-- Cria build/Teste.rbxl (o jogo mais os testes de tests/ingame) e build/sourcemap.json.
local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local PlaceTree = require("./place-tree")

fs.writeDir("build")
local game, sourcemap = PlaceTree.build()
fs.writeFile("build/sourcemap.json", serde.encode("json", sourcemap))

local client = game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts").Client
PlaceTree.addScript("tests/ingame/ClientTest.local.luau", "ClientTest.local.luau", client)
PlaceTree.addScript("tests/ingame/CameraTest.luau", "CameraTest.luau", client)
PlaceTree.addScript("tests/ingame/InputTest.luau", "InputTest.luau", client)
PlaceTree.addScript("tests/ingame/DriveTest.luau", "DriveTest.luau", client)
PlaceTree.addScript("tests/ingame/WaterTest.luau", "WaterTest.luau", client)
PlaceTree.addScript("tests/ingame/HillTest.luau", "HillTest.luau", client)
PlaceTree.addScript("tests/ingame/RaceTest.luau", "RaceTest.luau", client)
PlaceTree.addScript("tests/ingame/CartTest.luau", "CartTest.luau", client)
PlaceTree.addScript("tests/ingame/ScrapTest.luau", "ScrapTest.luau", client)
PlaceTree.addScript("tests/ingame/ScrapHillTest.luau", "ScrapHillTest.luau", client)
PlaceTree.addScript("tests/ingame/ScrapRaceTest.luau", "ScrapRaceTest.luau", client)
PlaceTree.addScript(
	"tests/ingame/ServerTest.server.luau",
	"ServerTest.server.luau",
	game:GetService("ServerScriptService").Server
)
fs.writeFile("build/Teste.rbxl", roblox.serializePlace(game))
print("criado: build/Teste.rbxl")
