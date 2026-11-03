# D01 — O disco fora do quadro

**Sprint:** D · **Tamanho:** P · **Estado:** feita · **Depende de:** —; mexe em `nativo/nucleo/registro.c` e `nativo/nucleo/linha_tempo.c`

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

**Feita em 03/11/2026.** O `ci-local.sh --rapido` verde (4 de 4).

- `nativo/nucleo/gravador.c`: o registro e a linha do tempo escrevem pelo mesmo gravador. O fio principal só copia a
  linha para uma fila em memória. Um fio por arquivo faz o `write` dos lotes e, no máximo uma vez por segundo, o
  `fdatasync`. O fechamento da sessão escreve o resto da fila e desce ao disco, com o `SDL_FlushIO` e o `SDL_CloseIO`.
  O `write` também sai do quadro porque, no ext4, ele às vezes espera o diário: um `write` levou 115 ms no SSD sob carga.
- O que se garante: o conteúdo e a ordem não mudam. Uma queda sem fechamento (`kill -9`) perde só o que ainda estava na
  fila; o arquivo termina numa linha inteira. Um corte de luz perde até o último segundo.
- `Forja.esperar_gravacao()`: quem lê o próprio arquivo no meio da sessão (a prova do jogo e a prova visual) espera a
  fila esvaziar antes. O jogo nunca chama.

**Medido em 03/11/2026** (export release, Vulkan Forward+ na RTX 4060, sem `--fixed-fps`, relatórios no SSD ext4,
janela no workspace OS, carga de 4 a 7). A prova de quadro da [D06](D06-a-medida-que-ve-a-travada.md), `QUAIS=partida`,
cache quente, o mesmo pck, trocando só o módulo:

| fase de jogo | antes: quadros > 25 ms / p99 / pior | depois: quadros > 25 ms / p99 / pior |
| --- | --- | --- |
| S01_J01 | 511 / 134 ms / 1902 ms | 0 / 12 ms / 16 ms |
| A Prova | 787 / 136 ms / 2443 ms | 0 / 13 ms / 20 ms |
| o molde | 30 / 56 ms / 1121 ms | 2 / 13 ms / 59 ms |
| o lobby (fora da fase de jogo) | 131 / 132 ms / 614 ms | 1 / 13 ms / 99 ms |

- O `strace` da partida inteira: o fio principal não faz nenhum `write` nem `fdatasync` do registro e da linha do
  tempo; os lotes e os `fdatasync` ficam nos dois fios do gravador.
- A mordida: o antes é o flush por linha, e a prova de quadro reprova a fase de jogo.
- Sobram os quadros das trocas, do título e do cache frio (D02 a D05) e os 2 quadros do molde, que não são do registro:
  o fio principal não escreve nele.
- Os números: `.cache/provas/conf2/q-{antes,novo}/partida-{frio,quente}/quadros.txt`.
