# ADR 0001: Stack do projeto

- Status: aceita, aprovada em 2026-12-25 (Lucas)
- Data: 2026-12-25

## Contexto
Plataforma 3D em pixel art, sozinho ou com até 4 pessoas online, para Mac, Windows e Linux, feita por uma pessoa com ajuda de agentes de código e orçamento zero até a Steam. O Templo Torto já usa e testou este conjunto.

## Decisão
Usar as mesmas ferramentas e versões do Templo Torto. As versões foram conferidas lá em 2026-12-22 e de novo aqui em 2026-12-26, ao criar o projeto. Já existe a Godot 4.8, mas a 4.7.2 fica: o gdUnit4 6.2.3 declara suporte só até a 4.7.1 e roda bem na 4.7.2.

| Camada | Escolha | Segunda opção | Motivo | Versão |
|---|---|---|---|---|
| Engine | Godot | Unity | Licença MIT, cenas em texto, exporta para os três sistemas a partir do Mac | 4.7.2 |
| Linguagem | GDScript tipado | C# | O netfox é feito nela | da engine |
| Rede | Multiplayer da Godot e netfox | Suavização sem previsão | Prevê o próprio movimento | 1.49.12 |
| Salas online | EOS pelo EOSG | noray | Atravessa o roteador sem servidor pago nem conta de quem joga | 3.1.0 |
| Testes | gdUnit4 | GUT | Roda por linha de comando e testa cenas | 6.2.3 |
| Lint e formato | gdtoolkit | formatador da GDQuest | gdlint e gdformat | 4.8.0 |
| CI | GitHub Actions e setup-godot | godot-ci | Grátis em repositório público | 2.5.0 |

## Alternativas consideradas
- **Unity:** madura, mas de código fechado e sem o que já está pronto no Templo Torto.
- **Biblioteca comum entre os jogos:** adiada. Só vale quando a mesma correção se repetir em vários repositórios.

## Consequências
- **Positivas:** custo zero, código e testes reaproveitados, uma só ferramenta para aprender.
- **Negativas:** correção no código copiado precisa ser levada de um jogo para o outro; dependência de addons mantidos por poucas pessoas.
- **Impacto em testes:** o CI não tem placa de vídeo, então visual e desempenho são conferidos em máquina real.

## Addons instalados
Copiados do Templo Torto, onde foram lidos antes de instalar.

| Addon | Versão | Observação |
|---|---|---|
| netfox e netfox.internals | 1.49.12 | Não abre processo nem conexão própria. Aceita de qualquer um a ordem de acertar o relógio; `net/clock_guard.gd` confere o remetente. Rever ao atualizar |
| gdUnit4 | 6.2.3 | Plugin do editor desligado e pasta fora dos builds |
| EOSG (EOS SDK 1.20.1.2) | 3.1.0, MIT | Binários nativos para os três sistemas. Lido no Templo Torto antes de instalar |

### EOSG
- **Fora do git:** `addons/epic-online-services-godot/download.sh` baixa a versão fixa e confere o SHA-256. Jogar sozinho não depende dele, e o CI roda a suíte antes de baixá-lo para provar isso.
- **Plugin desligado:** ligado, ele criaria campos de credencial no `project.godot`. O commit local e o CI falham se isso acontecer. As chaves entram por variável `EOS_*` ou por `net/eos_credentials.gd`, gerado só na cópia do build.
- **Uso:** só `net/eos.gd` o conhece, e o carrega na hora de abrir uma sala.
- **Distribuição:** o acordo da Epic pede licença de usuário final e os avisos de terceiros do SDK dentro do pacote. Isso entra na issue #34; até lá, nenhum pacote com o SDK é distribuído, e por isso o CI não publica mais os builds como artefato.
- **Windows por SSH:** a Epic não consegue guardar o identificador do aparelho num login por SSH (`UnexpectedError`, visto em 2026-12-26). Os testes no Windows rodam na sessão aberta.
- **Chaves do Mac:** a Epic guarda o identificador nas Chaves do sistema, que pedem permissão quando a assinatura do jogo muda. Sem resposta, criar a sala fica parado. Os pacotes de teste usam o certificado de desenvolvimento, para pedir uma vez só.
- **Busca de sala:** a Epic demora um pouco a achar sala recém-criada. Quem entra procura até quatro vezes, com 1 s entre elas, antes de dizer que o código não existe.
- **Fechar o jogo:** com sala aberta, o jogo espera até 2 s para a Epic apagá-la. Fechar direto deixava a sala aberta e vazia.
