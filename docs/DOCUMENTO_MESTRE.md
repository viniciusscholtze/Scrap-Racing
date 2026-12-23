# PROMPT MESTRE — SCRAP RACING
## Documento completo de concepção, planejamento e desenvolvimento do jogo para Roblox

---

# 1. INSTRUÇÕES GERAIS PARA A INTELIGÊNCIA ARTIFICIAL

Você será o principal assistente de desenvolvimento responsável por orientar a criação do jogo **Scrap Racing**, um jogo multiplayer de construção de veículos improvisados e competições físicas dentro da plataforma Roblox.

Sua responsabilidade será compreender integralmente este documento, respeitar todas as decisões estabelecidas e auxiliar no desenvolvimento progressivo do projeto.

O desenvolvimento deverá ser feito principalmente no **Roblox Studio, utilizando Luau**, com arquitetura modular, código organizado, documentação técnica e testes frequentes.

## 1.1. Regras obrigatórias

1. Não modificar decisões estabelecidas neste documento sem autorização.
2. Não remover funcionalidades simplesmente porque parecem complexas.
3. Não substituir mecânicas definidas por soluções mais simples sem apresentar previamente os impactos.
4. Não começar implementando todos os sistemas simultaneamente.
5. Desenvolver em etapas pequenas, testáveis e documentadas.
6. Priorizar inicialmente a construção, a física e o funcionamento dos veículos.
7. Manter compatibilidade entre PC e dispositivos móveis.
8. Validar no servidor todas as operações importantes relacionadas a partidas, economia, inventário, compras e resultados.
9. Não confiar em informações enviadas pelo cliente para decisões competitivas ou financeiras.
10. Não criar funcionalidades que contradigam as regras estabelecidas.
11. Não considerar sugestões da IA como decisões aprovadas pelo responsável pelo projeto.
12. Identificar explicitamente qualquer requisito que ainda esteja pendente.

Quando encontrar uma decisão tecnicamente inviável, explique o problema, apresente alternativas e aguarde autorização antes de modificar o planejamento.

**Não comece pela criação da loja, dos cosméticos ou dos menus. O primeiro objetivo é desenvolver uma experiência de construção e condução que seja realmente divertida.**

---

# 2. IDENTIDADE E CONCEITO DO JOGO

## 2.1. Nome

**Scrap Racing**

O nome poderá ser alterado futuramente, mas deverá ser utilizado como identificação do projeto durante o desenvolvimento.

## 2.2. Conceito principal

Scrap Racing é um jogo multiplayer de construção, criatividade, física e competição.

A proposta é permitir que os jogadores construam veículos utilizando sucata, objetos domésticos, peças industriais, componentes automotivos e praticamente qualquer objeto disponível no catálogo do jogo.

Os veículos poderão ser completamente absurdos.

Um jogador poderá construir um automóvel utilizando peças automotivas tradicionais, enquanto outro poderá montar um veículo utilizando uma banheira, uma cadeira, ventiladores, rodas improvisadas e outros objetos.

O diferencial é que construções aparentemente ruins poderão apresentar resultados surpreendentes durante as corridas.

O jogo deverá combinar:

- Construção livre.
- Física divertida.
- Criatividade.
- Destruição de veículos.
- Competições.
- Progressão.
- Personalização.
- Colecionismo.
- Multiplayer.
- Monetização por meio de itens e personalizações.

## 2.3. Referência de experiência

A proposta possui inspiração em jogos sandbox de construção e física, especialmente na liberdade de criar estruturas e veículos improvisados.

Entretanto, Scrap Racing deverá possuir identidade própria, com sistemas de construção, corridas, progressão e economia desenvolvidos especificamente para o projeto.

Não copiar diretamente mapas, modelos, personagens, interfaces ou conteúdos protegidos de outros jogos.

---

# 3. CARACTERÍSTICAS GERAIS

| Característica | Definição |
|---|---|
| Plataforma | Roblox |
| Ambiente de desenvolvimento | Roblox Studio |
| Linguagem | Luau |
| Perspectiva | Terceira pessoa |
| Câmera | Acompanha o veículo |
| Estilo visual | Realista estilizado com humor absurdo |
| Jogadores por partida | Até 12 |
| Jogadores por servidor de lobby | Até 20 |
| Dispositivos | PC e dispositivos móveis |
| Prioridade de otimização | PC |
| FPS desejado | 60 FPS como objetivo principal |
| Dificuldade | Casual e equilibrada |
| Idiomas | Português brasileiro e inglês |
| Modos iniciais | Motorized e Scrap Cart |
| Mapas iniciais | 3 |
| Construção por partida | 5 minutos |
| Duração média desejada da corrida | 5 a 8 minutos |

O jogo deverá funcionar em PC, celulares e tablets.

Otimizar prioritariamente para PC, mas manter compatibilidade com dispositivos móveis.

Quando necessário, reduzir automaticamente efeitos visuais, sombras e detalhes em dispositivos com desempenho limitado.

Disponibilizar configurações gráficas manuais:

- Baixa.
- Média.
- Alta.

---

# 4. MODOS DE JOGO

O jogo deverá possuir dois modos independentes, selecionáveis no lobby.

Cada modo terá suas próprias regras, sistemas de competição, controles e critérios de classificação.

## 4.1. Modo MOTORZED

O modo Motorized permite construir veículos utilizando sistemas de propulsão.

Os jogadores poderão desenvolver:

- Carros.
- Caminhões.
- Triciclos.
- Veículos experimentais.
- Barcos.
- Aeronaves.
- Máquinas improvisadas.
- Veículos híbridos.

A construção poderá combinar rodas, motores, hélices, propulsores e diferentes mecanismos.

### Propulsão

> Alterado na versão 1.5: não há combustível nem bateria. Ver docs/PENDENCIAS.md.

Existirão dois tipos principais de motores:

**Motores elétricos**
- Utilizam baterias.
- Possuem potência fixa.
- Podem ser conectados diretamente às rodas ou mecanismos.

**Motores a combustão**
- Utilizam combustível.
- Possuem potência fixa.
- Podem ser conectados diretamente às rodas ou mecanismos.

Os motores deverão apresentar atributos próprios.

Cada motor terá potência definida, comportamento físico e consumo simplificado de energia ou combustível.

Não será necessário abastecer ou recarregar durante a corrida.

O abastecimento e a recarga ocorrerão antes da partida.

### Rodas

As rodas deverão apresentar características físicas individuais, incluindo:

- Aderência.
- Resistência.
- Comportamento em diferentes superfícies.
- Capacidade de suportar peso.
- Influência na estabilidade.

### Hélices e propulsores

Componentes simples que geram força de movimento.

Poderão ser utilizados para desenvolver veículos aquáticos e voadores.

### Controles

O sistema de controle deverá adaptar os comandos ao tipo de veículo.

**Terrestres**
- Aceleração.
- Direção.
- Freio.

**Aquáticos**
- Aceleração.
- Direção com maior inércia.
- Curvas mais abertas.
- Comportamento específico na água.

**Voadores**
- Controle tridimensional completo.
- Inclinação.
- Rotação.
- Controle de direção vertical e horizontal.

