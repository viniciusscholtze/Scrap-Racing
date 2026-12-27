-- Encontra a vaga deste jogador na oficina.
local Players = game:GetService("Players")

local OwnPlot = {}

-- Espera até o servidor dar uma vaga ao jogador.
function OwnPlot.wait(): Model
	local player = Players.LocalPlayer
	local workshop = workspace:WaitForChild("Workshop")
	while true do
		for _, candidate in workshop:GetChildren() do
			if candidate:GetAttribute("OwnerUserId") == player.UserId then
				return candidate :: Model
			end
		end
		task.wait(0.2)
	end
end

return OwnPlot
