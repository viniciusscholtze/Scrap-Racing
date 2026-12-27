--[[
	Descobre o que o jogador está apontando na própria vaga.
	Com mouse, segue o cursor. No toque, guarda o último ponto tocado, para que girar a câmera
	não mude a peça de lugar.
]]
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BuildConfig = require(ReplicatedStorage.Shared.Config.BuildConfig)

export type Hit = { Position: Vector3, Normal: Vector3, Part: BasePart }

local Pointer = {}

local touchHit: Hit? = nil

function Pointer.isTouch(): boolean
	-- A segunda condição cobre computadores com tela sensível ao toque.
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or UserInputService:GetLastInputType() == Enum.UserInputType.Touch
end

local function cast(ray: Ray, plot: Model, ignored: { BasePart }): Hit?
	local targets: { Instance } = { plot:FindFirstChild("Floor") :: Instance }
	for _, piece in (plot:FindFirstChild("Pieces") :: Instance):GetChildren() do
		if not table.find(ignored, piece :: BasePart) then
			table.insert(targets, piece)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = targets
	local result = workspace:Raycast(ray.Origin, ray.Direction * BuildConfig.PointerDistance, params)
	if not result then
		return nil
	end
	return { Position = result.Position, Normal = result.Normal, Part = result.Instance :: BasePart }
end

-- screenPosition vem de TouchTapInWorld, que conta a partir do topo da tela, com a barra superior.
function Pointer.touch(screenPosition: Vector2, plot: Model, ignored: { BasePart }): Hit?
	local camera = workspace.CurrentCamera :: Camera
	touchHit = cast(camera:ViewportPointToRay(screenPosition.X, screenPosition.Y), plot, ignored)
	return touchHit
end

function Pointer.clearTouch()
	touchHit = nil
end

function Pointer.get(plot: Model, ignored: { BasePart }): Hit?
	if Pointer.isTouch() then
		return touchHit
	end
	local camera = workspace.CurrentCamera :: Camera
	local mouse = UserInputService:GetMouseLocation()
	return cast(camera:ViewportPointToRay(mouse.X, mouse.Y), plot, ignored)
end

return Pointer