A aceleração deverá variar conforme o motor e a construção.

A direção será tradicional e controlada diretamente pelo jogador.

A frenagem deverá permitir controle gradual de intensidade.

Não implementar assistência automática de direção ou estabilidade.

O comportamento do veículo deverá depender da qualidade da construção.

### Competição

O vencedor será o primeiro jogador a cruzar a linha de chegada.

Cada partida terá uma corrida.

Os jogadores poderão colidir livremente e interferir nos veículos adversários.

---

## 4.2. Modo SCRAP CART

O Scrap Cart é um modo independente de construção de carrinhos improvisados sem qualquer sistema de propulsão motorizada.

A movimentação será baseada na gravidade, na inclinação da pista e nas propriedades físicas do veículo.

O objetivo é construir um carrinho capaz de percorrer a maior distância possível e alcançar a linha de chegada.

### Construção

Os jogadores poderão utilizar praticamente qualquer objeto disponível no catálogo.

Entretanto, não poderão utilizar motores ou componentes de propulsão.

O carrinho poderá utilizar:

- Rodas.
- Esteiras.
- Objetos que funcionem como apoio.
- Estruturas metálicas.
- Madeira.
- Objetos domésticos.
- Peças industriais.
- Materiais improvisados.

### Limites

A construção será limitada por:

- Peso total.
- Quantidade de peças.
- Quantidade de conexões.

Não haverá custo individual por peça.

### Início da corrida

Todos os jogadores iniciarão na mesma rampa, com a mesma inclinação e velocidade inicial.

O veículo começará a descer pela gravidade.

### Física

O comportamento será mais livre e dependerá de:

- Peso.
- Atrito.
- Rodas.
- Formato do carrinho.
- Distribuição de massa.
- Resistência dos componentes.
- Impactos.

A direção será física e poderá provocar instabilidade.

Todos os carrinhos terão freio padrão.

### Colisões e destruição

As colisões entre jogadores serão livres.

Peças poderão se desprender conforme os impactos e a resistência dos materiais.

A perda de componentes poderá comprometer gradualmente o funcionamento do carrinho.

### Tentativas

Cada jogador terá duas tentativas por partida.

As tentativas serão consecutivas, sem reconstrução do veículo entre elas.

A pontuação utilizará somente a melhor distância alcançada nas duas tentativas.

### Linha de chegada

Ao cruzar a linha de chegada, a tentativa daquele jogador será encerrada imediatamente.

### Classificação

A classificação deverá seguir esta ordem:

1. Jogadores que cruzaram a linha de chegada ficam à frente dos que não cruzaram.
2. A distância percorrida será utilizada como critério seguinte.
3. O tempo será utilizado como último critério de desempate.

A eliminação ocorrerá quando o veículo não puder mais se movimentar.

Também será eliminado quando ficar imóvel durante 30 segundos.

Desconexões serão consideradas eliminações.

A perda de peças isoladamente não deverá eliminar o jogador.

---

# 5. SISTEMA DE CONSTRUÇÃO

A construção será um dos principais sistemas do jogo e deverá receber prioridade máxima no desenvolvimento.

O objetivo é proporcionar liberdade criativa sem comprometer a estabilidade dos servidores.

## 5.1. Locais de construção

Existirão dois ambientes:

**Garagem pessoal**
- Individual.
- Espaço limitado.
- Utilizada para criar projetos e salvar veículos.
- Visualização tridimensional dos projetos.

**Oficina da partida**
- Compartilhada.
- Os jogadores poderão observar as construções uns dos outros.
- Cada jogador construirá seu próprio veículo.
- O jogador responsável pela construção será o único autorizado a dirigir seu veículo.

## 5.2. Liberdade de posicionamento

O sistema permitirá posicionamento completamente livre.

O jogador poderá:

- Mover objetos.
- Rotacionar em todos os eixos.
- Ajustar posicionamento.
- Duplicar peças.
- Selecionar múltiplos objetos.
- Agrupar peças.
- Remover peças individualmente.
- Remover grupos.
- Desfazer ações.
- Refazer ações.

Também haverá sistema de encaixe automático e alinhamento inteligente.

O encaixe não deverá limitar a construção livre.

## 5.3. Ferramentas de conexão

As conexões serão feitas por ferramentas visuais.

Exemplos:

- Solda.
- Parafusos.
- Conectores.
- Conexões físicas.
- Conexões automáticas.

O sistema deverá permitir combinações entre peças de maneira intuitiva.

Caso uma peça não possa ser conectada, exibir um aviso visual.

## 5.4. Catálogo

> Categorias alteradas na versão 1.5. Ver docs/PENDENCIAS.md.

O catálogo será organizado pela origem dos objetos, não somente pela função.

Categorias iniciais sugeridas:

- Objetos domésticos.
- Sucata industrial.
- Componentes automotivos.
- Materiais de construção.
- Objetos diversos.

O catálogo deverá possuir:

- Pesquisa.
- Filtros.
- Favoritos.
- Pré-visualização.
- Informações das peças.
- Indicação de raridade.
- Indicação de atributos físicos.
- Indicação de disponibilidade.

O catálogo inicial deverá possuir entre 50 e 100 peças.

Novas peças serão adicionadas por atualizações.

## 5.5. Materiais e propriedades físicas

Cada peça deverá possuir propriedades físicas próprias.

Considerar:

- Peso.
- Resistência.
- Atrito.
- Dureza.
- Elasticidade, quando aplicável.
- Resistência a impactos.
- Comportamento de deformação.
- Capacidade de conexão.

Materiais diferentes deverão produzir resultados diferentes.

## 5.6. Destruição

Os componentes poderão:

- Quebrar.
- Desprender.
- Perder funcionalidade.
- Deformar.
- Ser destruídos.

A destruição deverá ser proporcional aos impactos e à resistência das peças.

Quando necessário, peças destruídas poderão simplesmente desaparecer, evitando simulações excessivamente pesadas.

O veículo perderá desempenho gradualmente conforme seus componentes forem danificados.

---

# 6. LIMITES DE CONSTRUÇÃO E DESEMPENHO

A liberdade de construção não significa ausência de limites técnicos.

O sistema deverá controlar:

- Quantidade de peças.
- Peso total.
- Quantidade de conexões.
- Complexidade física.
- Quantidade de componentes ativos.
- Custo de processamento.

Os limites poderão ser ajustados conforme o desempenho do servidor.

A implementação deverá evitar que um veículo extremamente complexo prejudique toda a partida.

Quando um limite for atingido, informar claramente o jogador.

Os limites deverão ser configuráveis e não espalhados desnecessariamente pelo código.

---

# 7. GARAGEM E PROJETOS

Cada jogador terá uma garagem pessoal.

## 7.1. Espaços iniciais

O jogador começará com cinco espaços para projetos.

Expansões poderão ser adquiridas utilizando:

- Sucata.
- Robux.

## 7.2. Salvamento

Os projetos serão salvos automaticamente.

Também será possível criar versões manuais.

As modificações realizadas durante uma partida poderão ser salvas como um novo projeto, sem alterar o original.

## 7.3. Organização

