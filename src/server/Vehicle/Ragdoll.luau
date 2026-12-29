--[[
	Deixa o personagem mole por um tempo: cada junta animada dá lugar a uma articulação solta. O aparelho
	do jogador recebe o empurrão por EffectNet, porque é ele que simula o próprio personagem.
]]
local Players = game:GetService("Players")

local VehicleConfig = require(game:GetService("ReplicatedStorage").Shared.Config.VehicleConfig)
local EffectNet = require(script.Parent.Parent.Net.EffectNet)

local ROOT = "HumanoidRootPart"
local LIMIT = 70 -- graus que cada articulação dobra

local Ragdoll = {}

local limp: { [Model]: boolean } = {}

local function loosen(character: Model): () -> ()
	local created: { Instance } = {}
	local disabled: { any } = {}
	for _, joint in character:GetDescendants() do
		if joint:IsA("AnimationConstraint") then
			-- Personagens novos já têm a articulação solta por baixo da animação.
			local a, b = joint.Attachment0, joint.Attachment1
			if joint.Enabled and a and b and a.Parent and a.Parent.Name ~= ROOT and b.Parent and b.Parent.Name ~= ROOT then
				joint.Enabled = false
				table.insert(disabled, joint)
			end
		elseif joint:IsA("Motor6D") then
			local part0, part1 = joint.Part0, joint.Part1
			if not joint.Enabled or not part0 or not part1 or part0.Name == ROOT or part1.Name == ROOT then
				continue
			end
			local a, b = Instance.new("Attachment"), Instance.new("Attachment")
			a.CFrame, b.CFrame = joint.C0, joint.C1
			a.Parent, b.Parent = part0, part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Attachment0, socket.Attachment1 = a, b
			socket.LimitsEnabled = true
			socket.UpperAngle = LIMIT
			socket.Parent = part1
			joint.Enabled = false
			table.insert(disabled, joint)
			table.insert(created, a)
			table.insert(created, b)
			table.insert(created, socket)
		end
	end
	return function()
		for _, joint in disabled do
			joint.Enabled = true
		end
		for _, item in created do
			item:Destroy()
		end
	end
end

function Ragdoll.isLimp(character: Model): boolean
	return limp[character] == true
end

-- Joga o piloto para fora do veículo. carried é a velocidade em que o veículo estava.
function Ragdoll.eject(humanoid: Humanoid, carried: Vector3)
	local character = humanoid.Parent
	if not character or not character:IsA("Model") or humanoid.Health <= 0 or limp[character] then
		return
	end
	local player = Players:GetPlayerFromCharacter(character)
	if not player then
		return
	end
	local config = VehicleConfig.Eject
	limp[character] = true
	humanoid.RequiresNeck = false -- sem o pescoço animado, o personagem morreria
	humanoid.Sit = false
	local restore = loosen(character)
	local flat = Vector3.new(carried.X, 0, carried.Z)
	if flat.Magnitude > config.MaxCarried then
		flat = flat.Unit * config.MaxCarried
	end
	EffectNet.eject({
		UserId = player.UserId,
		Velocity = flat + Vector3.new(0, config.Up, 0),
		Seconds = config.Seconds,
	})
	task.delay(config.Seconds, function()
		limp[character] = nil
		if character.Parent then
			restore()
			humanoid.RequiresNeck = true
		end
	end)
end

return Ragdoll
