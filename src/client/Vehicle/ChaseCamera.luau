--[[
	Faz a câmera acompanhar as curvas do veículo. Só soma o quanto o veículo virou; o ângulo
	escolhido com o botão direito do mouse continua valendo.
]]
local RunService = game:GetService("RunService")

local BINDING = "ChaseCamera"
-- Com o veículo quase na vertical, "para onde ele aponta" não faz sentido.
local MIN_FLAT = 0.3
-- Na descida: o quanto a câmera olha mais para baixo que o carrinho, e a rapidez com que o acompanha.
local SLOPE_TILT = math.rad(12)
local MAX_SLOPE = math.rad(62)
local SLOPE_SPEED = 4

local ChaseCamera = {}

local function heading(direction: Vector3): number?
	if Vector3.new(direction.X, 0, direction.Z).Magnitude < MIN_FLAT then
		return nil
	end
	return math.atan2(-direction.X, -direction.Z)
end

-- getForward devolve a direção da frente do veículo. Com isBehind, a câmera começa atrás dele, em vez
-- de ficar no ângulo em que estava. Com followsSlope, ela também se inclina com a ladeira: atrás de um
-- carrinho no alto do morro, uma câmera na horizontal ficaria dentro do chão.
function ChaseCamera.start(getForward: () -> Vector3, isBehind: boolean, followsSlope: boolean)
	local function slopeOf(): number
		return math.clamp(math.asin(math.clamp(getForward().Y, -1, 1)), -MAX_SLOPE, 0)
	end
	local lastSlope: number? = nil
	local last = heading(if isBehind then (workspace.CurrentCamera :: Camera).CFrame.LookVector else getForward())
	-- Antes da câmera padrão, que parte de onde a câmera está para aplicar o mouse e a distância.
	RunService:BindToRenderStep(BINDING, Enum.RenderPriority.Camera.Value - 1, function(dt: number)
		local now = heading(getForward())
		if now and last then
			local camera = workspace.CurrentCamera :: Camera
			local focus = CFrame.new(camera.Focus.Position)
			camera.CFrame = focus * CFrame.Angles(0, now - last, 0) * focus:Inverse() * camera.CFrame
		end
		last = now or last
		if followsSlope then
			local camera = workspace.CurrentCamera :: Camera
			local look = camera.CFrame.LookVector
			local change: number
			if lastSlope then
				-- Aos poucos, para as pancadas não sacudirem a imagem.
				change = (slopeOf() - lastSlope) * (1 - math.exp(-SLOPE_SPEED * dt))
				lastSlope += change
			else
				lastSlope = slopeOf()
				change = slopeOf() - SLOPE_TILT - math.asin(math.clamp(look.Y, -1, 1))
			end
			local focus = CFrame.new(camera.Focus.Position)
			local tilt = CFrame.fromAxisAngle(camera.CFrame.RightVector, change)
			camera.CFrame = focus * tilt * focus:Inverse() * camera.CFrame
		end
	end)
end

function ChaseCamera.stop()
	RunService:UnbindFromRenderStep(BINDING)
end

return ChaseCamera