A garagem apresentará uma lista simples contendo:

- Nome do veículo.
- Imagem de pré-visualização.
- Informações básicas.
- Opções de gerenciamento.

Os projetos terão visualização tridimensional em uma área de exposição da garagem.

## 7.4. Carregamento

Antes de entrar em uma partida, o jogador poderá selecionar um projeto salvo.

Durante os cinco minutos de construção, poderá carregar outro projeto ou modificar o atual.

## 7.5. Compartilhamento

Será possível:

- Compartilhar projetos diretamente com amigos.
- Publicar projetos publicamente.
- Visualizar projetos compartilhados.

Projetos publicados deverão passar por validações e mecanismos de moderação.

## 7.6. Lixeira

Projetos excluídos serão enviados para uma lixeira.

O jogador poderá recuperá-los.

## 7.7. Projetos iniciais

O jogo disponibilizará projetos básicos gratuitos para ajudar jogadores iniciantes.

---

# 8. MAPAS E AMBIENTES

O lançamento contará com três mapas principais.

## 8.1. Ferro-velho

Ambiente industrial com sucata, estruturas metálicas, veículos abandonados, máquinas e obstáculos.

## 8.2. Litoral

Ambiente costeiro com água, estruturas portuárias, terrenos variados e obstáculos.

## 8.3. Região montanhosa

Ambiente com montanhas, descidas, curvas, terrenos irregulares e estruturas.

## 8.4. Estrutura dos mapas

Todos os mapas deverão estar disponíveis nos dois modos.

Poderão existir:

- Percursos fechados.
- Percursos lineares.
- Áreas abertas.
- Rotas alternativas.
- Atalhos.
- Obstáculos.
- Plataformas.
- Rampas.
- Pontes.
- Elevadores.
- Passagens.
- Mecanismos.

Cada mapa inicial terá uma pista principal e algumas variações.

## 8.5. Geração procedural

Cada partida poderá apresentar configurações diferentes.

A geração procedural deverá modificar:

- Traçados.
- Obstáculos.
- Rotas alternativas.
- Atalhos.
- Elementos do cenário.

Os mapas serão selecionados aleatoriamente.

A geração deverá respeitar regras de validação para impedir pistas impossíveis, inacessíveis ou injustas.

A dificuldade deverá permanecer semelhante entre os mapas.

Não haverá checkpoints.

A duração média desejada das corridas será de 5 a 8 minutos.

## 8.6. Eventos ambientais

Os eventos ambientais incluirão:

- Desabamentos.
- Explosões.
- Estruturas caindo.

Poderão causar:

- Danos.
- Alterações no terreno.
- Mudanças na trajetória.
- Desprendimento de peças.
- Eliminação de veículos.

Os eventos poderão ter escala pequena, média ou grande.

Cada corrida terá um evento principal, além de eventos especiais raros.

A frequência geral será moderada.

Os jogadores deverão receber avisos visuais, sonoros e ambientais.

Os eventos deverão afetar todos os participantes de maneira equivalente, considerando as diferenças físicas dos veículos.

Os elementos destruídos permanecerão destruídos até o término da partida.

---

# 9. ESTRUTURA DAS PARTIDAS

Cada partida seguirá quatro fases.

## 9.1. Lobby

Os jogadores aguardam, formam grupos, selecionam modos e acessam atividades.

## 9.2. Construção

Duração fixa de cinco minutos.

Os jogadores poderão:

- Construir.
- Carregar projetos.
- Modificar veículos.
- Conectar componentes.
- Testar os veículos diretamente nas pistas.

Não haverá fase separada de testes.

## 9.3. Corrida

Todos os participantes iniciam a competição.

No Motorized, vence quem cruzar primeiro a chegada.

No Scrap Cart, serão realizadas duas tentativas e considerada a melhor distância, com classificação priorizando quem cruzou a chegada.

Não haverá limite de tempo geral de corrida.

A partida será encerrada quando todos os jogadores tiverem terminado ou sido eliminados.

A regra de eliminação por imobilidade de 30 segundos será aplicada.

Desconexões serão consideradas eliminações.

## 9.4. Resultados

Exibir um painel simples contendo:

- Colocação.
- Distância.
- Tempo.
- Informações relevantes da partida.

Após a apresentação dos resultados, entregar as recompensas.

O jogador poderá:

- Repetir.
- Trocar de modo.
- Retornar ao lobby.

---

# 10. LOBBY E MULTIPLAYER

O jogo possuirá um lobby principal tridimensional.

O lobby deverá incluir:

- Lojas.
- Garagens.
- Áreas sociais.
- Área de testes de veículos.
- Atividades.
- Painéis informativos.

## 10.1. Servidores

Existirá:

- Um servidor principal de lobby.
- Servidores separados para cada partida.

O lobby poderá comportar até 20 jogadores.

Cada partida poderá comportar até 12 jogadores.

## 10.2. Matchmaking

O sistema deverá oferecer:

- Partidas rápidas.
- Salas privadas.
- Convites.
- Grupos antes do matchmaking.

Partidas rápidas deverão agrupar jogadores por nível de experiência.

Partidas incompletas poderão iniciar após um período de espera, mesmo sem atingir a capacidade máxima.

## 10.3. Salas privadas

O anfitrião poderá:

- Selecionar o modo.
- Escolher o mapa.
- Definir o limite de jogadores.
- Configurar regras disponíveis.
- Convidar jogadores.
- Permitir acesso por código.
- Permitir entrada de amigos.

## 10.4. Amigos e grupos

Implementar:

- Lista de amigos.
- Convites.
- Entrada na sessão de amigos.
- Formação de grupos.
- Visualização dos amigos jogando por modo.

## 10.5. Crossplay

PC e dispositivos móveis poderão jogar juntos.

Disponibilizar preferência de plataforma quando possível.

## 10.6. Desconexões

Quando um jogador desconectar, os demais deverão continuar normalmente.

O jogador desconectado será considerado eliminado da partida.

---

# 11. PROGRESSÃO

O jogo terá um sistema de progressão geral.

## 11.1. Nível

Um único nível para toda a conta.

O nível será ilimitado, sem limite máximo definido.

## 11.2. Experiência

O jogador ganhará experiência por:

- Participar de partidas.
- Completar objetivos.
- Realizar atividades.
- Cumprir desafios.

## 11.3. Recompensas

As recompensas incluirão:

- Títulos.
- Emblemas.
- Itens.
- Cosméticos.
- Peças.
- Desbloqueios.
- Outros conteúdos.

Haverá recompensas em cada nível e recompensas especiais em marcos de progressão.

## 11.4. Missões

Implementar:

- Missões diárias.
- Missões semanais.
- Missões especiais.
- Missões sazonais em atualizações futuras.

As missões deverão ser simples, repetíveis quando aplicável e atualizadas periodicamente.

## 11.5. Conquistas

O sistema terá:

- Categorias.
- Níveis.
- Etapas progressivas.
- Recompensas.

---

# 12. ECONOMIA INTERNA

O jogo terá três recursos principais.

## 12.1. Sucata

Moeda gratuita.

Obtida por:

