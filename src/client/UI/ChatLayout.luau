--[[
	No canto de cima, onde nasce, a janela do chat cobre o catálogo e bloqueia os cliques nele.
	Aqui ela vai para baixo e começa recolhida; o botão de chat da barra superior a abre.
]]
local StarterGui = game:GetService("StarterGui")
local TextChatService = game:GetService("TextChatService")

local WAIT_SECONDS = 10

local ChatLayout = {}

function ChatLayout.start()
	task.spawn(function()
		local window = TextChatService:WaitForChild("ChatWindowConfiguration", WAIT_SECONDS)
		if window and window:IsA("ChatWindowConfiguration") then
			window.VerticalAlignment = Enum.VerticalAlignment.Bottom
			window.HeightScale = 0.5
		else
			warn("[ChatLayout] configuração do chat não encontrada")
		end
	end)
	task.spawn(function()
		-- A interface do Roblox pode ainda não estar pronta nos primeiros instantes.
		local deadline = os.clock() + WAIT_SECONDS
		while os.clock() < deadline do
			local ok = pcall(function()
				StarterGui:SetCore("ChatActive", false)
			end)
			if ok then
				return
			end
			task.wait(0.2)
		end
	end)
end

return ChatLayout
