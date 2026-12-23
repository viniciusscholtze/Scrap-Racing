-- Roda src/server/Tests/UnitTests.luau fora do Studio. Uso: lune run tests/unit
local process = require("@lune/process")
local Loader = require("./loader")

local _, failed = Loader.load("src/server/Tests/UnitTests.luau").run()
process.exit(if failed > 0 then 1 else 0)