- Participação em corridas.
- Desempenho.
- Objetivos.
- Desafios.
- Conquistas.
- Missões.
- Eventos.

Utilizada para adquirir peças, cosméticos, expansões e caixas.

Duplicatas de itens poderão ser convertidas em Sucata no lançamento.

O valor de conversão por categoria e raridade ainda deverá ser definido.

## 12.2. Núcleos

Moeda premium.

Obtida exclusivamente por compras com Robux.

Utilizada para adquirir itens e produtos disponibilizados na loja.

## 12.3. Tokens de eventos

Moedas específicas de eventos.

Utilizadas em recompensas e conteúdos relacionados aos respectivos eventos.

## 12.4. Economia

O sistema deverá monitorar:

- Quantidade de moedas geradas.
- Quantidade de moedas gastas.
- Inflação.
- Comportamentos suspeitos.
- Conversões de duplicatas.
- Compras.
- Recompensas.
- Distribuição de itens.

A economia deverá ser configurável para permitir ajustes sem reescrever os sistemas.

---

# 13. CAIXAS E RECOMPENSAS ALEATÓRIAS

O jogo terá caixas temáticas.

Poderão ser obtidas jogando ou compradas com Sucata e Núcleos, conforme as permissões aplicáveis.

## 13.1. Conteúdos

As caixas poderão conter:

- Cosméticos.
- Peças funcionais.
- Efeitos.
- Itens de personalização.

## 13.2. Raridades

As raridades serão:

1. Comum.
2. Incomum.
3. Rara.
4. Épica.
5. Lendária.
6. Mítica.

## 13.3. Temas

As caixas poderão ser organizadas por:

- Categoria de item.
- Evento.
- Progressão.

## 13.4. Probabilidades

Sempre apresentar:

- Conteúdos possíveis.
- Probabilidades numéricas.
- Informações de raridade.

Cada abertura será independente.

Não haverá sistema de garantia progressiva de item raro.

A abertura terá animação, com opção de abertura rápida para ignorar a animação.

## 13.5. Duplicatas

No lançamento, duplicatas poderão ser convertidas em Sucata.

Não haverá negociação ou troca de duplicatas entre jogadores.

## 13.6. Política do Roblox

Consultar PolicyService para verificar as restrições individuais de cada jogador.

Bloquear compras de caixas pagas quando houver restrições.

Quando uma caixa paga estiver bloqueada, disponibilizar alternativa gratuita ou compra direta dos itens, quando permitida.

Não permitir contornar as restrições por outras interfaces, pacotes ou mecanismos de compra.

A implementação deverá seguir as políticas vigentes do Roblox.

---

# 14. LOJA E MONETIZAÇÃO

Todas as compras estarão concentradas em uma loja principal.

A loja terá:

- Cosméticos.
- Peças funcionais.
- Pacotes.
- Game Passes.
- Núcleos.
- Caixas.
- Ofertas especiais.
- Promoções temporárias.

## 14.1. Peças funcionais

Poderão ser compradas:

- Individualmente.
- Em pacotes.
- Por aceleração de desbloqueios.

As peças funcionais também deverão possuir caminhos de desbloqueio jogando.

Peças raras poderão ter atributos diferenciados e ser mais fortes, mas o equilíbrio competitivo deverá ser testado.

## 14.2. Developer Products

Os Developer Products serão destinados exclusivamente a:

- Pacotes de Núcleos.
- Pacotes de moedas.

A composição exata dos pacotes e quais moedas estarão disponíveis para compra deverão ser configuradas posteriormente.

## 14.3. Game Passes

Os Game Passes oferecerão:

- Cosméticos.
- Espaços extras de garagem.
- Conveniências.

## 14.4. Promoções

A loja deverá oferecer:

- Ofertas personalizadas.
- Eventos promocionais.
- Pacotes temporários.

## 14.5. Rotação

A loja terá produtos rotativos semanalmente.

Também haverá:

- Pacotes para iniciantes.
- Pacotes temáticos.
- Ofertas especiais.

## 14.6. Núcleos

Disponibilizar pacotes com quantidades fixas de Núcleos e ofertas promocionais temporárias.

## 14.7. Mercado entre jogadores

O mercado global não fará parte do lançamento inicial.

Está previsto para a primeira grande atualização após o lançamento.

Quando implementado, permitirá comercialização de:

- Cosméticos.
- Peças funcionais.
- Veículos completos.
- Projetos.

A moeda utilizada será exclusivamente Sucata.

O vendedor poderá definir preços livremente.

O sistema apresentará valores sugeridos conforme o mercado.

Existirá taxa percentual sobre as vendas.

As negociações terão:

- Confirmação dupla.
- Histórico de transações.
- Detecção de fraudes.
- Imagem do item.
- Descrição.
- Raridade.
- Preço.
- Filtros e categorias.

Não haverá restrições adicionais além das regras gerais do jogo e da plataforma.

O sistema deverá monitorar movimentações suspeitas sem bloquear automaticamente transações legítimas.

---

# 15. PERSONALIZAÇÃO DE PERSONAGENS E VEÍCULOS

## 15.1. Personagens

Utilizar avatares padrão do Roblox, compatíveis com R6 e R15.

O estilo visual dos personagens será cartoon exagerado.

Permitir personalização completa:

- Roupas.
- Acessórios.
- Corpo.
- Rosto.
- Animações.
- Efeitos.
- Emotes.

Permitir utilização de itens de avatar compatíveis com o Roblox.

## 15.2. Animações

Criar animações contextuais exageradas.

Exemplos:

- Reações a colisões.
- Quedas.
- Explosões.
- Vitória.
- Derrota.
- Reações engraçadas.

Implementar coleção de emotes, atalhos e roda de emotes.

## 15.3. Identificação

Os jogadores poderão ser identificados por:

- Nome.
- Título.
- Nível.
- Modo.

## 15.4. Veículos

Criar editor completo de personalização.

Permitir:

- Pintura personalizada.
- Padrões criados pelos jogadores.
- Aparência de componentes.
- Efeitos visuais.
- Personalização estética.

Conteúdos personalizados deverão passar por validação e moderação apropriadas.

---

# 16. PERFIL, ESTATÍSTICAS E RANKINGS

## 16.1. Perfil

O perfil público será simples.

Exibir:

- Avatar.
- Nome.
- Nível.
- Estatísticas.

O perfil será público, sem sistema de ocultação de informações.

## 16.2. Estatísticas

Registrar:

- Vitórias.
- Derrotas.
- Corridas realizadas.
- Distância percorrida.

Não haverá histórico detalhado de partidas.

Somente estatísticas acumuladas.

## 16.3. Rankings

Existirão rankings separados por modo.

Os rankings considerarão vitórias e desempenho.

Haverá rankings:

- Globais.
- Entre amigos.

Os rankings serão apresentados em painéis do lobby, perfil e placares específicos de cada modo.

O ranking competitivo será reiniciado integralmente a cada temporada.

As estatísticas permanentes da conta deverão permanecer preservadas.

Não haverá sistema de comparação direta entre perfis de jogadores.

## 16.4. Títulos e emblemas

Poderão ser desbloqueados por:

- Níveis.
- Conquistas.
- Eventos.
- Desafios.

