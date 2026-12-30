# Arquitetura

## Sistemas e dependências

Cada sistema só depende dos que estão acima dele. É isso que define a ordem do roadmap.

| Camada | Sistemas | Depende de | Fase |
|---|---|---|---|
| 1. Base | Configuração, rede, textos em dois idiomas, limite de frequência | – | 1 |
| 2. Construção | Catálogo, posicionamento, conexões, limites, vagas | 1 | 2 |
| 3. Veículo | Montagem física, rodas, motores, danos, controles | 2 | 3 e 4 |
| 4. Partida | Fases da partida, chegada, eliminação, resultados, Scrap Cart | 3 | 5 e 6 |
| 5. Mundo | Mapas, geração procedural, eventos ambientais | 3 e 4 | 7 |
| 6. Dados | Salvamento, garagem, projetos, progressão, economia | 2 e 4 | 8 e 9 |
| 7. Monetização | Loja, caixas, compras | 6 | 10 |
| 8. Social e interface final | Lobby, grupos, salas privadas, HUD | 4 e 6 | 11 |
| 9. Operação | Anti-cheat, moderação, painéis, métricas | todos | 12 |

A validação no servidor não espera a Fase 12: todo pedido já nasce validado.

## Estrutura

| Pasta no disco | Lugar no Explorer | O que contém |
|---|---|---|
| `src/shared` | `ReplicatedStorage/Shared` | O que servidor e cliente usam |
| `src/server` | `ServerScriptService/Server` | Regras; o jogador nunca recebe este código |
| `src/client` | `StarterPlayer/StarterPlayerScripts/Client` | Controles, câmera e interface |

O fim do nome do arquivo define o tipo do script, pela regra da Sincronização de Script:

| Arquivo | Tipo | Para que serve |
|---|---|---|
| `Nome.luau` | ModuleScript | Peça de código usada por outros scripts |
| `Nome.server.luau` | Script | Começa sozinho no servidor |
| `Nome.local.luau` | LocalScript | Começa sozinho no aparelho do jogador |

## Módulos

