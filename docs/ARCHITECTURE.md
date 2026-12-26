# Arquitetura: Palco Abaixo

Visão das partes do sistema e de como se conectam. Cada parte aqui ganha uma linha em [TESTING.md](TESTING.md). Decisões difíceis de reverter viram ADR em [adr/](adr/). Telas em [../design/telas.md](../design/telas.md).

Status: aprovado em 2026-12-25 (Lucas).

## 1. Contexto
- **O que o sistema faz:** jogo de plataforma para computador. Sozinho, roda sem internet. Online, uma pessoa hospeda e até três entram. Regras no [GDD](GDD.md).
- **Quem usa e quem integra:** jogadores; Epic Online Services (EOS) para salas; um formulário externo para suporte; loja de jogos.
- **Restrições:** orçamento zero até a Steam, uma pessoa desenvolvendo, repositório público, Mac, Windows e Linux.

## 2. Partes do sistema

| Parte | Responsabilidade | Tecnologia | Pasta | Depende de | Dado sensível? |
|---|---|---|---|---|---|
| Regras | Peso, peças de cenário, vidas, fim de fase, coroa | GDScript puro, sem nó de cena | `core/` | nada | não |
| Dados das fases | Passagens, pesos, dificuldade, posição dos pedaços | Recursos `.tres` em texto | `data/` | Regras | não |
| Partida | Fases, personagens, objetos, câmera, efeitos | Cenas da Godot | `game/` | Regras, Dados, Rede | não |
| Rede | Criar e entrar em sala, transportar mensagens, avisar queda | Multiplayer da Godot, netfox, ENet, EOSG | `net/` | EOS | identificador do aparelho, IP |
| Interface | Menu, mapa, sala, HUD, cenas da história, opções | `Control`, textos em `ui/texts.csv` | `ui/` | Rede, Regras, Progresso | não |
| Progresso e opções | Ler e gravar arquivos locais, converter versão antiga | JSON e `ConfigFile` | `game/save/` | Regras | não |
| Suporte | Abrir o formulário no navegador, com jogo e versão | `OS.shell_open` | `ui/` | formulário externo | contato, só se a pessoa quiser |
| Arte e áudio | Originais e arquivos prontos | ver [ASSETS](ASSETS.md) | `art/`, `assets/` | | não |
| CI e exportação | Verificar e gerar os três builds | GitHub Actions | `.github/` | Godot | credenciais em secrets |

Não existem: servidor próprio, API, banco de dados, contas e tarefas agendadas.

### Como a fase vira imagem
- `Arena` desenha as peças e os objetos; `Player` desenha a pessoa com um `Figure` (modelo e animação).
- A animação sai do **estado mostrado** (`Player._animate`), nunca de dentro de `simulate`: a rede repete passos, e o convidado só tem o estado de quem outro computador simula.
- A aparência de cada cidade é um dado, `data/looks/<cidade>.tres` (`CityLook`): pintura do chão, mar, enfeites e bandeirinhas. `Scenery` monta; nada ali segura ninguém. Sem esse arquivo, como na fase cinza, as peças ficam cinza.
- O som segue a mesma regra: `Player.did` diz o que a pessoa fez e `LevelEffects` compara o estado da fase com o do quadro anterior. Cada computador toca uma vez, também o convidado. Todo som importante tem poeira, papel picado, aviso ou legenda junto. Perto do limite (`Balance.strain`) a peça range e treme, sem mudar regra.
- `Music` toca a faixa do menu ou da cidade e não recomeça ao trocar de tela.
- Enfeite de muitos cubos vira uma malha só (`Models.still`).

### O que vem do Templo Torto
Copiado, sem biblioteca comum: `game/controls.gd`, `game/input_device.gd`, `game/save/`, `game/pixel_view.gd`, `net/session.gd`, `net/eos.gd`, `ui/interface.gd`, `ui/ui_kit.gd`, `ui/components/`, tela de opções, `tests/run.sh` e `tests/export.sh`. Conferir na cópia o que era só do templo.

## 3. Diagrama

```mermaid
flowchart LR
  UI[ui/ menu, mapa, sala, HUD] --> G[game/ partida]
  UI --> N[net/ sala e transporte]
  UI -->|abre no navegador| F[Formulário de suporte]
  G --> C[core/ regras puras]
  G --> D[(data/ fases e números)]
  G --> N
  G --> S[(user:// progresso e opções)]
  N -->|teste local| E[ENet]
  N -->|online| O[EOS]
```

Regra de dependência: `core/` não conhece ninguém. Só `net/` conhece ENet e EOS.