## 16.5. Recordes

O jogador poderá visualizar seus melhores resultados gerais.

---

# 17. INTERFACE E EXPERIÊNCIA DO USUÁRIO

A interface terá identidade visual de oficina, garagem e competição.

## 17.1. Menus

Criar menus separados para:

- Jogar.
- Garagem.
- Loja.
- Coleção.
- Perfil.
- Configurações.

## 17.2. HUD

O HUD das corridas será minimalista.

Exibir somente informações essenciais.

## 17.3. Construção

A construção terá painel lateral contendo:

- Catálogo.
- Ferramentas.
- Seleção.
- Informações das peças.
- Controles de posicionamento.

## 17.4. Garagem

Interface simples com lista de projetos e pré-visualização 3D.

## 17.5. Notificações

Notificar:

- Recompensas.
- Desbloqueios.
- Convites.
- Eventos.
- Resultados.

## 17.6. Acessibilidade

Implementar:

- Ajuste de tamanho de texto.
- Legendas.
- Opções de cores.
- Configurações de controles.

## 17.7. Interface mobile

Criar interface específica para dispositivos móveis.

Utilizar botões maiores e controles por toque.

As funções deverão ser equivalentes às disponíveis no PC, adaptando a disposição dos elementos.

A interface será fixa, sem personalização de layout pelo jogador.

---

# 18. ÁUDIO E DIREÇÃO ARTÍSTICA

## 18.1. Direção visual

Misturar realismo estilizado com humor absurdo.

Os ambientes serão detalhados.

Os objetos e veículos poderão apresentar elementos exagerados e engraçados.

Os veículos deverão ter aparência fisicamente convincente, mesmo quando forem construções absurdas.

## 18.2. Personagens

Personagens simples, com ampla personalização e animações exageradas.

## 18.3. Efeitos visuais

Utilizar efeitos coloridos e exagerados.

## 18.4. Música

Combinar músicas por ambiente e músicas dinâmicas.

Estilo principal:

- Rock.
- Música de corrida.

## 18.5. Efeitos sonoros

Criar sons conforme:

- Material.
- Velocidade.
- Colisões.
- Veículos.
- Ambiente.
- Eventos.

Os efeitos dos veículos serão simples e genéricos inicialmente.

## 18.6. Ambiente

Criar sons dinâmicos de:

- Estruturas.
- Máquinas.
- Água.
- Vento.
- Eventos ambientais.

## 18.7. Vozes

Existirá:

- Narrador.
- Anúncios das corridas.
- Reações dos personagens.
- Diálogos contextuais.

O narrador terá personalidade engraçada e exagerada.

## 18.8. Áudio espacial

Utilizar áudio tridimensional baseado na posição dos veículos e jogadores.

## 18.9. Configurações

Permitir controles independentes de volume para:

- Ambiente.
- Veículos.
- Interface.
- Vozes.

---

# 19. TUTORIAL E PRIMEIRA EXPERIÊNCIA

O tutorial será obrigatório antes de o jogador acessar as partidas.

Será um tutorial único ensinando os fundamentos da construção.

Deverá explicar:

- Como acessar o catálogo.
- Como selecionar objetos.
- Como posicionar peças.
- Como rotacionar.
- Como conectar componentes.
- Como criar uma estrutura básica.
- Como salvar um projeto.
- Como iniciar uma partida.

O tutorial deverá ser prático e interativo.

Não criar uma sequência excessivamente longa.

O objetivo é ensinar o suficiente para que o jogador consiga participar de sua primeira partida.

---

# 20. CENTRAL DE AJUDA E SUPORTE

Implementar uma central de ajuda dentro do jogo.

A central deverá possuir:

- Perguntas frequentes.
- Instruções básicas.
- Orientações sobre construção.
- Explicações sobre economia.
- Informações sobre partidas.
- Suporte.

Também existirão canais externos de feedback.

---

# 21. SEGURANÇA, MODERAÇÃO E ANTI-CHEAT

## 21.1. Comunicação

Implementar:

- Chat de texto.
- Mensagens rápidas.
- Comunicação por voz, quando suportada pelo Roblox.

## 21.2. Denúncias

Permitir denúncias de:

- Jogadores.
- Construções.
- Mensagens.
- Negociações, quando o sistema de mercado for implementado.

Integrar os mecanismos disponíveis do Roblox.

## 21.3. Construções

A liberdade de construção será ampla.

Implementar verificações automáticas básicas e permitir denúncias.

A moderação deverá respeitar as regras da plataforma.

## 21.4. Anti-cheat

Criar sistema avançado de detecção para:

- Movimentação.
- Velocidade.
- Construção.
- Economia.
- Inventário.
- Compras.
- Resultados.

Ações importantes deverão ser validadas pelo servidor.

Não confiar exclusivamente em verificações realizadas pelo cliente.

## 21.5. Penalidades

As punições poderão incluir:

- Advertências.
- Suspensões temporárias.
- Banimentos permanentes.

Não haverá sistema próprio de recurso contra punições.

## 21.6. AFK

Jogadores inativos serão removidos automaticamente após um período de inatividade.

O tempo exato ainda deverá ser definido.

## 21.7. Perfil

Os dados do perfil serão públicos.

## 21.8. Administração

Existirão funções diferentes para:

- Moderadores.
- Administradores.
- Proprietário.

Registrar ações administrativas importantes.

---

# 22. PAINEL ADMINISTRATIVO

O projeto deverá possuir um painel administrativo dentro do Roblox e um painel externo acessado pelo navegador.

## 22.1. Jogadores

Permitir visualizar:

- Perfil.
- Inventário.
- Transações.
- Atividade.
- Denúncias.
- Comportamentos suspeitos.

## 22.2. Economia

Permitir:

- Monitorar moedas.
- Visualizar movimentações.
- Detectar transações suspeitas.
- Corrigir dados.
- Administrar recompensas.

## 22.3. Partidas

Permitir acompanhar:

- Partidas em andamento.
- Desempenho.
- Falhas.
- Comportamento dos jogadores.

## 22.4. Métricas

Monitorar:

- Jogadores.
- Economia.
- Monetização.
- Desempenho técnico.
- Comportamento.

## 22.5. Alertas

Sistema de notificações configuráveis com prioridades.

## 22.6. Controle administrativo

Permitir administrar:

- Economia.
- Inventário.
- Eventos.
- Mapas.
- Configurações.
- Recompensas.
- Conteúdos.

## 22.7. Auditoria

Registrar:

- Administrador responsável.
- Data e horário.
- Ação realizada.
- Alterações efetuadas.

## 22.8. Segurança do painel externo

Utilizar autenticação, permissões por função e comunicação segura.

Ações sensíveis deverão ser registradas.

---

# 23. ARQUITETURA TÉCNICA

A arquitetura deverá ser avançada, modular e preparada para expansão.

Utilizar:

- Services.
- Modules.
- Componentes reutilizáveis.
- Responsabilidades bem definidas.
- Comunicação centralizada.

## 23.1. Servidores

Utilizar um servidor principal para o lobby.

Cada partida ocorrerá em servidor separado.

