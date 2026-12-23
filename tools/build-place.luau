--[[
	Cria place/ScrapRacing.rbxl, o arquivo que se abre no Studio pela primeira vez.
	Não substitui um arquivo existente, porque ele passa a guardar o seu trabalho do Studio.
	Uso: lune run tools/build-place [outro arquivo]
]]
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local PlaceTree = require("./place-tree")

local OUTPUT = process.args[1] or "place/ScrapRacing.rbxl"
if fs.isFile(OUTPUT) then
	error(`{OUTPUT} já existe. Apague ou renomeie o arquivo se quiser mesmo recomeçar.`)
end
fs.writeDir("place")
fs.writeFile(OUTPUT, roblox.serializePlace((PlaceTree.build())))
print(`criado: {OUTPUT}`)