### Quem abre o quê
`game/main.gd` tem a fase, a sala e a escolha de personagem e dificuldade. A ordem das cidades é `LevelData.CITIES`, lida pelo jogo e pelos testes de rota, para cidade nova não entrar sem prova. A fase cinza só abre por argumento de teste. `ui/interface.gd` é a única que troca de tela, e as telas chamam os métodos do `Main` (`play`, `retry`, `leave_level`). Sozinho, tela ou diálogo por cima param a fase (`Arena.halted`); em grupo, só param os comandos de quem abriu. O nome da fase vai com o começo da partida e só vale se estiver em `Main.LEVELS`. Com argumentos de teste (`--host`, `--who` e os outros do cabeçalho do arquivo), a fase abre direto e recomeça sozinha, sem menu nem tela de fim.

`game/journey.gd` diz que cidade está livre: a primeira, a seguinte a uma vencida e as já vencidas. Em sala vale o progresso de quem hospeda, que vai junto com a lista da sala; a vitória é gravada para todos que jogaram. A história de cada cidade é um `CityStory` em `data/stories/`: páginas com o ponto da câmera, as pessoas e os objetos. `game/tableau.gd` monta a página sobre a fase sem ninguém, e o texto vem de `ui/texts.csv`. A cena acaba quando todos os que estão prontos aceitam pular, contando quem entrou no meio; quem sai deixa de contar. O limite de 20 segundos é de quem hospeda.

Em grupo, `game/lobby.gd` guarda quem está na sala, o personagem de cada um e onde a turma está (sala, mapa, escolha, cena ou fase). Só quem hospeda muda essa lista e a envia inteira; o convidado pede um personagem, e o pedido pode ser recusado. A tela do convidado segue a de quem hospeda. A fase só vai para quem joga: quem entra no meio espera na sala. `game/pings.gd` mostra os lugares apontados e não altera a fase; quem hospeda confere cada pedido (jogador, alcance e intervalo). `--enet` troca a Epic por ENet, com um código fixo, para os testes usarem os mesmos botões.

## 4. Fluxos principais

### Sozinho (US-07)
A mesma partida roda com um anfitrião local e nenhum convidado. Nada de `net/eos.gd` é carregado, então falta de internet, de cadastro ou do addon não impede jogar.

### Online: quem decide o quê (US-08)
Quem hospeda decide. Os outros enviam intenção, nunca resultado.

| Dado | Quem calcula | O que trafega |
|---|---|---|
| Movimento do próprio personagem | Cada um prevê o seu; quem hospeda corrige | Comandos e posição relativa à peça onde está |
| Peças que reagem ao peso | Quem hospeda, com `core/` | Estado da peça (ângulo, altura, aberta) |
| Agarrar, arremessar, empurrar | Quem hospeda, em ordem fixa | Pedido e resultado |
| Objetos soltos | Quem hospeda | Posição, suavizada na chegada |
| Vidas, pedaços, chegada, fim | Quem hospeda, com `core/` | Mensagem confiável |
| Poeira, som, tremor | Cada computador | Nada |

Física do personagem e das peças é conta de `core/`, não corpo rígido da engine. Quem está em cima de uma peça guarda o lugar em relação a ela, então a peça pode se mover sem corrigir a pessoa pela rede. Quem hospeda só mexe em outra pessoa (agarrar, arremessar) por uma ordem marcada para alguns passos adiante: todos aplicam no mesmo passo, e a rede pode repeti-lo. Motivos e alternativas no [ADR 0002](adr/0002-fisica-e-rede.md).

### Fase (US-01 a US-06)
1. A fase carrega os dados e aplica a dificuldade.
2. A cada passo fixo, quem hospeda soma o peso sobre cada peça e pede a `core/` o novo estado.
3. Queda gasta vida da equipe e agenda a volta na última bandeira.
4. Todos na chegada: `core/` fecha a fase, conta pedaços e coroa, e cada computador grava o próprio progresso.

### Suporte (US-20)
1. O botão "Fale com a gente" fica no menu e na pausa.
2. Ele abre o formulário no navegador. O endereço leva só o nome do jogo e a versão.
3. O formulário pede tipo (ajuda, erro ou ideia) e mensagem. Contato é opcional, com caixa de consentimento.
4. Se o navegador não abrir, a tela mostra o endereço para copiar.