| Módulo | Responsabilidade |
|---|---|
| `Shared/Config/BuildConfig` | Limites, vaga, encaixe e rampa |
| `Shared/Config/PartCatalog` | Lista de peças e atributos |
| `Shared/Config/VehicleConfig` | Valores de direção, freio e dano |
| `Shared/Config/MatchConfig` | Tempos, regras de eliminação, recompensas e pista de teste |
| `Shared/Config/ScrapyardConfig` | Medidas e perigos do ferro-velho |
| `Shared/Config/Texts` | Textos em português e inglês |
| `Shared/Config/Version` | Versão atual e histórico |
| `Shared/Net/NetDefinitions` | Pedidos que o cliente pode fazer, com formato e frequência |
| `Shared/Net/EffectTypes` | O que o servidor conta sobre explosões, batidas e pilotos ejetados |
| `Shared/Build/BuildGeometry` | Contas: está na vaga? as peças se encostam? |
| `Shared/Build/Placement` | Onde ficam as peças da mão a partir do ponto apontado |
| `Shared/Build/Turning` | Contas de girar a peça arrastando o mouse |
| `Shared/Build/ConnectionGraph` | Quais peças estão ligadas entre si |
| `Shared/Build/PieceShapes` | A aparência de cada peça, como lista de formas simples |
| `Shared/Build/PieceFactory` | Cria a peça física a partir do catálogo |
| `Shared/Vehicle/BlastModel` | Dano e empurrão de uma explosão, pela distância |
| `Shared/Race/ScrapHillLayout` | Sorteia os obstáculos da ladeira do ferro-velho |
| `Shared/Util/Dice` | Sorteio com seed, igual em qualquer lugar |
| `Shared/Race/ScrapRaceLayout` | Sorteia o circuito do ferro-velho e confere se ele é justo |
| `Shared/Vehicle/LiftModel` | Quanto os balões podem sustentar |
| `Shared/Build/ShapeKit` | Formas simples e cores usadas para desenhar as peças |
| `Shared/Build/MorePieceShapes` | Aparência das peças da 1.14 |
| `Shared/Replay/ReplayTimeline` | O roteiro do replay: câmera e velocidade em cada instante |
| `Shared/Vehicle/DriveModel` | Transforma teclas em acelerador, freio e volante |
| `Shared/Vehicle/WaterModel` | Força da água em cada canto de uma peça |
| `Shared/Vehicle/WheelModel` | Aderência da roda conforme o chão e o peso |
| `Shared/Vehicle/WaterVolumes` | Onde há água no mundo |
| `Shared/Race/TrackPath` | O caminho da pista e quanto cada veículo já percorreu dela |
| `Shared/Race/RaceTrack` | A pista em uso: largada, chegada e comprimento |
| `Shared/Race/CartTrack` | A descida do modo sem motor: largada lado a lado e chegada |
| `Shared/Util/RateLimiter` | Limita ações por segundo |
| `Server/Main` | Liga os serviços |
| `Server/Net/ServerNet` | Recebe e confere todo pedido |
| `Server/Net/EffectNet` | Avisa os aparelhos do que explodiu ou quebrou |
| `Server/World/WorkshopBuilder` | Monta a oficina, a rampa, o lago, a descida e o campo provisórios |
| `Server/World/RaceTrackBuilder` | Monta a pista de corrida provisória |
| `Server/World/CartTrackBuilder` | Marca a chegada do modo sem motor |
| `Server/World/ScrapyardBuilder` | Monta o ferro-velho, com martelos e prensas |
| `Server/World/ScrapRaceBuilder` | Monta o circuito sorteado do ferro-velho |
| `Server/World/ScrapHillBuilder` | Monta a ladeira do ferro-velho |
| `Server/World/SlopeBuilder` | A descida inclinada, usada no morro e na ladeira |
| `Server/World/ScrapMachines` | Martelo, prensa, impulso, rampa e pilha, usados nos dois ferros-velhos |
| `Server/World/TrackPieces` | Chão de pista comum às corridas |
| `Server/World/PropService` | Barris que explodem e pilhas que desabam, e que voltam depois |
| `Server/World/WorldParts` | Cria os blocos, pórticos e faixas dos cenários |
| `Server/Match/MatchService` | Conduz a partida: fila, construção, corrida e resultados |
| `Server/Match/MatchModes` | O que muda entre a corrida e o modo sem motor |
| `Server/Match/RaceReferee` | O juiz: chegada, eliminação, classificação e recompensa |
| `Server/Match/Courses` | Os lugares em que a corrida pode acontecer |
| `Server/Match/EventDirector` | Eventos das corridas: aviso, torre, sucata, explosões e patos |
| `Server/Build/PlotService` | Dá uma vaga a cada jogador |
| `Server/Build/BuildState` | A construção como dados, com grupos; aplica as regras e os limites |
| `Server/Build/AutoJoin` | Une as peças que se encostam, puxa as que estão perto e une as escolhidas |
| `Server/Build/BuildHistory` | Guarda os estados anteriores para desfazer e refazer |
| `Server/Build/BuildService` | Atende os pedidos e mostra o resultado no mundo |
| `Server/Build/BuildProject` | Converte a construção em dados para guardar, e de volta |
| `Server/Build/ReadyCars` | Carros que já vêm salvos para todos |
| `Server/Save/SavedCars` | A lista de carros de um jogador e o formato em que é guardada |
| `Server/Save/SaveProfile` | Lê e grava os dados de um jogador, com novas tentativas |
| `Server/Save/CarSaveService` | Atende os pedidos de listar, salvar, usar e apagar carros |
| `Server/Vehicle/VehicleAssembler` | Transforma a construção em veículo físico |
| `Server/Vehicle/Drivetrain` | Quanto cada roda recebe de força e freio, e quais viram |
| `Server/Vehicle/Propulsion` | Quanto cada hélice e propulsor empurra |
| `Server/Vehicle/ImpactModel` | Percebe batidas e calcula o dano de cada peça |
| `Server/Vehicle/DamageService` | Aplica o dano: escurecer, enfraquecer, soltar, sumir, pegar fogo e explodir |
| `Server/Vehicle/Ragdoll` | Deixa mole o piloto ejetado |
| `Server/Vehicle/VehicleService` | O veículo de cada jogador no mundo, no teste ou na corrida |
| `Server/Vehicle/TestDriveService` | Inicia e encerra o teste na rampa, no lago, na descida ou no ferro-velho |
| `Server/Tests/UnitTests` | Testes automáticos |
| `Client/Main` | Liga o cliente |
| `Client/Character/ArrowMovement` | Faz as setas andarem, em vez de girar a câmera |
| `Client/Net/ClientNet` | Envia pedidos |
| `Client/Build/BuildController` | O que cada clique, toque ou tecla faz |
| `Client/Build/OwnPlot` | Encontra a vaga do jogador |
| `Client/Build/Pointer` | O que o jogador está apontando |
| `Client/Build/Selection` | Peças selecionadas, grupos e contorno amarelo |
| `Client/Build/Held` | O que está na mão: peça nova, movida ou copiada |
| `Client/Build/PlotGraph` | Lê as conexões da vaga e nivela as rodas |
| `Client/Build/LooseMarkers` | Contorno vermelho nas peças soltas |
| `Client/Build/PieceVisuals` | Veste as peças com a aparência, no aparelho de cada jogador |
| `Client/Build/GhostPreview` | Prévia transparente do que está na mão |
| `Client/Vehicle/DriveController` | Lê os comandos e liga os eixos do próprio veículo |
| `Client/Vehicle/Thrusters` | Aplica a força das hélices e dos propulsores |
| `Client/Vehicle/WheelGrip` | Ajusta a aderência das rodas ao chão |
| `Client/Vehicle/WaterForces` | Aplica a flutuação e a resistência da água |
| `Client/Vehicle/ChaseCamera` | Faz a câmera acompanhar as curvas |
| `Client/Effects/EffectsController` | Mostra a destruição e empurra o próprio veículo e o próprio personagem |
| `Client/Effects/PieceFire` | Fogo e fumaça de uma peça em chamas |
| `Client/Effects/ScreenPunch` | Clarão e abertura do campo de visão nas explosões |
| `Client/Vehicle/Balloons` | Puxa os balões para cima |
| `Client/Effects/BlastVisuals` | Explosões, faíscas e cacos |
| `Client/Effects/CameraShake` | Tremor da tela |
| `Client/Effects/Sounds` | Efeitos sonoros |
| `Client/Replay/Recorder` | Grava sempre os últimos segundos em volta do veículo |
| `Client/Replay/ReplayController` | Mostra o replay com cópias, em câmera lenta |
| `Client/UI/CrashUI` | A frase engraçada quando algo quebra |
| `Client/UI/ReplayUI` | Botão de ver o replay |
| `Client/UI/DriveUI` | Velocímetro, estado do veículo e pedais no toque |
| `Client/Match/MatchController` | Lê a situação da partida e pede para entrar, sair e repetir |
| `Client/UI/MatchUI` | Botão de jogar, situação, contagem e resultados |
| `Client/UI/BuildUI` | Painel de comandos, avisos e botões |
| `Client/UI/CatalogUI` | Tela de itens: categorias, busca, imagens em 3D, prévia e carros salvos |
| `Client/UI/VersionLabel` | Número da versão no canto da tela |
| `Client/UI/ChatLayout` | Tira o chat de cima do catálogo |

