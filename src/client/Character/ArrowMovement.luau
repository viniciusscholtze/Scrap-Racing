--[[
	No padrão do Roblox, as setas esquerda e direita giram a câmera. Aqui elas andam para os
	lados, como A e D. Assim a câmera é só do mouse: botão direito gira, roda aproxima.
	WASD e as setas para cima e para baixo já andam pelo controle padrão.
]]
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local ACTION = "ArrowMovement"
-- Acima do controle padrão da câmera, para ele não receber estas teclas.
local PRIORITY = Enum.ContextActionPriority.High.Value + 100

local ArrowMovement = {}

local held = { [Enum.KeyCode.Left] = false, [Enum.KeyCode.Right] = false }

local function onArrow(_: string, state: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	held[input.KeyCode] = state == Enum.UserInputState.Begin
	return Enum.ContextActionResult.Sink
end

function ArrowMovement.start()
	local player = Players.LocalPlayer
	local playerModule = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")
	local controls = (require :: any)(playerModule):GetControls()

	ContextActionService:BindActionAtPriority(ACTION, onArrow, false, PRIORITY, Enum.KeyCode.Left, Enum.KeyCode.Right)
	-- Logo depois do controle padrão, que define o movimento a cada quadro.
	RunService:BindToRenderStep(ACTION, Enum.RenderPriority.Input.Value + 1, function()
		local sideways = (if held[Enum.KeyCode.Right] then 1 else 0) - (if held[Enum.KeyCode.Left] then 1 else 0)
		if sideways ~= 0 then
			player:Move(controls:GetMoveVector() + Vector3.new(sideways, 0, 0), true)
		end
	end)
end

return ArrowMovement