**Ferramenta: [Tally](https://tally.so).** Vale para os seis jogos, com um formulário só. Conferido em 2026-12-25 nas páginas da empresa:

| Critério | Tally, plano grátis | Google Forms |
|---|---|---|
| Quem responde precisa de conta | Não; resposta enviada sem login em 2026-12-26 | Relatos de pedido de login; anexo exige conta Google |
| Limite de respostas | Sem limite no [uso normal](https://tally.so/help/fair-use-policy) (referência: 50 mil por mês) | não conferido |
| Jogo e versão pelo endereço | [Campo oculto, grátis](https://tally.so/help/hidden-fields) | não conferido |
| Exportar e apagar | [Sim, à mão](https://tally.so/help/gdpr); apagar sozinho por prazo só no plano pago | não conferido |
| Onde ficam os dados | Europa, criptografados | não conferido |

**Endereço:** `https://tally.so/r/OQ0x98?game=stage-down&version=<versão>`. Os campos ocultos são `game` (sempre `stage-down`) e `version` (a versão do jogo, por exemplo `0.1.0`).

O formulário está na conta do Lucas. O endereço fica em um único lugar do código, para trocar de ferramenta sem mexer no resto.

## 5. Dados

| Dado | Onde | Observação |
|---|---|---|
| Partida em andamento | Memória de quem hospeda | Some ao fim |
| Progresso | `user://progress.json` | Número de versão; por fase vencida, a melhor dificuldade e os pedaços já achados |
| Opções | `user://options.cfg` | Valor inválido volta ao padrão |
| Salas | EOS | Somem quando esvaziam |
| Mensagens de suporte | Ferramenta do formulário | Fora do jogo |

- **Gravação segura:** arquivo temporário, cópia `.bak`, troca. Se o principal não abrir, usa a cópia.
- **Versão:** mudança de formato leva função de conversão e teste com arquivo antigo.

## 6. Segurança e privacidade
- **Autenticação:** sem cadastro. A EOS usa um identificador anônimo do aparelho, só no modo online.
- **Mensagem da rede não é confiável:** quem hospeda valida remetente, tipo, tamanho e limites. Nenhum objeto da Godot é lido da rede.
- **Segredos:** nomes em `.env.example`, valores fora do git. O que vai dentro do jogo pode ser extraído, então a política do cliente na EOS recebe só o necessário para salas. Este jogo tem cadastro próprio na Epic, feito pelo Lucas.
- **LGPD, no suporte:** contato opcional, usado só para responder; aviso de privacidade no formulário; apagar a pedido e, à mão, depois de 12 meses. Não pedir idade, documento, nome completo nem anexo.
- **LGPD, no online:** a página do jogo informa que o IP e o identificador do aparelho passam pela Epic e que, em conexão direta, participantes da sala podem descobrir o IP uns dos outros.
- **Addons:** versão fixa e leitura antes de instalar.

## 7. Ambientes e deploy
- **Ambientes:** local com ENet, teste com EOS, lançamento. Não há servidor web nem porta local fixa.
- **Distribuição:** grátis no itch.io; Steam quando houver mais estados. Voltar atrás é publicar de novo a versão anterior.
- **Mac e Windows:** sem assinatura paga, o sistema avisa ao abrir. As instruções ficam na página.

## 8. Qualidade e operação
- **Testes:** [TESTING.md](TESTING.md).
- **Diagnóstico:** log local, sem envio automático, sem código de sala nem IP.
- **Metas:** 60 quadros por segundo no Mac M4 Pro e no Nitro; jogável com 100 ms de atraso; build de até 300 MB.

## 9. Riscos

| Risco | Impacto | Resposta |
|---|---|---|
| Pulo difícil de julgar com câmera ortográfica | Jogo injusto | Primeira pergunta do protótipo; sombra e marca de pouso; trocar a câmera antes da arte |
| Personagem tremer em peça que se move, pela rede | Ruim de controlar | Posição relativa à peça; protótipo de rede antes da primeira fase com arte |
| Agarrar e arremessar colega com atraso | Pessoa "volta" no ar | Quem hospeda decide; medir com 100 ms; se falhar, arremessar só objetos |
| Muitas combinações de grupo e dificuldade | Fase impossível passa despercebida | Peso das passagens em dados, conferido por teste em todas as combinações |
| História, solo e online no primeiro dia | Prazo longo | Uma fase completa (Torres) antes das outras quatro |
| Serviço da Epic mudar ou cair | Online para | Solo não depende dele; `net/` isolado |

## 10. Decisões (ADR)

| ADR | Decisão | Status |
|---|---|---|
| [0001](adr/0001-stack.md) | Godot 4.7.2 e as ferramentas do Templo Torto | aceita |
| [0002](adr/0002-fisica-e-rede.md) | Movimento e peças por conta própria, decididos por quem hospeda | aceita |
