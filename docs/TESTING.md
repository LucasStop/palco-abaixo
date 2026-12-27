# Estratégia de testes: Palco Abaixo

Decisão de quais testes valem para cada parte do projeto. Catálogo de tipos e matriz default: `~/.claude/TESTES.md`. Partes definidas em [ARCHITECTURE.md](ARCHITECTURE.md). Estratégia aprovada pelo Lucas antes da implementação.

Status: aprovada em 2026-12-25 (Lucas). Testes de entrada e capturas acrescentados em 2026-12-26, com aprovação do Lucas.

## 1. Formato da suíte
- Formato: Pirâmide com protótipo jogável
- Por quê: Regras puras concentram o cálculo e são baratas de testar; física e rede pedem teste de cena e de duas instâncias; diversão e sensação de controle só gente jogando valida. Desde 2026-12-26 isso não trava: o agente testa o funcionamento no Mac e no Nitro, e a diversão fica anotada como não testada até o Lucas ou outra pessoa jogar.

## 2. Testes por parte

Tipos possíveis: estático, unitário, componente, integração, API, contrato, E2E, aceitação, visual, desempenho, segurança, acessibilidade, migração.

| Parte | Risco principal | Tipos aplicados | Ferramenta | Roda em | Fora de escopo e motivo |
|---|---|---|---|---|---|
| Regras (`core/`) | Peso, vidas, chefe ou coroa errados | estático, unitário | gdUnit4 | local, PR | |
| Dados das fases (`data/`) | Fase impossível para alguém | unitário | gdUnit4 (`rotas_test.gd`): cada passagem obrigatória aceita os 15 grupos possíveis de personagens, nas 3 dificuldades; na gangorra, confere peso vezes distância e o contrapeso disponível | local, PR | Mede peso, vão (livre e carregando) e degrau; se o pulo é justo, o playtest diz |
| Percurso das fases (`data/`) | Números certos numa fase que mesmo assim trava alguém | unitário | gdUnit4 (`Matches`, no teste de cada cidade; `percurso_test.gd` confere que nenhuma ficou de fora): sem cena, um robô por pessoa vence cada cidade com os 15 grupos nas 3 dificuldades, e uma trava impossível reprova; o teste de cada cidade prova que cada personagem pega os 5 pedaços sozinho e volta; chão de enfeite fica a mais de um pulo do caminho (`desenho_test.gd`) | local, PR | Não mede se a fase é divertida nem se o caminho é fácil de entender |
| Cenas, personagens e objetos (`game/`) | Atravessar o chão, controle quebrado, caminho bloqueado | componente, integração | gdUnit4 scene runner; roteiro automático percorre cada fase com cada personagem sozinho, nas 3 dificuldades | PR | Sensação de controle fica com o playtest |
| Rede e salas (`net/`) | Dessincronia, queda, sala que não abre | integração, E2E | duas instâncias da Godot, 100 ms simulados (`tests/e2e/two_players.sh`); três instâncias percorrem a sala só pelos botões (`tests/e2e/rooms.sh`); quatro entram na issue #9 | PR (local simulado), manual entre redes | Serviço real nunca roda no PR |
| Progresso e opções (`game/save/`) | Perda do arquivo, versão antiga | integração, migração | gdUnit4 com arquivo temporário e saves antigos de `tests/fixtures/` | local, PR | |
| Entradas (`game/controls.gd`) | Ação que só responde em um aparelho, botão preso, controle que some | integração, manual | gdUnit4 com eventos simulados de teclado, mouse e controle (`tests/game/entradas_test.gd`, `controls_test.gd` e `input_device_test.gd`); aparelho real com o roteiro da seção 3 | PR, manual no fim de cada marco | O CI não tem controle ligado; a sensação fica com o playtest |
| Interface (`ui/`) | Divergência do protótipo, controle inacessível | componente, visual, acessibilidade | gdUnit4 scene runner; `tests/ui/telas_test.gd` vai da licença ao fim de fase só com o teclado e só com o controle; `tests/visual/capturas.sh` gera a imagem de cada tela, comparada à mão com o aprovado; checagem manual de contraste, teclas e movimento | PR, passada manual antes do lançamento | |
| Suporte | Dado pessoal no endereço, formulário fora do ar | componente, manual | gdUnit4 confere o endereço montado; envio real em janela anônima | PR, manual antes do lançamento | O serviço externo não entra no PR |
| Arte e áudio | Licença ausente, arquivo quebrado | estático, visual | carga de todos os arquivos; `tests/visual/capturas.sh` gera os momentos principais, comparados à mão | PR, manual | Gosto fica com gente |
| Desempenho | Queda de quadros | desempenho | monitores da Godot em máquina real | manual | CI não tem placa de vídeo |
| CI e exportação | Build não abre em um dos sistemas | smoke | `tests/export.sh` gera e confere os arquivos; o CI abre o de Linux sem janela | PR (exporta), lançamento (abre em máquina real) | |
| Diversão | Jogo correto e chato | aceitação, exploratório | playtest com roteiro | fim de cada marco | Não automatizável |

