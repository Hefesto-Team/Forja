# D01 — O disco fora do quadro

**Sprint:** D · **Tamanho:** P · **Depende de:** —; mexe em `nativo/nucleo/registro.c` e `nativo/nucleo/linha_tempo.c`

## Por quê

Cada linha do registro e cada evento da linha do tempo param o jogo até o disco confirmar a gravação. Isso acontece
no fio principal e dentro do quadro. Um toque no minigame gera de 3 a 6 eventos (`toque`, `saida`, `sensacao`,
`som_controle`), e cada um espera o disco. É o único custo que pesa **durante** o jogo, e nenhuma prova o via: os testes
gravam os relatórios em `/tmp`, que é memória (tmpfs), onde a espera é zero.

## O estado de hoje (medido em 02/11/2026, main f6d050b, export release, RTX 4060, sem `--fixed-fps`)

- `nativo/nucleo/registro.c:34-35` e `nativo/nucleo/linha_tempo.c:116-117`: `SDL_WriteIO` mais `SDL_FlushIO` por linha.
- No SDL 3.4.14, o `SDL_FlushIO` de um arquivo faz `fflush` **e** `fdatasync`
  (`.cache/src/SDL3-3.4.14/src/io/SDL_iostream.c:693-715`, `stdio_flush`).
- A pasta é a do executável ou o `user://` (`godot/scripts/forja.gd:160-171`). Nos dois casos fica no SSD ext4 dela
  (`/dev/sdb4`).
- Uma linha mais um `fdatasync`, 300 vezes, no SSD dela: mediana de 14,2 ms, p99 de 23 ms. No tmpfs: 0,02 ms.
- A mesma partida simulada (`--simular=4 --robo --semente=7`, 90 s), mudando só a pasta dos relatórios:

  | trecho | tmpfs: script méd / dt p99 / quadros > 25 ms | SSD: script méd / dt p99 / quadros > 25 ms |
  | --- | --- | --- |
  | lobby | 0,43 ms / 14,5 ms / 2 | 3,96 ms / 72,5 ms / 131 |
  | A Prova, fase de jogo | 0,42 ms / 15,1 ms / 0 | 3,81 ms / 63,5 ms / 188 (máx 175 ms) |
  | tempo de script na partida | 3,7 s de 89 s | 19,7 s de 89 s |

- Nas sessões reais dela (`dist/forja-linux-x86_64/relatorios`), duas linhas seguidas da mesma função C
  (`somc_preparar`, «som: 6 dispositivo(s)» e «P2 · som: ...») ficaram 365 ms uma da outra (20261101-005146). A mediana
  entre linhas foi de 13 a 16 ms em 31/10 e de 171 a 328 ms em 01/11.
- Numa partida simulada de 90 s saem 883 eventos e 407 linhas de registro: cerca de 14 esperas de disco por segundo.

## O alvo

Nenhuma gravação de relatório espera o disco no fio principal. A linha vai para um buffer em memória, e um fio de
gravação esvazia esse buffer em lotes (por tempo ou por tamanho). O `fdatasync` fica para o fim da sessão e para o
fechamento por queda. O que se grava não muda: o mesmo conteúdo, na mesma ordem.

## Passos

1. Medir a base: a partida acima, com os relatórios no SSD, guardando o tempo de script por quadro.
2. Trocar o `SDL_FlushIO` por linha por um buffer com um fio de gravação (ou `SDL_WriteIO` sem flush, mais um
   flush a cada N ms fora do quadro). O `SDL_CloseIO` do fim continua.
3. Quando o jogo cair, o que já estava no buffer tem que chegar ao disco: o mesmo caminho de fechamento que o
   relatório já tem.

## Não fazer

- Não cortar evento nem linha para economizar. A linha do tempo é a prova das sessões dela.
- Não desligar o relatório no pacote.

## Pronto quando

Na mesma partida, com os relatórios no SSD, o script médio do lobby e da fase de jogo fica abaixo de 1 ms e não sobra
nenhum quadro acima de 25 ms na fase de jogo, como no tmpfs.

## Provas

- A partida medida duas vezes, com `--relatorios=` no SSD e no tmpfs, sem `--fixed-fps`: os números da tabela,
  antes e depois.
- A prova da linha do tempo existente segue verde: o arquivo final é igual, byte a byte, ao gravado por linha.
- A mordida: com o flush por linha de volta, a prova de quadro da [D06](D06-a-medida-que-ve-a-travada.md) reprova a
  fase de jogo.

## Para o André (local)

Jogar um minigame de ritmo com o pacote novo e dizer se os toques seguidos ainda engasgam.

## O que foi feito

- `nativo/nucleo/gravador.c`: o registro e a linha do tempo escrevem pelo mesmo gravador. A linha vai ao sistema na hora,
  com o stdio sem buffer, e um fio por arquivo faz o `fdatasync` no máximo uma vez por segundo, quando há linha nova. O
  fechamento da sessão desce ao disco no fio principal, com o `SDL_FlushIO` e o `SDL_CloseIO`. No Windows não há o fio,
  porque o `FlushFileBuffers` e o `WriteFile` no mesmo `HANDLE` se esperam; lá a descida fica para o fechamento.
- O que se garante: o jogo que cai não perde linha, porque o que foi escrito já está no núcleo. Só um corte de luz perde
  até o último segundo. O conteúdo e a ordem não mudam, e os leitores de dentro do processo (`prova_do_jogo.gd`) leem a
  linha assim que ela é escrita.

**Medido em 02/11/2026** (export release, RTX 4060, sem `--fixed-fps`, `--simular=4 --robo --semente=7`, 90 s, carga de
16 a 24). O mesmo pck, trocando só o módulo, em duas rodadas:

| sessão | lobby: script méd / dt p99 / quadros > 25 ms | A Prova, fase de jogo: script méd / dt p99 / quadros > 25 ms | script na partida |
| --- | --- | --- | --- |
| antes, SSD | 4,71 a 8,74 ms / 83 a 166 ms / 133 a 135 | 7,21 a 12,37 ms / 111 a 156 ms / 210 a 258 | 23,8 a 32,1 s de 90 s |
| depois, SSD | 0,69 ms / 21,4 ms / 7 | 0,77 ms / 19,9 ms / 0 (máx 24 ms) | 6,2 s de 90 s |
| depois, tmpfs | 0,63 ms / 22,0 ms / 8 | 0,74 ms / 20,9 ms / 1 | 5,8 s de 90 s |

Na primeira rodada, o «depois, SSD» do lobby caiu num pico de carga (os quadros lentos eram de desenho, não de script).
O `strace` de 40 s: antes, 279 `fdatasync` no fio principal; depois, nenhum no fio principal e 37 nos dois fios do
gravador. Morto por sinal no meio da sessão, o arquivo termina numa linha inteira, sem nada cortado.

**A prova de quadro (D06), partida de 3, cache quente:** a fase de jogo passou de 498, 776 e 34 quadros acima de 25 ms
(S01_J01, A Prova e o molde) para 19, 37 e 6, com o p99 de 103, 72 e 236 ms para 20, 22 e 21 ms. Ela ainda reprova,
pelas travadas de D02 a D05 e por um quadro de 2,5 s na S01_J01 sem dono medido. Os números estão em
`.cache/provas/quadro-d01-{antes,depois}/`.
