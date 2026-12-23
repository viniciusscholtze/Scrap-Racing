--[[
	Faz a câmera acompanhar as curvas do veículo. Só soma o quanto o veículo virou; o ângulo
	escolhido com o botão direito do mouse continua valendo.
]]
local RunService = game:GetService("RunService")

local BINDING = "ChaseCamera"
-- Com o veículo quase na vertical, "para onde ele aponta" não faz sentido.
local MIN_FLAT = 0.3

local ChaseCamera = {}

local function heading(direction: Vector3): number?
	if Vector3.new(direction.X, 0, direction.Z).Magnitude < MIN_FLAT then
		return nil
	end
	return math.atan2(-direction.X, -direction.Z)
end

-- getForward devolve a direção da frente do veículo. Com isBehind, a câmera começa atrás dele, em vez
-- de ficar no ângulo em que estava.
function ChaseCamera.start(getForward: () -> Vector3, isBehind: boolean)
	local last = heading(if isBehind then (workspace.CurrentCamera :: Camera).CFrame.LookVector else getForward())
	-- Antes da câmera padrão, que parte de onde a câmera está para aplicar o mouse e a distância.
	RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value - 1, function()
		local now = heading(getForward())
		if now and last then
			local camera = workspace.CurrentCamera :: Camera
			local focus = CFrame.new(camera.Focus.Position)
			camera.CFrame = focus * CFrame.Angles(0, now - last, 0) * focus:Inverse() * camera.CFrame
		end
		last = now or last
	end)
end

function ChaseCamera.stop()
	RunService:UnbindFromRenderStep(BINDING)
end

return ChaseCamera
