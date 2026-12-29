-- O que o servidor conta aos aparelhos sobre a destruição (EffectNet envia, EffectsController recebe).
local PartCatalog = require(script.Parent.Parent.Config.PartCatalog)

-- Owner: de quem é o veículo que explodiu, ou nil para um barril do cenário.
export type Explosion = { Position: Vector3, Blast: PartCatalog.Blast, Owner: number? }
-- Peça que deixou de existir: vira cacos na tela.
export type Shattered = { Catalog: string, CFrame: CFrame }
-- Loose: peças que acabaram de se soltar. Lost: o que o veículo perdeu desta vez, pelo nome do catálogo.
export type Crash = {
	Owner: number,
	Position: Vector3,
	Strength: number,
	Loose: { BasePart },
	Shattered: { Shattered },
	Lost: { string },
	Condition: number,
}
export type Eject = { UserId: number, Velocity: Vector3, Seconds: number }
export type Slam = { Position: Vector3, Size: Vector3 }

return { RemoteName = "Effects" }
