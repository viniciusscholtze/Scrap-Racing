# Pendências e decisões

Nada aqui é decisão aprovada. Quando você decidir, o valor vai para a configuração indicada e a linha sai desta lista.

## Decisões suas que mudam o documento mestre

| Versão | Decisão | O que dizia o documento mestre |
|---|---|---|
| 1.10 | A descida sem motor deve ser muito inclinada | 4.2: não diz a inclinação |
| 1.9 | Carros salvos dentro do catálogo, com um carro pronto | Seção 7: ficam na garagem pessoal, da Fase 8 |
| 1.5 | Não há combustível nem bateria: basta um motor | Seção de propulsão: motores usam bateria ou combustível |
| 1.8 | Sem aviões por enquanto: só carros e barcos | 4.1: o modo Motorized inclui aviões |
| 1.7 | Hélices, propulsores e rodas não têm limite próprio, só os limites gerais de peças, peso e conexões | Seção 6: limites a definir |
| 1.7 | Mapa só com uma descida, para carrinhos sem motor | É a base do modo Scrap Cart (4.2), da Fase 6 |
| 1.6 | Tela de itens parecida com a do Garry's Mod, com os itens em 3D | 5.4 pede pré-visualização, sem dizer como |
| 1.5 | Catálogo separado em móveis e partes de veículos | 5.4: categorias pela origem do objeto |
| 1.5 | Agrupar e conectar são uma ação só | 5.2 e 5.3: agrupar e conectar são ferramentas separadas |

## Valores provisórios em uso no protótipo

| Item | Valor provisório | Onde mudar |
|---|---|---|
| Limite de peças por veículo | 60 | `BuildConfig.Limits.MaxPieces` |
| Limite de peso | 3000 | `BuildConfig.Limits.MaxMass` |
| Limite de conexões | 120 | `BuildConfig.Limits.MaxConnections` |
| Limite de motores | 4 | `BuildConfig.Limits.MaxMotors` |
| Resistência da água e direção das hélices | ver arquivo | `VehicleConfig.Water` e `VehicleConfig.Thrust` |
| Explosões: alcance, força e tempo de fogo de cada peça | ver arquivo | `BLASTS`, em `PartCatalog` |
| Explosão: empurrão e reação em cadeia | ver arquivo | `VehicleConfig.Blast` |
| Limite de explosivos, sem contar motores e propulsores | 6 | `BuildConfig.Limits.MaxExplosives` |
| Batida acima de 80 studs/s sacode o veículo inteiro: longe dela, as peças sofrem 30% do dano | ver arquivo | `VehicleConfig.Damage` |
| Piloto ejetado: fica mole por 3,5 s | ver arquivo | `VehicleConfig.Eject` |
| Ferro-velho: impulso, rampas, pilhas, barris, martelos e prensas | ver arquivo | `ScrapyardConfig` |
| Corrida no ferro-velho: circuito, obstáculos e atalho | ver arquivo | `ScrapRaceConfig` |
| Ladeira do ferro-velho: obstáculos e eventos | ver arquivo | `ScrapHillConfig` |
| Eventos das corridas: quando, quanto dura e que força têm | ver arquivo | `ScrapRaceConfig.Events` |
| Barris na pista do campo: 7 trios | ver arquivo | `MatchConfig.Track.Barrels` |
| Replay: 2,5 s antes e 3 s depois da batida, em três câmeras | ver arquivo | `ReplayTimeline` |
| Limite de luzes | 8 | `BuildConfig.Limits.MaxLights` |
| Giro com o botão direito: para de 15 em 15 graus e fica reto a menos de 20 | ver arquivo | `BuildConfig.DragTurn` |
| Lago de teste | ver arquivo | `BuildConfig.TestLake` |
| Ações que dá para desfazer | 50 | `BuildConfig.HistorySize` |
| Tamanho da vaga | 40 × 40, altura 30 (studs) | `BuildConfig.PlotSize` |
| Distância que o UNIR TUDO alcança | 2 studs | `BuildConfig.UnifyReach` |
| Espaço entre a carroceria e o chão | 1 stud | `BuildConfig.GroundClearance` |
| 173 peças (o documento mestre previa de 50 a 100; você pediu mais na 1.14): peso, atrito, elasticidade, resistência e força dos motores | ver arquivo | `PartCatalog.List` |
| Espaços para carros salvos: 5, como na seção 7.1 | 5 | `BuildConfig.MaxSavedCars` |
| Rampa de teste: 60 graus, descendo 72 studs e ficando plana aos poucos no fim | ver arquivo | `BuildConfig.TestRamp` |
| Ângulo do volante, força do freio, velocidade de ré | ver arquivo | `VehicleConfig.Drive` |
| Descida: começa em 60 graus, 250 studs acima do campo, e fica plana aos poucos | ver arquivo | `BuildConfig.TestHill` |
| Resistência do ar na descida: 10% da velocidade por segundo, para o carrinho parar dentro do mapa | 0.1 | `VehicleConfig.HillDrag` |
| Espera por jogadores: 20 s, ou 5 s se todos do servidor já entraram | ver arquivo | `MatchConfig.Seconds` |
| Contagem da largada (5 s) e tela de resultados (25 s) | ver arquivo | `MatchConfig.Seconds` |
| Corrida que nunca termina: elimina quem passa 120 s sem avançar pelo menos 20 studs na pista | ver arquivo | `MatchConfig.Elimination` |
| Parado: mexer-se menos de 4 studs em 30 s | ver arquivo | `MatchConfig.Elimination` |
| Sucata por corrida: 20 por participar, 30 por chegar, e 50, 30 ou 20 para os três primeiros | ver arquivo | `MatchConfig.Reward` |
| Chegada do modo sem motor: a 3600 studs da largada. O **Carrinho sem motor** chega; o **Carro pronto** sem o motor para perto de 3260 | ver arquivo | `MatchConfig.ScrapCart` |
| Pista do campo: 8,6 mil studs, menos de 2 minutos. O documento pede de 5 a 8 | ver arquivo | `MatchConfig.Track` |
| Aderência de cada tipo de roda em cada chão | ver arquivo | `VehicleConfig.WheelGrip` |
| Batida segura até 30 studs/s (era 25; a rampa de 60 graus chegava perto disso sem bater); peça se solta com 40% da vida | ver arquivo | `VehicleConfig.Damage` |