## O caminho de uma peça

1. O jogador clica. `BuildController` calcula a posição com `Placement` e pede `PlacePiece`.
2. `ServerNet` confere a frequência e o formato do pedido.
3. `BuildService` pergunta a `BuildState`, que confere catálogo, limites e vaga.
4. Aprovada, a peça é criada no servidor e aparece para todos. Recusada, o jogador vê o motivo.

O cliente nunca cria nem altera peças de verdade. A prévia é só um desenho local.

## Escolhas técnicas

- **O servidor decide o dano; o aparelho do piloto dá o empurrão.** É ele que simula o carro, então só ele consegue jogá-lo longe. Quem ignorar o empurrão não evita o dano.
- **O replay é um teatro.** O Roblox não deixa voltar nem desacelerar o jogo de verdade. O aparelho grava as posições 30 vezes por segundo e as repete com cópias, enquanto o jogo segue escondido.
- **O clipe do replay não passa por BindableEvent.** Ele copia as tabelas e troca cada peça usada como chave pelo nome dela.

- **Peças ancoradas durante a construção.** Não há física na oficina, o que poupa o servidor com 12 jogadores construindo. A física só liga na cópia que vai para a rampa.
- **Posições relativas à vaga.** O mesmo projeto funciona em qualquer vaga e já fica no formato que a garagem vai salvar.
- **Contato calculado por caixas.** Para saber se duas peças se encostam, cilindros e bolas contam como caixas. É barato, mas aceita conectar perto das quinas de uma roda ou bola.
- **Dois tipos de conexão por enquanto.** Solda (laranja) e eixo de roda (azul), escolhido sozinho quando uma das peças é roda. Parafusos e conectores ainda não existem; ver Pendências.

