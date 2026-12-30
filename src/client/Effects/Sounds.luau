-- Toca efeitos sonoros no lugar em que as coisas acontecem. Usa só sons que vêm com o próprio Roblox.
local Debris = game:GetService("Debris")

local FILES = {
	explosion = "rbxasset://sounds/impact_explosion_03.mp3",
	thud = "rbxasset://sounds/action_jump_land.mp3",
	ouch = "rbxasset://sounds/ouch.ogg",
	alarm = "rbxasset://sounds/volume_slider.ogg",
}
local MAX_SECONDS = 12

local Sounds = {}

-- pitch: 1 é o normal; menor é mais grave e mais lento.
function Sounds.play(id: "explosion" | "thud" | "ouch" | "alarm", position: Vector3, volume: number, pitch: number)
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = position
	anchor.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = FILES[id]
	sound.Volume = volume
	sound.PlaybackSpeed = pitch
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 40
	sound.RollOffMaxDistance = 700
	sound.Parent = anchor
	sound:Play()
	Debris:AddItem(anchor, MAX_SECONDS)
end

return Sounds