Os limites de peças e de conexões não foram medidos com 12 jogadores. Agora que há motores e danos, a medição já pode ser feita.

## Regras de veículo que escolhi para poder testar

O documento mestre não define estes pontos. Funcionam assim por enquanto, até você decidir:

1. A força dos motores se divide igualmente entre todas as rodas ligadas ao banco do piloto. O motor pode ficar em qualquer lugar do veículo.
2. Viram só as rodas da metade da frente, e o jogador não escolhe quais.
3. Você decidiu que o Banco do motorista define se o veículo anda. Falta decidir: pode haver mais de um? Hoje pode, e vale o primeiro colocado.
4. A câmera acompanha as curvas do veículo. O botão direito do mouse continua girando a visão.
5. Peça danificada escurece e enfraquece, mas não muda de forma. Deformação e parafusos ainda não existem. Peça destruída vira cacos, só de enfeite.
6. A Cadeira velha virou enfeite: não dá mais para sentar nela.
7. Peça nova ou movida se une a tudo em que encosta. Cada roda se prende a uma peça só.
8. A primeira roda levanta o veículo do chão, e as outras ficam na altura dela. Dá para mudar com Subir e Descer.

9. Motores elétricos e a combustão só diferem na força. Os propulsores também não gastam nada.
10. O mesmo motor move rodas e hélices ao mesmo tempo, sem perder força. É o que permite veículos anfíbios.
11. A hélice de barco só empurra dentro da água, e o ventilador só fora dela. O propulsor funciona nos dois lugares, sem motor, mas não vira nem dá ré.
12. Toda hélice vira junto com o volante. Não há leme.
13. Cada peça sustenta um peso fixo na água, definido no catálogo. Não entra água no casco.
14. Criei uma terceira aba no catálogo, **Sucata e materiais**, para tábua, viga, chapa, barril, caixote e bola, que não são móveis nem partes de veículos.
15. Farol e Lanterna traseira ficam sempre acesos.
16. O botão direito é da câmera, e com Ctrl gira a peça. Com peça na mão ou selecionada, o scroll sobe e desce; para o zoom, solte a peça ou segure Shift.
17. Separar desfaz as conexões entre as peças do conjunto. As ligações delas com o resto do carro continuam.
18. As peças ganharam aparência de objeto, feita com formas simples do Roblox. São desenhos próprios, sem nenhum arquivo do Garry's Mod. Modelos definitivos, com mais detalhe, ficam para a fase de arte.
19. A aparência não muda a colisão: cada peça continua batendo e encaixando como uma caixa, um cilindro ou uma bola. Uma roda não entra no vão embaixo de uma mesa, por exemplo.
20. Na descida, motores, hélices e propulsores não têm força, mesmo que estejam no veículo.
21. Roda com peso demais não quebra: perde aderência. O peso é dividido igualmente entre as rodas.
22. Cada carro salvo recebe um nome automático, como "Carro 1". Nome escolhido pelo jogador precisa passar pelo filtro de texto do Roblox, e fica para a Fase 8.
23. Salvar cria sempre um carro novo. Para atualizar um, salve de novo e apague o antigo.