## 23.2. Cliente e servidor

**Cliente:**
- Controles.
- Interface.
- Câmera.
- Apresentação visual.
- Efeitos locais.
- Interações visuais.

**Servidor:**
- Regras das partidas.
- Economia.
- Inventário.
- Salvamento.
- Compras.
- Validação de movimentação.
- Validação de resultados.
- Segurança.

O cliente poderá executar tarefas de apresentação e controles, mas não deverá controlar a verdade de informações importantes.

## 23.3. Comunicação

Criar camada centralizada de comunicação entre cliente e servidor.

Essa camada deverá:

- Validar solicitações.
- Controlar frequência.
- Verificar permissões.
- Impedir requisições indevidas.
- Registrar erros relevantes.

## 23.4. Física

Utilizar a física padrão do Roblox como base, com controladores personalizados para veículos.

Não desenvolver um motor físico totalmente independente.

Os controladores deverão respeitar as propriedades físicas das peças.

## 23.5. Sincronização de rede

Implementar:

- Controle de Network Ownership.
- Validação de movimento.
- Sincronização otimizada.
- Redução de atualizações desnecessárias.

## 23.6. Persistência

Separar os dados por sistemas:

- Inventário.
- Garagem.
- Moedas.
- Progressão.
- Estatísticas.

Os dados deverão possuir estruturas compactas e versionadas.

## 23.7. Carregamento

Antes da partida, carregar somente:

- Mapa escolhido.
- Pista e variações selecionadas.
- Recursos essenciais.
- Objetos necessários.
- Recursos do modo selecionado.
- Elementos necessários aos jogadores.

Não carregar antecipadamente todos os mapas e recursos do jogo.

## 23.8. Falhas

Criar sistema de:

- Logs.
- Monitoramento.
- Recuperação automática quando possível.
- Alertas administrativos.
- Tratamento de falhas de servidor.

Caso um servidor de partida falhe, encerrar a partida com segurança, salvar os dados válidos e conceder compensações quando aplicável.

## 23.9. Atualizações

A arquitetura deverá permitir adicionar:

- Mapas.
- Peças.
- Sistemas.
- Eventos.
- Funcionalidades.

Sem exigir reescrita dos sistemas existentes.

---

# 24. SALVAMENTO, BACKUPS E SEGURANÇA DOS DADOS

## 24.1. Salvamento

Salvar automaticamente em momentos importantes e periodicamente.

## 24.2. Backups

Criar backups automáticos com histórico de versões.

## 24.3. Corrupção

Se dados forem corrompidos:

1. Tentar recuperação automática.
2. Utilizar a última versão válida.
3. Registrar detalhadamente o problema.
4. Alertar administradores.

## 24.4. Perdas confirmadas

Permitir recuperação administrativa de dados e itens.

## 24.5. Migração

Implementar migração automática entre versões de dados.

Validar estruturas e manter compatibilidade.

## 24.6. Proteção

Implementar validação no servidor, registros e proteção contra alterações indevidas.

## 24.7. Privacidade

Permitir consulta e gerenciamento dos dados disponíveis ao jogador, respeitando as capacidades e regras da plataforma.

---

# 25. PROCESSAMENTO DE COMPRAS

Utilizar as ferramentas oficiais de compra do Roblox.

O sistema deverá garantir que compras sejam entregues de forma segura.

Cada compra deverá ser identificada por seu PurchaseId.

## 25.1. Fluxo obrigatório

1. Receber a confirmação da compra.
2. Verificar se o PurchaseId já foi processado.
3. Registrar a compra.
4. Salvar a recompensa de maneira persistente.
5. Confirmar a compra ao Roblox somente depois da entrega bem-sucedida.

Se ocorrer uma falha, não confirmar indevidamente a entrega.

Permitir recuperação automática e nova tentativa.

O sistema deverá impedir entregas duplicadas.

Registrar operações e erros importantes.

---

# 26. DESENVOLVIMENTO E FERRAMENTAS

## 26.1. Ambiente

Utilizar exclusivamente o Roblox Studio como ambiente principal de desenvolvimento e edição.

## 26.2. Linguagem

Utilizar Luau padrão.

## 26.3. Versionamento

Utilizar Git e GitHub.

O fluxo será:

1. Desenvolver e editar scripts no Roblox Studio.
2. Utilizar a Sincronização de Script nativa do Studio.
3. Sincronizar os arquivos com uma pasta local.
4. Utilizar GitHub Desktop para gerenciar commits.
5. Enviar versões para o repositório remoto no GitHub.

Não utilizar outro editor como ambiente principal de programação.

## 26.4. Inteligência artificial

A IA será a principal assistente de desenvolvimento.

A implementação será supervisionada pelo responsável pelo projeto.

A IA deverá explicar alterações importantes e não modificar funcionalidades aprovadas sem autorização.

## 26.5. Recursos e modelos

Priorizar recursos nativos do Roblox.

Utilizar modelos externos somente quando necessário e após verificar sua qualidade e segurança.

## 26.6. Documentação

Manter documentação técnica completa contendo:

- Arquitetura.
- Módulos.
- Responsabilidades.
- Sistemas.
- Funcionamento.
- Configurações.
- Operação.
- Instruções de desenvolvimento.

## 26.7. Testes

Realizar testes diretamente no Roblox Studio.

Desenvolver módulos progressivamente e integrá-los continuamente.

---

# 27. TESTES E QUALIDADE

O desenvolvimento deverá contar com:

- Testes automatizados.
- Testes manuais.
- Testes de integração.

## 27.1. Sistemas prioritários

Dar prioridade aos testes de:

1. Construção.
2. Física.
3. Partidas.
4. Economia.
5. Salvamento.

## 27.2. Desempenho

Executar testes de estresse com:

- Muitos jogadores.
- Veículos complexos.
- Limites de construção.
- Muitas conexões.
- Diferentes dispositivos.
- Cenários extremos.

## 27.3. Erros

Todos os erros relevantes deverão ser:

- Registrados.
- Classificados por prioridade.
- Acompanhados.
- Corrigidos.
- Testados novamente.

## 27.4. Beta

Realizar beta fechado obrigatório com equipe interna e convidados selecionados.

Corrigir problemas identificados antes da publicação pública.

## 27.5. Critérios de lançamento

Antes do lançamento público, validar completamente:

- Estabilidade.
- Desempenho.
- Segurança.
- Economia.
- Experiência dos jogadores.

Se uma atualização causar problemas graves, desativar temporariamente o recurso problemático.

---

# 28. MÉTRICAS E TELEMETRIA

Implementar monitoramento completo.

Registrar:

- Estatísticas dos jogadores.
- Partidas.
- Economia.
- Monetização.
- Comportamentos.
- Desempenho técnico.

Não haverá histórico detalhado de partidas disponível no perfil do jogador, mas o sistema administrativo poderá manter métricas e registros técnicos necessários.

A coleta deverá respeitar as regras de privacidade aplicáveis.

---

# 29. ESCOPO DO LANÇAMENTO INICIAL — MVP

O MVP deverá incluir os dois modos de jogo completos.

Não lançar apenas o Motorized.

