# Scrap Racing

Jogo multiplayer de Roblox: construa um veículo de sucata e corra com ele.

## Uso de inteligência artificial

Este projeto é desenvolvido com o uso de inteligência artificial. O código, os testes e a documentação são escritos com a ajuda de IA. As ideias, as decisões e os testes jogando são de Vinicius, responsável pelo projeto.

## Documentos

- [Documento mestre](docs/DOCUMENTO_MESTRE.md): o que o jogo deve ser.
- [Arquitetura](docs/ARQUITETURA.md): sistemas, módulos e escolhas técnicas.
- [Pendências](docs/PENDENCIAS.md): valores provisórios e o que falta decidir.
- [Testes manuais](docs/TESTES.md): o que testar em cada versão.
- [Estudo de diversão](docs/ESTUDO_DIVERSAO.md): como deixar o jogo mais engraçado, com ideias para as próximas versões.

## Versão

O número aparece no canto inferior direito do jogo. O histórico fica em [Version.luau](src/shared/Config/Version.luau).

- Cada atualização soma 1 ao segundo número: 0.1, 0.2, 0.3…
- Cada módulo concluído e aprovado soma 1 ao primeiro: 1.0, 2.0, 3.0…

## Progresso

| Etapa | Situação |
|---|---|
| 1. Preparação e protótipo de construção | Aprovada (versão 1.0) |
| 2. Completar a construção: duplicar, seleção múltipla, grupos, desfazer e refazer | Pronta (versões 1.1, 1.5 e 1.6). Os testes da 1.6 passaram; faltam os outros |
| 3. Física e veículos: motores, direção, freio, danos | Pronta (versões 1.2 e 1.3), aguardando os seus testes |
| 4. Modo Motorized: motores, hélices, propulsores e barcos | Pronta (versões 1.4 a 1.9), aguardando a sua aprovação. Os aviões saíram por enquanto |
| 5. Partidas: fila, construção de 5 minutos, corrida, eliminação, resultados e recompensas | Em teste (versão 1.10). Falta separar lobby e partidas em servidores, o que exige publicar |
| 6. Modo Scrap Cart: carrinhos sem motor, descida, duas tentativas | Em teste (versão 1.12) |
| 7. Mapas e eventos: ferro-velho com corrida, circuito sorteado e eventos; faltam dois mapas | Em andamento (versão 1.15) |

## Jogar

Dê dois cliques no atalho **Scrap Racing**, na Área de Trabalho, ou no arquivo `JOGAR.bat` desta pasta. O Roblox Studio abre a versão mais nova já com o jogo rodando. É preciso ter o Studio instalado e estar conectado à sua conta. Para sair, aperte o botão vermelho de parar ou feche a janela; se o Studio perguntar se quer salvar, escolha não salvar.

O `JOGAR.bat` funciona em qualquer computador com o Studio. O atalho aponta para esta pasta; se ela mudar de lugar, crie outro:

```powershell
powershell -ExecutionPolicy RemoteSigned -File tools\jogar.ps1 -CriarAtalho
```

Para editar o jogo, abra o arquivo mais novo da pasta `place`, como `ScrapRacing-v1.15.rbxl`, e aperte **F5** para testar. A oficina só aparece com o jogo rodando, porque é montada por código.

| Ação | Comando |
|---|---|
| Andar | WASD ou setas |
| Abrir / fechar a tela de itens | **B** |
| Salvar, usar ou apagar um carro | Na tela de itens, aba **Carros salvos** |
| Colocar peça | Clique no item e depois na vaga |
| Selecionar uma peça | Clique nela |
| Selecionar várias | **Ctrl** + clique em cada uma |
| Subir / descer a peça na mão ou selecionada | **Scroll** do mouse |
| Girar a peça na mão ou selecionada, em qualquer direção | Segurar **Ctrl** e arrastar com o **botão direito** |
| Unir | **C**. Com várias selecionadas, une só elas; senão, une tudo ao banco do motorista |
| Separar o que foi unido | Selecione e aperte **C** de novo |
| Mover / duplicar / remover a seleção | M / K / X |
| Desfazer / refazer | U / J, ou Ctrl+Z / Ctrl+Y |
| Soltar a peça da mão ou limpar a seleção | F |
| Selecionar o carro inteiro | Botão **Carro inteiro** |
| Girar a câmera | Arrastar com o botão direito |
| Aproximar a câmera | Scroll, sem peça na mão ou selecionada. Com peça, segure **Shift** |
| Testar na rampa / parar | **V** |
| Testar na água | Botão **TESTAR NA ÁGUA** |
| Descer o morro sem motor | Botão **DESCIDA SEM MOTOR** |
| Entrar em uma corrida | Botão **JOGAR CORRIDA** |
| Entrar em uma partida sem motor | Botão **JOGAR SEM MOTOR** |
| Desistir da corrida, ou encerrar a tentativa | **V**, duas vezes |

O botão **Mais opções** mostra os ajustes finos, que também têm tecla: subir e descer (E / Q), girar em passos (R / T / Y), ângulo do passo (Z), encaixe na grade (G) e unir sozinho (H).

Durante o teste:

| Ação | Tecla |
|---|---|
| Acelerar | W ou seta para cima |
| Frear; parado, dar ré | S ou seta para baixo |
| Virar | A e D, ou setas |
| Freio | Espaço |

Para dirigir, o veículo precisa de um **Banco do motorista**, um motor e rodas nas laterais, todos ligados ao banco. Não há combustível nem bateria. Um barco troca as rodas por uma hélice. O propulsor dispensa o motor. Peça com contorno vermelho está solta e vai cair. A frente é o lado da faixa amarela.

No celular, os mesmos comandos são botões: toque onde a peça vai ficar e depois em **COLOCAR**.

## Corridas

1. Clique em **JOGAR CORRIDA**. A partida espera outros jogadores por alguns segundos e pode começar com um só.
2. Todos têm cinco minutos para construir, carregar um carro salvo e testar. No Studio, o botão **PULAR ESPERA** adianta o relógio; no jogo publicado ele não existe.
3. Os veículos vão para a largada e ficam presos até a contagem acabar.
4. Vence quem cruzar primeiro a faixa quadriculada. É eliminado quem fica parado por 30 segundos, perde o banco do motorista, desiste ou sai do jogo.
5. No fim aparecem os resultados e a Sucata, que ainda não é guardada.

## Partidas sem motor

1. Clique em **JOGAR SEM MOTOR**. A construção também dura cinco minutos, mas motores, hélices e propulsores não valem: os que estiverem na vaga saem. Depois da partida, **Desfazer** os traz de volta.
2. Todos largam lado a lado no alto do morro, e cada um tem duas tentativas seguidas com o mesmo carrinho.
3. A tentativa acaba na chegada, quando o carrinho para no plano ou quando você aperta **V** duas vezes.
4. Vale a melhor tentativa. Quem cruzou a chegada fica na frente; depois conta a distância e, no empate, o tempo.

No catálogo, em **Carros salvos**, há um **Carrinho sem motor** pronto para usar.

## Ferro-velho e replay

O botão **FERRO-VELHO** larga o carro da vaga em um pátio feito para destruir: faixas de impulso, rampas de salto, barris que explodem, martelos giratórios e prensas. Motores muito danificados pegam fogo e explodem, e o piloto é ejetado quando o banco se solta.

Depois de uma batida, **P** mostra o replay em câmera lenta, com a tela limpa. Para gravar no Windows, use **Win + Alt + R**.

## Carros salvos

Cada jogador tem cinco espaços, além do **Carro pronto** e do **Carrinho sem motor**, que já vêm com o jogo. Salvar guarda tudo o que está na vaga. Usar um carro troca o que está na vaga por ele, e **Desfazer** traz de volta o anterior.

Os carros ficam no DataStore do Roblox, que só existe em jogo publicado:

| Onde você joga | Os carros ficam guardados? |
|---|---|
| Arquivo aberto no Studio, sem publicar | Não. Somem ao parar o jogo |
| Jogo publicado, aberto pelo Roblox | Sim |
| Jogo publicado, testado no Studio | Só com **Enable Studio Access to API Services** ligado, nas configurações de segurança do jogo |

## Ligar a Sincronização de Script (uma vez só)

Ela mantém os scripts do Studio iguais aos arquivos da pasta `src`, nos dois sentidos.

1. Abra o arquivo mais novo da pasta `place`, com o jogo parado.
2. No **Explorer**, abra **ReplicatedStorage** e clique com o botão direito em **Shared**.
3. Escolha **Script Sync > Sync with Directory…** e selecione a pasta `src/shared`.
4. Faça o mesmo com **ServerScriptService > Server** e `src/server`.
5. Faça o mesmo com **StarterPlayer > StarterPlayerScripts > Client** e `src/client`.
6. Salve com **Ctrl+S**.

Os arquivos já são iguais, então o Studio não deve apontar diferenças. **Se ele listar scripts para adicionar ou apagar, cancele**: a pasta escolhida provavelmente está errada. Se perguntar depois de uma alteração feita nos arquivos com o Studio fechado, escolha **Keep Disk**.

Só scripts são sincronizados. Mapas e modelos ficam dentro do arquivo `.rbxl`.

## GitHub

O projeto fica em [viniciusscholtze/Scrap-Racing](https://github.com/viniciusscholtze/Scrap-Racing). Para usar o GitHub Desktop, escolha **File > Add local repository** e aponte para esta pasta (uma vez só).

Depois disso, o ciclo é: alterar, testar com F5, salvar, **Commit**, **Push**.

## Testes

No Studio, com o jogo parado, cole na **Command Bar**:

```lua
require(game.ServerScriptService.Server.Tests.UnitTests).run()
```

A IA usa também uma verificação completa, que confere os tipos e joga sozinha no Studio com mouse, teclado e toque simulados. No Git Bash:

```bash
bash tools/check.sh
```

Depois, no PowerShell:

```powershell
powershell -ExecutionPolicy RemoteSigned -File tools\studio-test.ps1
```

Os programas usados ficam em `.tools`, fora do Git: [luau-lsp](https://github.com/JohnnyMorganz/luau-lsp) 1.71.0 e [lune](https://github.com/lune-org/lune) 0.11.2. Eles não são necessários para jogar nem para editar o jogo.