## Regras da partida que escolhi para poder testar

1. A oficina faz o papel do lobby: quem não está em uma partida constrói e testa livremente.
2. Há uma partida por vez em cada servidor. Quem clica em **JOGAR CORRIDA** com uma em andamento fica na fila da próxima.
3. A partida pode começar com um jogador só, para dar para testar.
4. O carro que já estava na vaga entra na partida. Quem chega à largada sem Banco do motorista começa eliminado.
5. O jogador pode desistir com **V**, duas vezes. Reiniciar o personagem também conta como desistir.
6. Quem termina volta à vaga depois de 3 segundos e pode mexer na construção enquanto espera os outros. Não há câmera para assistir.
7. Um pulo impossível na posição elimina o jogador. É uma conferência básica: trapaças pequenas de velocidade só serão pegas na Fase 12.
8. A Sucata aparece nos resultados, mas não é guardada nem serve para nada até a Fase 9.
9. Cada partida é de um modo só: o de quem está há mais tempo na fila. Quem escolheu o outro espera a próxima.
10. A pista é toda de terra firme: um barco sem rodas não corre nela.

## Regras do modo sem motor que escolhi para poder testar

1. Quem cruza a chegada na primeira tentativa **também faz a segunda**, para tentar um tempo melhor. O documento deixou isto em aberto.
2. O carrinho volta **inteiro** na segunda tentativa. O documento diz "sem reconstrução do veículo", o que também pode querer dizer que ele volta quebrado.
3. As tentativas são por rodada: a segunda começa quando todos terminaram a primeira.
4. No plano, o carrinho que para por 5 segundos termina a tentativa, sem esperar os 30: sem motor, ele não anda mais. Na ladeira, valem os 30 segundos.
5. Apertar **V** duas vezes encerra só aquela tentativa, e a distância dela vale.
6. A distância é medida em linha reta, vista de cima, a partir da largada. Desviar para o lado não conta.
7. Motores, hélices e propulsores saem da vaga quando a construção começa.
8. Durante a corrida, ninguém pode treinar na descida.
9. A Sucata é a mesma da corrida com motor.
10. O documento cita **esteiras** entre as peças permitidas. Elas ainda não existem no catálogo.

## Regras de destruição que escolhi na 1.13

1. Todo motor, até o elétrico, pega fogo quando perde quase metade da vida e explode 3 segundos depois.
2. Quando o banco do motorista se solta, ele é destruído e o piloto é ejetado. Na corrida, isso elimina na hora; antes, o jogador ficava 30 segundos parado até ser eliminado.
3. O piloto ejetado não morre.
4. Uma explosão danifica também os carros dos outros jogadores.
5. O replay só aparece para quem bateu, e nunca durante a corrida: só depois de terminar ou ser eliminado.
6. As frases engraçadas são as que eu inventei, quatro para cada situação, em `Texts`.
7. Os sons são os que vêm com o Roblox. Não há música nem som de motor ainda.

## Regras que escolhi na 1.14

1. Quando o banco se solta, o veículo inteiro se desmonta. Se ele levava motor ou explosivo, há uma última explosão, que também atinge quem está perto (`VehicleConfig.Finale`).
2. As peças danificadas aparecem tortas e menores. É só visual: a colisão delas não muda.
3. **G** estoura toda a dinamite do próprio carro, até a que já se soltou. Vale também na corrida. A dinamite conta no limite de 6 explosivos.
4. Os balões sustentam, juntos, no máximo 60% do peso do veículo (`VehicleConfig.MaxLift`), porque os aviões foram retirados na 1.8.
5. O clarão da explosão é fraco e não se repete em menos de 1,5 segundo, para não incomodar quem é sensível a luz piscando.

As próximas ideias, tiradas do Garry's Mod, estão em `docs/ESTUDO_GARRYS_MOD.md`.

## Fase 7

O **ferro-velho** está pronto nos dois modos. Com motor, desde a 1.15: circuito sorteado a cada partida, três voltas, um atalho, bifurcação, um evento principal com aviso e um raro. Sem motor, desde a 1.16: uma ladeira com obstáculos sorteados e um evento. Ainda faltam:

- Litoral e Região montanhosa.
- Pontes, elevadores e plataformas (8.4).

### Regras que escolhi na 1.16

1. A ladeira tem a mesma inclinação do morro (60 graus) e a mesma chegada, a 3600 studs. Os dois se alternam, e a primeira partida é na ladeira.
2. A largura é dividida em 12 faixas, e cada uma tem exatamente dois obstáculos na descida inteira: largar no meio ou na ponta dá no mesmo. Nunca há dois lado a lado.
3. Não há faixas de impulso: neste modo, a força vem só da gravidade.
4. O evento começa entre 9 e 12 segundos depois da largada e acontece mais adiante, uma vez em cada tentativa. Não há torre, porque a ladeira é larga demais. O morro ganhou os mesmos eventos.
5. Entre as duas tentativas, o carrinho volta inteiro, mas os barris e as caixas destruídos não voltam.

### Regras que escolhi na 1.15

1. A primeira corrida do servidor é no ferro-velho. Depois, o lugar não se repete: com dois lugares, eles se alternam.
2. São três voltas de uns 6.300 studs. Com o **Carro pronto**, cada uma leva cerca de um minuto e meio; a corrida toda fica perto de quatro minutos e meio. O documento pede de 5 a 8.
3. O evento principal começa entre 35 e 70 segundos depois da largada, com 7 segundos de aviso, em um de dois trechos (três, na pista do campo). Todos passam por ele, mas não no mesmo instante.
4. O evento raro sai em 15% das corridas.
5. Em todo obstáculo sobra uma passagem de pelo menos 46 studs; o maior veículo tem 40. A exceção é a prensa do atalho, que o fecha por um instante.
6. O atalho conta a distância que ele economiza. Sair da pista por outro lugar continua não contando.
7. Barris, caixas e o que caiu nos eventos não voltam até a corrida acabar.

As sugestões para deixar o jogo mais engraçado estão em [ESTUDO_DIVERSAO.md](ESTUDO_DIVERSAO.md).

## Fase 5

A partida funciona inteira em um servidor só. Falta separar o lobby e as partidas em servidores diferentes, como pede a seção 10.1: isso só funciona com o jogo publicado, porque usa o teletransporte do Roblox. A formação de grupos também fica para depois, com a Fase 11.

## Fase 4

Carros e barcos estão prontos. Os aviões saíram na 1.8, porque era difícil demais montar e pilotar um. O código e as peças continuam guardados em `build/codigo-v1.7` e em `build/ScrapRacing-v1.7.rbxl`; se voltarem, precisam de um jeito mais simples de montar. A fase só termina quando você aprovar.

## Pendências do documento mestre (seção 32)

| Pendência | Precisa ser decidida antes da |
|---|---|
| Limites de peças, peso e conexões | Fase 3 (valores definitivos: Fase 13) |
| Atributos de cada peça do catálogo | Fase 3 |
| Corrida em que um veículo anda, mas nunca chega | Fase 5 (há uma regra provisória) |
| Corrida que nunca termina | Fase 5 (a mesma regra provisória) |
| Tempo para remover jogador AFK | Fase 5 |
| Segunda tentativa do Scrap Cart depois de cruzar a chegada na primeira | Fase 6 (há uma regra provisória) |
| Preços e recompensas | Fase 9 |
| Sucata por duplicata, por categoria e raridade | Fase 9 |
| Se os pacotes de moedas incluem Sucata | Fase 10 |
| Preços em Robux | Fase 10 |
| Taxa do mercado | Depois do lançamento |

## Pontos que notei e que precisam da sua atenção

1. **Vender Sucata por Robux afeta as caixas.** Se Sucata puder ser comprada, caixas pagas com Sucata também podem contar como item aleatório pago, e o bloqueio por PolicyService teria de valer para elas. Confirmar na documentação vigente antes da Fase 10.
2. **O painel externo (seção 22) não roda no Roblox.** Exige um site hospedado à parte, com login próprio e possível custo mensal. Decidir a hospedagem antes da Fase 12.
3. **Lobby e partidas serão lugares (places) diferentes da mesma experiência.** O código comum precisa estar igual nos dois. Definir o método quando o jogo for publicado.
4. **Peças raras mais fortes e vendidas por Robux** podem criar vantagem paga. O documento permite, com teste de equilíbrio. Definir na Fase 9 qual diferença é aceitável.