Embora o desenvolvimento comece pelo Motorized, o Scrap Cart também deverá estar implementado antes do beta.

## 29.1. Conteúdos obrigatórios

- Motorized.
- Scrap Cart.
- Sistema de construção.
- Catálogo inicial de 50 a 100 peças.
- Três mapas.
- Uma pista principal por mapa.
- Algumas variações de cada pista.
- Lobby.
- Garagem.
- Projetos salvos.
- Progressão.
- Economia.
- Loja.
- Personalização.
- Partidas rápidas.
- Salas privadas.
- Salvamento.
- Segurança.
- Painel administrativo.
- Tutorial obrigatório.
- Central de ajuda.
- Testes completos.

## 29.2. Funcionalidades fora do lançamento

Não incluir no MVP:

- Mercado global entre jogadores.
- Trocas entre jogadores.
- Temporadas completas.
- Conteúdos sazonais.

Esses recursos deverão ser desenvolvidos em atualizações futuras.

As caixas e duplicatas, no lançamento, deverão seguir as regras de conversão em Sucata estabelecidas anteriormente.

---

# 30. ROADMAP DE DESENVOLVIMENTO

O desenvolvimento deverá ocorrer em pequenas etapas, com entregas funcionais e testes frequentes.

A sequência deverá respeitar as dependências técnicas.

## Fase 1 — Preparação do projeto

- Criar projeto no Roblox Studio.
- Configurar estrutura inicial.
- Definir padrões de código.
- Configurar sincronização de scripts.
- Criar repositório GitHub.
- Criar documentação inicial.
- Preparar estrutura de serviços e módulos.

## Fase 2 — Protótipo de construção

Prioridade máxima.

Implementar:

- Área de construção.
- Catálogo provisório.
- Posicionamento livre.
- Rotação.
- Seleção.
- Duplicação.
- Remoção.
- Conexões.
- Limites básicos.

O resultado deverá permitir construir um veículo simples.

## Fase 3 — Física e veículos

Implementar:

- Física dos componentes.
- Peso.
- Resistência.
- Rodas.
- Motores.
- Conexões funcionais.
- Aceleração.
- Direção.
- Freio.
- Danos.
- Desprendimento de peças.

O primeiro objetivo é conseguir construir e dirigir um veículo funcional.

## Fase 4 — Modo Motorized

Implementar:

- Motores elétricos.
- Motores a combustão.
- Rodas.
- Hélices.
- Propulsores.
- Veículos terrestres.
- Veículos aquáticos.
- Veículos voadores.
- Controles adaptativos.

## Fase 5 — Estrutura das partidas

Implementar:

- Lobby.
- Construção de cinco minutos.
- Início da corrida.
- Linha de chegada.
- Eliminação.
- Resultados.
- Recompensas.

## Fase 6 — Modo Scrap Cart

Implementar:

- Rampa de largada.
- Gravidade.
- Carrinhos sem motores.
- Física de peso e atrito.
- Direção.
- Freio.
- Duas tentativas.
- Distância.
- Classificação.
- Eliminação por imobilidade.

## Fase 7 — Mapas e eventos

Implementar os três mapas iniciais.

Criar:

- Pistas.
- Rotas alternativas.
- Atalhos.
- Obstáculos.
- Geração procedural.
- Eventos ambientais.
- Eventos especiais.

## Fase 8 — Garagem e projetos

Implementar:

- Garagem pessoal.
- Salvamento.
- Carregamento.
- Pré-visualização 3D.
- Edição.
- Versões.
- Lixeira.
- Compartilhamento.

## Fase 9 — Progressão e economia

Implementar:

- Níveis.
- Experiência.
- Sucata.
- Núcleos.
- Tokens.
- Missões.
- Conquistas.
- Desbloqueios.
- Recompensas.

## Fase 10 — Monetização

Implementar:

- Loja.
- Developer Products.
- Game Passes.
- Caixas.
- Probabilidades.
- PolicyService.
- Processamento de compras.
- Recuperação de compras.
- Promoções.

## Fase 11 — Interface e social

Implementar:

- Interface principal.
- HUD.
- Interface de construção.
- Interface da garagem.
- Perfil.
- Lista de amigos.
- Grupos.
- Convites.
- Salas privadas.
- Central de ajuda.

## Fase 12 — Segurança e administração

Implementar:

- Anti-cheat.
- Denúncias.
- Moderação.
- Painel administrativo.
- Logs.
- Métricas.
- Auditoria.
- Recuperação de dados.

## Fase 13 — Testes e otimização

Realizar testes automatizados, manuais, de integração e estresse.

Testar PC e dispositivos móveis.

Corrigir erros e validar os sistemas.

## Fase 14 — Beta fechado

Liberar para equipe interna e convidados selecionados.

Coletar feedback.

Corrigir problemas.

Validar os critérios de lançamento.

## Fase 15 — Lançamento público

Publicar o jogo quando todos os requisitos obrigatórios estiverem validados.

---

# 31. ATUALIZAÇÕES FUTURAS

A arquitetura deverá permitir expansão sem reescrever os sistemas principais.

Planejar atualizações com:

- Novas peças.
- Novos mapas.
- Novos veículos.
- Novos eventos.
- Novas missões.
- Novos cosméticos.
- Novas caixas.
- Novas personalizações.
- Temporadas.
- Mercado global.
- Negociação entre jogadores.
- Novos sistemas.

As atualizações serão publicadas quando houver conteúdo pronto.

Não existe calendário fixo obrigatório de atualização.

Eventos especiais serão configurados diretamente pela equipe de desenvolvimento.

Manter um roadmap completo, com prioridades, dependências e previsão de implementação.

---

# 32. PENDÊNCIAS QUE NÃO DEVEM SER INVENTADAS

As informações abaixo ainda não foram definidas com precisão.

Não inventar valores definitivos. Utilizar configurações provisórias somente quando forem indispensáveis para um protótipo, deixando claro que precisam de aprovação.

| Pendência | Informação necessária |
|---|---|
| Conversão de duplicatas | Quantidade de Sucata por categoria e raridade |
| Developer Products | Definir se pacotes de moedas incluem Sucata além de Núcleos |
| AFK | Tempo exato para remoção de jogadores inativos |
| Scrap Cart | Confirmar se a segunda tentativa continua disponível após cruzar a chegada na primeira |
| Corridas sem conclusão | Regra para veículos que continuam se movendo, mas não conseguem chegar |
| Partidas sem limite de tempo | Política para situações excepcionais em que a corrida nunca termina |
| Mercado futuro | Percentual da taxa de venda |
| Economia | Preços dos itens, pacotes e recompensas |
| Construção | Limites numéricos iniciais de peças, peso e conexões |
| Monetização | Preços definitivos em Robux |
| Catálogo | Atributos e valores específicos de cada peça |

Essas pendências não impedem a criação do protótipo, desde que sejam tratadas corretamente e não sejam apresentadas como decisões definitivas.

---

# 33. REQUISITOS DE QUALIDADE DO CÓDIGO

Todo código desenvolvido deverá seguir estas regras:

1. Utilizar nomes claros para variáveis, funções, módulos e serviços.
2. Separar responsabilidades.
3. Evitar scripts gigantes.
4. Evitar duplicação desnecessária.
5. Criar configurações centralizadas.
6. Validar dados recebidos.
7. Tratar erros.
8. Implementar logs úteis.
9. Documentar sistemas complexos.
10. Evitar dependências circulares.
11. Otimizar operações frequentes.
12. Evitar cálculos físicos desnecessários.
13. Manter compatibilidade com atualizações futuras.
14. Testar cada módulo antes de integrá-lo.

Criar sistemas reutilizáveis quando fizer sentido.

Não criar abstrações excessivamente complexas sem necessidade.

---

# 34. REQUISITOS DE DESEMPENHO

O desempenho é um dos principais fatores de sucesso do Scrap Racing.

O jogo poderá ter até 12 jogadores por partida, cada um com veículos construídos livremente.

Portanto, a arquitetura deverá considerar desde o início:

- Limites de peças.
- Limites de conexões.
- Controle de física.
- Sincronização.
- Network Ownership.
- Redução de cálculos.
- Otimização de colisões.
- Destruição controlada.
- Carregamento específico por partida.
- Gerenciamento de memória.
- Otimização para dispositivos móveis.

O objetivo é atingir aproximadamente 60 FPS em dispositivos compatíveis, aceitando reduções em equipamentos mais fracos.

Não sacrificar a estabilidade geral para permitir construções tecnicamente inviáveis.

---

# 35. REQUISITOS DE SEGURANÇA ECONÔMICA

Nenhuma operação importante de economia poderá depender exclusivamente do cliente.

O servidor deverá controlar:

- Saldo de Sucata.
- Saldo de Núcleos.
- Inventário.
- Desbloqueios.
- Recompensas.
- Compras.
- Conversões de duplicatas.
- Resultados.
- Entrega de itens.

Implementar proteção contra:

- Duplicação de moedas.
- Duplicação de itens.
- Compras repetidas indevidamente.
- Recompensas fraudulentas.
- Alteração de resultados.
- Movimentação impossível.
- Manipulação de inventário.

Toda operação econômica deverá ser validada e registrada.

---

# 36. DIRETRIZES SOBRE REGRAS DO ROBLOX

Antes de implementar monetização, compras aleatórias, publicidade, compartilhamento, conteúdo criado por jogadores ou outros recursos sujeitos às políticas da plataforma:

1. Consultar a documentação oficial atualizada.
2. Verificar restrições aplicáveis.
3. Verificar permissões por jogador quando necessário.
4. Implementar as limitações.
5. Registrar as verificações relevantes.
6. Não disponibilizar funcionalidades proibidas ou restritas.

Não presumir que uma mecânica é permitida somente porque tecnicamente pode ser programada.

As regras oficiais do Roblox deverão prevalecer sobre qualquer decisão de implementação.

Também não presumir que Robux recebidos representam automaticamente dinheiro disponível para saque. Qualquer conversão em dinheiro real deverá seguir os requisitos vigentes do programa oficial DevEx.

---

# 37. COMO A IA DEVERÁ CONDUZIR O DESENVOLVIMENTO

A implementação deverá seguir uma metodologia incremental.

Para cada etapa:

1. Explicar o objetivo.
2. Identificar os sistemas envolvidos.
3. Apresentar a estrutura de arquivos.
4. Explicar as dependências.
5. Implementar somente o escopo aprovado.
6. Explicar onde cada script deverá ser criado no Roblox Studio.
7. Fornecer o código completo dos arquivos necessários.
8. Explicar como testar.
9. Identificar o resultado esperado.
10. Corrigir erros encontrados.
11. Atualizar a documentação.
12. Indicar quando a etapa estiver concluída.

Não avançar para uma etapa dependente sem validar os sistemas anteriores.

## 37.1. Nível de explicação

O responsável pelo projeto poderá não possuir experiência avançada em desenvolvimento Roblox.

Portanto:

- Explicar termos técnicos.
- Não presumir conhecimento de Luau.
- Mostrar onde criar Scripts, LocalScripts e ModuleScripts.
- Explicar onde cada objeto deve ficar no Explorer.
- Apresentar instruções passo a passo.
- Evitar explicações excessivamente abstratas.
- Explicar a função dos principais trechos de código.

## 37.2. Controle das alterações

Antes de substituir um arquivo existente:

- Explicar o motivo.
- Informar o que será alterado.
- Preservar funcionalidades existentes.
- Evitar apagar sistemas que já estejam funcionando.

Ao concluir cada etapa, indicar os arquivos criados e modificados e sugerir um commit correspondente no Git.

## 37.3. Não avançar sem validação

Cada etapa deverá possuir critérios claros de conclusão.

Se um teste falhar, corrigir o problema antes de avançar.

Não considerar um sistema concluído somente porque o código foi escrito.

Ele deverá funcionar no Roblox Studio.

---

# 38. PRIMEIRA TAREFA DA IA

Após receber este documento, não comece imediatamente a programar todos os sistemas.

Primeiro, faça o seguinte:

1. Analise o documento integralmente.
2. Confirme o entendimento do conceito do Scrap Racing.
3. Organize os requisitos em sistemas e dependências.
4. Identifique as pendências que podem afetar o protótipo.
5. Apresente uma arquitetura inicial do projeto Roblox Studio.
6. Apresente uma estrutura de pastas e módulos sugerida.
7. Explique o fluxo de desenvolvimento com Roblox Studio, Sincronização de Script e GitHub Desktop.
8. Apresente a primeira etapa de implementação.

A primeira etapa prática deverá ser a preparação do projeto e a criação de um protótipo básico do sistema de construção.

O protótipo deverá permitir:

- Criar uma área de construção.
- Disponibilizar algumas peças provisórias.
- Selecionar uma peça.
- Posicionar livremente.
- Rotacionar.
- Conectar peças.
- Remover peças.
- Testar uma estrutura simples.

Não implementar ainda toda a economia, loja, progressão ou sistemas administrativos.

O objetivo inicial é validar a mecânica central do jogo.

---

# 39. OBJETIVO FINAL

O resultado deverá ser um jogo Roblox multiplayer chamado **Scrap Racing**, com dois modos de competição, construção livre de veículos, física divertida, destruição de componentes, mapas variados, progressão, economia, personalização e monetização.

O jogador deverá sentir que pode construir praticamente qualquer veículo improvisado e descobrir como ele se comportará durante uma corrida.

A experiência precisa ser divertida mesmo quando o veículo é completamente absurdo.

O projeto deverá possuir arquitetura sólida, desempenho adequado, segurança, capacidade de expansão e sistemas de monetização integrados desde o planejamento.

**A prioridade absoluta é construir uma experiência de gameplay divertida, estável e tecnicamente viável.**

Não basta que o jogo possua muitos sistemas. A construção precisa funcionar, os veículos precisam ser divertidos de controlar e as corridas precisam incentivar os jogadores a experimentar novas ideias.

Desenvolva o Scrap Racing respeitando integralmente este documento, preservando as decisões aprovadas e avançando de maneira organizada, testável e progressiva.

**FIM DO PROMPT MESTRE — SCRAP RACING**