- **Desfazer guarda o estado inteiro, não a ação.** Antes de cada alteração, o servidor guarda uma cópia leve da construção. Toda ação nova já pode ser desfeita sem código extra.
- **Várias peças valem por inteiro.** Se uma peça do conjunto não cabe ou passa do limite, nenhuma muda.
- **Cada peça está em no máximo um grupo.** Agrupar de novo tira a peça do grupo anterior; não há grupo dentro de grupo. Para o jogador, agrupar e conectar são uma ação só: unir prende as peças e passa a selecioná-las juntas; separar desfaz os dois.

- **O mouse tem dois donos.** Com peça na mão ou selecionada, o jogo captura o scroll e o Ctrl + botão direito antes da câmera do Roblox; o resto ele deixa passar.
- **A aparência só existe no cliente.** Para o servidor, cada peça é uma Part só, e é ela que tem peso e colisão. O desenho, com até 24 formas, não passa pela rede nem pesa na física.
- **Girar a seleção só pede ao servidor ao soltar o botão.** Durante o arrasto, a tela mostra uma prévia.

- **O banco do motorista é o centro do veículo.** O servidor segue as conexões a partir dele. O que não é alcançado está solto, fica vermelho na tela e cai no teste.
- **As conexões indispensáveis vêm primeiro.** Ao unir, o servidor primeiro liga o que está separado e só depois usa o resto do limite para reforçar.

- **O aparelho do piloto simula o próprio veículo.** Assim os comandos respondem na hora. O servidor decide a força, o freio e os danos, e na corrida confere se o movimento é possível. A conferência é básica: pega teletransporte, mas não um pequeno ganho de velocidade. O resto é da Fase 12.
- **A água é calculada por nós, não pela água do Roblox.** No Roblox, só flutua o que tem densidade baixa, e as peças do jogo são pesadas demais para isso. Qualquer Part com a etiqueta `Water` vira água, então os mapas vão usar o mesmo sistema.
- **Batida é mudança brusca de velocidade, medida no servidor.** Não depende de o aparelho avisar que bateu. A direção da mudança diz de que lado veio a pancada e quais peças sofrem.
- **Acelerar não é bater.** O que hélices e propulsores conseguem acelerar é descontado antes de contar dano; sem limite de propulsores, a aceleração chegaria à de uma batida.
- **O cliente nunca manda um carro para salvar.** Ele só pede, e o servidor guarda a construção que já conferiu. Ao usar um carro salvo, todas as regras são conferidas de novo; uma peça que saiu do catálogo fica de fora.
- **Leitura que falha nunca vira gravação.** Se os dados não puderem ser lidos, ou vierem em formato desconhecido, os carros valem só para a sessão e a tela avisa. Assim, uma falha do Roblox não apaga o que o jogador tinha.
- **Não há checkpoints, mas há conferência.** O juiz acompanha onde cada veículo está ao longo da pista e só procura perto do lugar anterior. Quem corta caminho não avança, e a chegada só vale para quem percorreu a pista.
- **A situação da partida vai por atributos.** O servidor escreve, e as telas só leem. Quem entra no meio de uma partida já recebe tudo certo.
- **Emendas de curva ficam enterradas.** Um veículo rápido tropeçava na quina entre dois blocos da descida. Cada bloco avança por dentro do vizinho, e a quina some.
- **Um condutor só para os dois modos.** O `MatchService` não sabe qual é o modo: pista, tentativas e proibição de motores vêm de `MatchModes`. Um modo novo é uma entrada nova.
- **O carrinho é copiado na primeira largada.** As duas tentativas usam essa cópia, então mexer na vaga entre elas não muda nada.
- **Sem ajuda para dirigir.** Nada corrige a trajetória nem impede capotar, como pede a seção 4.1.

## Para adicionar uma peça

Acrescente uma linha em `PartCatalog.List`, a aparência em `PieceShapes` e o nome nos dois idiomas em `Texts`. Nada mais muda.
