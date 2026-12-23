-- Ponto de partida do cliente.
local ArrowMovement = require(script.Parent.Character.ArrowMovement)
local BuildController = require(script.Parent.Build.BuildController)
local ChatLayout = require(script.Parent.UI.ChatLayout)
local DriveController = require(script.Parent.Vehicle.DriveController)
local MatchController = require(script.Parent.Match.MatchController)
local PieceVisuals = require(script.Parent.Build.PieceVisuals)
local VersionLabel = require(script.Parent.UI.VersionLabel)

-- Em paralelo: nenhum deles deve esperar pelo outro.
PieceVisuals.start()
task.spawn(ArrowMovement.start)
task.spawn(DriveController.start)
task.spawn(MatchController.start)
VersionLabel.start()
ChatLayout.start()
BuildController.start()
