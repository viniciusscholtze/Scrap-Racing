--[[
	O roteiro do replay: em que instante da gravação a tela está, com que velocidade e de que câmera.
	Módulo puro. Os tempos são em segundos; Peak é o instante da batida ou explosão.
]]
export type Camera = "Side" | "Orbit" | "Low"
-- Trecho da gravação, contado a partir de Peak, tocado a uma velocidade.
type Segment = { From: number, To: number, Speed: number, Camera: Camera }
export type Moment = { Time: number, Speed: number, Camera: Camera, CameraTime: number }

local ReplayTimeline = {}

-- PROVISÓRIO: três vezes a mesma cena. Primeiro inteira, depois de perto e bem devagar, e por fim do chão.
ReplayTimeline.Segments = {
	{ From = -2.5, To = -0.25, Speed = 1, Camera = "Side" },
	{ From = -0.25, To = 1, Speed = 0.25, Camera = "Side" },
	{ From = 1, To = 3, Speed = 0.7, Camera = "Side" },
	{ From = -0.4, To = 1.2, Speed = 0.2, Camera = "Orbit" },
	{ From = -0.8, To = 1.8, Speed = 0.4, Camera = "Low" },
} :: { Segment }

-- Quanto antes e depois da batida é preciso gravar.
ReplayTimeline.Before = 2.5
ReplayTimeline.After = 3

function ReplayTimeline.duration(): number
	local total = 0
	for _, segment in ReplayTimeline.Segments do
		total += (segment.To - segment.From) / segment.Speed
	end
	return total
end

-- O que mostrar depois de elapsed segundos de replay, ou nil quando ele acabou.
function ReplayTimeline.at(elapsed: number): Moment?
	local left = elapsed
	local cameraTime = 0
	local lastCamera: Camera? = nil
	for _, segment in ReplayTimeline.Segments do
		if segment.Camera ~= lastCamera then
			lastCamera, cameraTime = segment.Camera, 0
		end
		local length = (segment.To - segment.From) / segment.Speed
		if left < length then
			return {
				Time = segment.From + left * segment.Speed,
				Speed = segment.Speed,
				Camera = segment.Camera,
				CameraTime = cameraTime + left,
			}
		end
		left -= length
		cameraTime += length
	end
	return nil
end

return ReplayTimeline