"Roda em": local (pré-commit ou sob demanda), PR (CI bloqueante), deploy (smoke pós-deploy), nightly (agendado).

## 3. Testes do projeto inteiro
- Estático: gdlint + gdformat + avisos de tipagem da Godot + gitleaks, no `lefthook.yml` e no CI. `tests/hook_secret.sh` prova, num clone descartável, que o hook barra um token falso; rodar ao mudar o `lefthook.yml`.
- Smoke: o projeto importa sem erro e a cena principal abre sem janela, no CI. Antes do lançamento, o build abre em máquina real nos três sistemas.
- Regressão: a suíte completa roda em todo PR. Bug corrigido entra com teste que falha antes da correção, no mesmo PR.
- Aceitação: cada história do `PRD.md` tem ao menos um teste (ou checagem manual descrita) ligado ao critério de aceite. Mapa em [Rastreabilidade](#5-rastreabilidade).
- Entradas, em todo PR: cada ação da seção 5 do [GDD](GDD.md) responde no teclado e no controle; trocar uma tecla vale na hora e depois de reabrir; trocar de aparelho no meio da partida muda os ícones; desligar o controle solta todos os botões, e religar volta a funcionar.
- Entradas, em aparelho real: no fim de cada marco, uma partida inteira só no teclado e outra só no controle, no Mac e no Windows, desligando e religando o controle no meio. Anotar o modelo do controle, o sistema e o resultado na issue do marco.
- Capturas: `tests/visual/capturas.sh` abre o jogo em janela real e salva cada tela e cada momento principal em três tamanhos de janela, com o texto normal e o maior. Toda mudança visual refaz as capturas afetadas, confere uma a uma e anota o resultado no PR. O CI não roda, porque não tem placa de vídeo.
- Exploratório: sessão de 30 a 60 minutos no Mac e no Nitro, feita pelo agente no fim de cada marco, com as perguntas da seção 13 do [GDD](GDD.md).
- Não funcionais: desempenho (monitores da Godot em máquina real; meta de 60 quadros por segundo no Mac M4 Pro e no Nitro), segurança (gitleaks + versão fixa e leitura de todo addon), acessibilidade (checagem manual: contraste, remapear teclas, reduzir movimento), compatibilidade (macOS Apple Silicon, Windows 11 e Linux x86_64).

- Baixar e abrir (US-21), antes de cada lançamento: abrir o pacote seguindo só a página, num usuário novo do Mac e do Windows e num Ubuntu recém-instalado com tela virtual, e juntar os três na mesma sala digitando o código. O pacote precisa ter a marca de arquivo baixado da internet, senão o sistema não mostra o aviso que a página explica. O Linux precisa de x86_64 de verdade: sob emulação num Mac ARM, o desenho por Vulkan cai.
- Salto na rede: o limite de 0,5 m vale no que aparece na tela e só reprova no Mac, porque depende da carga da máquina. No CI, a travessia precisa terminar e o salto é relatado. Rodar o modo rígido antes de mergear mudança em `core/`, `net/`, `game/arena.gd` ou `game/player.gd`.

## 4. Regras
- Cada teste no nível mais baixo que pega o defeito; sem repetir caso de borda entre níveis.
- Teste de regra de negócio nasce antes ou junto do código (TDD, `/tdd`).
- Dependência externa nunca é real nos testes automatizados de PR: usar fake, stub ou servidor de teste. Produção nunca.
- Dados de teste: arquivos fixos em `tests/fixtures/`, sem dado pessoal real.
- Flaky: corrigir ou quarentenar com issue em até 1 semana; nunca reexecutar até passar.
- Cobertura: todo arquivo de `core/` tem teste próprio (a Godot não mede linhas cobertas nesta stack). Cobertura é alarme, não meta.
- Teste visual/E2E de tela referencia o protótipo aprovado em `design/telas.md`.

## 5. Rastreabilidade

Critério completo no [PRD](PRD.md). Arquivo que ainda não existe em `tests/` está planejado e nasce com a história.

| História (PRD) | Assunto | Teste(s) | Nível |
|---|---|---|---|
| US-01 | Peso muda o caminho | `tests/core/pecas_test.gd`, `tests/core/tabua_test.gd` | unitário |
| US-02 | Andar e pular em 3D | `tests/core/movimento_test.gd`, `tests/game/personagem_test.gd` | unitário e integração |
| US-03 | Agarrar e arremessar | `tests/game/agarrar_test.gd`, `tests/e2e/two_players.sh` | integração e E2E |
| US-04 | Quatro personagens | `tests/game/habilidades_test.gd`, `tests/ui/telas_test.gd` | integração e componente |
| US-05 | Poderes que mudam o peso | `tests/core/poderes_test.gd` | unitário |
| US-06 | Vidas da equipe | `tests/core/vidas_test.gd` | unitário |
| US-07 | Jogar sozinho sem internet | `tests/core/rotas_test.gd`, `tests/game/solo_test.gd`, `tests/ui/telas_test.gd`, `tests/offline.sh` | unitário, integração e componente |
| US-08 | Jogar com amigos pela internet | `tests/e2e/two_players.sh`, `tests/e2e/rooms.sh`, `tests/game/{lobby,pings,online}_test.gd` e roteiro manual | integração, E2E e manual |
| US-09 | Empurrão, pedaços e coroa | `tests/core/coroa_test.gd`, `tests/game/empurrao_test.gd` | unitário e integração |
| US-10 | Fase Torres | `tests/core/rotas_test.gd`, `tests/core/percurso_test.gd`, `tests/game/torres_test.gd` | unitário e integração |
| US-11 | Fase Gramado | `tests/core/rotas_test.gd`, `tests/core/percurso_test.gd`, `tests/game/gramado_test.gd` | unitário e integração |
| US-12 | Fase Bento Gonçalves | `tests/core/rotas_test.gd`, `tests/core/percurso_test.gd`, `tests/game/bento_test.gd` | unitário e integração |
| US-13 | Fase São Miguel das Missões | `tests/core/rotas_test.gd`, `tests/core/percurso_test.gd`, `tests/game/sao_miguel_test.gd`, revisão manual | unitário, integração e manual |
| US-14 | Fase Porto Alegre e chefe | `tests/core/chefe_test.gd`, `tests/game/porto_alegre_test.gd`, `tests/game/som_test.gd` | unitário e integração |
| US-15 | Mapa com caminho | `tests/ui/mapa_test.gd` e `tests/e2e/rooms.sh` | componente e E2E |
| US-16 | História em cenas curtas | `tests/ui/mapa_test.gd` e `tests/e2e/rooms.sh` | componente e E2E |
| US-17 | Três dificuldades | `tests/core/dificuldade_test.gd` | unitário |
| US-18 | Progresso guardado | `tests/game/save_test.gd`, `tests/e2e/two_players.sh` (gravado nos dois) | integração, migração e E2E |
| US-19 | Opções e acessibilidade | `tests/game/options_test.gd`, `tests/game/entradas_test.gd`, `tests/ui/options_test.gd` | integração e componente |
| US-20 | Falar com a gente | `tests/ui/suporte_test.gd` e roteiro manual | componente e manual |
| US-21 | Baixar e abrir | `tests/linux_window.sh` e roteiro manual da seção 3 | E2E e manual |
| US-22 | Versão em inglês | `tests/ui/texts_test.gd` | componente |

## 6. Comandos

```bash
tests/run.sh                # unitário + componente + integração, em quatro partes ao mesmo tempo (cerca de 25 s)
tests/run.sh res://tests/core   # só uma pasta ou um arquivo, com a saída inteira
tests/hook_secret.sh        # o hook de commit barra segredo (local, precisa de lefthook e gitleaks)
# janela real com o robô jogando: uma imagem por segundo, personagem de 0 a 3
godot --path . res://tests/support/shots.tscn -- /tmp/capturas 3 --level=torres  # também mede os quadros
tests/e2e/two_players.sh         # cinco travessias com dois jogadores a 100 ms: salto acima de 0,5 m reprova
tests/e2e/two_players.sh jump    # salto proposital de 3 m: confere que o medidor pega
tests/e2e/two_players.sh report  # o do CI: uma travessia, salto só é relatado
tests/e2e/rooms.sh          # a sala pelos botões, com três processos: teclado, controle e alguém que chega no meio (cerca de 20 s)
tests/epic_keys.sh          # uma vez: guarda as chaves do .env em .export/, fora do git
tests/online_build.sh       # pacotes de teste para Mac e Windows, com as chaves e o robô; não distribuir
python3 tests/e2e/online.py USUARIO@WINDOWS cross   # cinco travessias pela Epic; `swap` inverte quem hospeda, `drops` prova as quedas, `rooms` cria e entra só pelos botões
tests/offline.sh            # sozinho com a rede negada pelo sistema (só no Mac)
tests/notices.sh            # avisos de terceiros em build/AVISOS-DE-TERCEIROS.txt e dentro do jogo; rodar antes de exportar; falha se faltar algum componente
tests/release_build.sh      # os três pacotes de lançamento em build/release/, com chaves, licença, instruções e avisos; falha se faltar arquivo ou se a versão não bater; não publica
tests/linux_window.sh       # pacote de Linux numa janela virtual: passa pelo menu, anda e pula pelo teclado (roda no CI)
tests/visual/capturas.sh PASTA [NOME]   # cada tela em três janelas, texto a 100% e 150% (cerca de 40 s); falha se algo sair da tela ou cortar
gdlint core net game ui tests && gdformat --check core net game ui tests    # estático
```

## 7. Pronto (Definition of Done) para PR
- [ ] Testes novos ou alterados cobrem a mudança no nível certo
- [ ] Suíte completa verde no CI
- [ ] Bug corrigido tem teste de regressão
- [ ] Ação nova ou alterada tem teste no teclado e no controle
- [ ] Mudança visual tem as capturas refeitas e conferidas
- [ ] Tela nova ou alterada tem protótipo aprovado e teste (E2E/visual/a11y) conforme a tabela da seção 2
- [ ] Este arquivo atualizado se a estratégia mudou
