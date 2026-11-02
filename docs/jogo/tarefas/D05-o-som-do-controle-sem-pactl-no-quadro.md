# D05 — O som do controle sem pactl no quadro

**Sprint:** D · **Tamanho:** M · **Depende de:** [D01](D01-o-disco-fora-do-quadro.md) (para medir sem a espera do
disco); executa a [WS03](WS03-a-placa-do-controle-nao-fecha-a-toa.md) e a [WO04](WO04-a-lista-de-som-fora-do-quadro.md);
mexe em `nativo/som/som_controle.c`, `som_controle_linux.c` e nos chamadores em `main.gd` e `sala_jogo.gd`

## Por quê

Quando alguém entra no lobby, quando um cabo volta e quando uma sala de som abre ou fecha, o `somc_preparar` faz tudo
dentro do quadro do jogo: fecha o som de **todos** os controles, roda `pactl list sinks` e `pactl list sources` por
`popen`, pede a lista ao SDL e reabre tudo. As fichas WS03 e WO04 descrevem a cura desde 09/10. Nenhum commit desde
então as tocou.

## O estado de hoje (medido em 02/11/2026, export release do main f6d050b, áudio Dummy, sem controle)

- `nativo/som/som_controle.c:280-286`: `somc_encerrar`, `zerar`, `abrir_audio`, `listar`, `escolher`.
- `nativo/som/som_controle_linux.c:41-43`: os dois `popen` do `pactl`, que somam cerca de 8 ms sem carga.
- Cada chamada leva de 25 a 45 ms aqui. No lobby são 3 chamadas no mesmo quadro (`main.gd:363`, uma por jogador que
  entra). Em caminhos, que tem 2 papéis, são 25 + 32 ms (`sala_jogo.gd:70/72/84`).
- No hardware dela, pelos registros de `dist/forja-linux-x86_64/relatorios`, o intervalo de «P? entrou» a «som: N
  dispositivo(s)» foi de 655 ms (20261101-005146) e de 192 ms (005451). Esse intervalo inclui uma espera de disco
  (D01), que na sessão 005146 estava em torno de 350 ms. O preparar sozinho fica, então, entre cerca de 40 e 300 ms.
- A WO04 (09/10, `85f24c3`) mediu um quadro de 155 a 253 ms a cada ✕ de entrada de P2, P3 e P4.

## O alvo

O alvo é o da WS03 mais o da WO04:

- quem não mudou não fecha;
- as entradas do mesmo quadro viram uma lista só;
- o `pactl` e a lista do SDL rodam num fio de trabalho, e o jogo aplica o resultado no quadro seguinte.

O pio de quem entrou toca quando a placa dele estiver pronta.

## Passos

1. Medir a base com marca no `som_preparar` e o relatório no tmpfs (sem a espera de disco), com controles reais e
   PipeWire. Isso é com ela, ou é feito com o controle simulado e o `pactl` real.
2. Fazer a WS03: reconciliar em vez de fechar tudo.
3. Fazer a WO04: tirar do quadro o `popen` e a lista.

## Não fazer

- Não trocar o `pactl` por outra ferramenta nesta ficha.
- Não pular o preparar na entrada: o pio precisa da placa aberta.

## Pronto quando

A entrada de 3 jogadores no lobby, no mesmo quadro, fica abaixo de 16 ms de script. A volta de um cabo no meio de um
minigame não gera quadro acima de 25 ms.

## Provas

- A partida simulada, sem `--fixed-fps`: o tempo de script do quadro de entrada no lobby e da entrada na sala de
  caminhos, antes e depois.
- Com ela, no controle real: a sessão gravada, e o intervalo de «P? entrou» a «som: N dispositivo(s)».
- A mordida: chamar o `somc_preparar` antigo e ver a prova de quadro da D06 reprovar o lobby.
