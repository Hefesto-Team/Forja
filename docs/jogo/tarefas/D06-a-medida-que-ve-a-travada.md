# D06 — A medida que vê a travada

**Sprint:** D · **Tamanho:** M · **Estado:** feita · **Depende de:** F09; vem antes das curas D01 a D05, que a usam como mordida

## Por quê

Nenhuma prova do projeto vê uma travada, e por isso todas as travadas desta lista passaram verde:

- toda prova roda com `--fixed-fps 60`, e o próprio `13-arquitetura.md:633` admite que isso esconde as travadas;
- a passada livre roda no Xvfb, com OpenGL por software;
- os relatórios das provas são gravados em `/tmp` (tmpfs), o que esconde a espera de disco da D01;
- o evento `desempenho` lê a média de 1 s do `Engine.get_frames_per_second()`, só na fase de jogo, só sai no fim do
  minigame e só avisa (`sala_jogo.gd:236`, `:259-265` e `:374`, `checagens_visuais.gd:200`);
- a verdade do fps ficou para «a máquina do André» (regra 7, `13-arquitetura.md:667-672`), e a máquina dela tem uma
  RTX 4060.

## O estado de hoje (conferido em 02/11/2026)

- Nas 4 sessões reais do pacote (`dist/forja-linux-x86_64/relatorios`, 31/10 e 01/11) não há nenhuma linha
  `desempenho`: nenhuma terminou um minigame.
- Uma trava de 900 ms vira «~55 fps» na média de 1 s, e o aviso só dispara abaixo de 55.
- As travadas de 100 a 2825 ms da D02 a D05, e os 188 quadros acima de 25 ms da D01, aparecem todos na medida
  quadro a quadro feita fora do projeto (`Medidor`, autoload com `RenderingServer.viewport_set_measure_render_time` e
  marcas por bloco).

## O alvo

- O jogo grava, por trecho, o pior quadro, o p99 e quantos quadros passaram de 25, 50 e 100 ms. Trecho é cada tela e
  cada fase de sala, inclusive título, lobby, salão, troca e pódio.
- O registro vale na sessão real e na prova, e é gravado a cada troca de trecho, não no fim do minigame.
- Uma prova de quadro roda o export release na GPU real, sem `--fixed-fps`, com os relatórios no disco de verdade.
  Ela **reprova** quando um orçamento é furado: na fase de jogo, nenhum quadro acima de 25 ms; nas trocas, nenhum
  acima de 50 ms; com o cache de shader vazio, nenhum acima de 100 ms.

## Passos

1. Trocar o `_medir_quadros` pelo dt de cada quadro (`get_process_delta_time`, com relógio de parede) em todos os
   estados, gravado por trecho.
2. Escrever a prova de quadro, com `tests/caixa.sh`, a janela parqueada no workspace OS e uma partida simulada de três
   salas e a Prova de Fogo, nas duas versões do cache de shader: frio e quente.
3. Escrever o orçamento no `13-arquitetura.md`, no lugar da regra 6, e trocar a regra 7: a medida de quadro roda na
   máquina dela.
4. Uma vez por semana, ou antes de todo pacote, rodar a prova de quadro e ler o resultado.

## Não fazer

- Não afrouxar o orçamento quando a máquina estiver carregada: rodar de novo sozinha e registrar a carga (o
  `load average`) junto do número.
- Não rodar a prova de quadro com `--fixed-fps` nem com os relatórios no tmpfs.

## Pronto quando

A prova de quadro reprova o main de hoje: no lobby (D02), nas trocas (D04), com o cache frio (D03) e na fase de jogo
com os relatórios no SSD (D01). Depois de cada cura, a prova passa no trecho daquela cura.

## Provas

- A prova de quadro no main de hoje: vermelha, com os números deste diagnóstico.
- Uma sessão real dela com o pacote novo: a linha de desempenho por trecho aparece no relatório.

## O que foi feito

**Feita em 03/11/2026.** O `ci-local.sh --rapido` verde (4 de 4).

- `godot/scripts/quadros.gd`: o dt de cada quadro, em relógio de parede, por trecho (tela, troca e fase de sala). Grava
  um evento `desempenho` na troca de trecho, com o pior quadro, o p99 e os quadros acima de 25, 50 e 100 ms.
- `tests/prova_de_quadro.sh`: o export release na GPU, dentro da caixa, com os relatórios no disco. Recusa o tmpfs
  (sai com 2) e reprova o trecho que fura o orçamento. O juiz tem um autoteste, que roda no CI; a prova inteira precisa
  de placa e de tela, e roda na máquina dela (a regra 7 do [13](../13-arquitetura.md)).
- A mordida, medida em 03/11 (Forward+ na RTX 4060, sem `--fixed-fps`, SSD, janela no workspace OS, carga de 4 a 7):
  o main de hoje reprova o lobby (614 ms), as trocas (até 1381 ms), o cache frio (o título com 2208 ms) e a fase de jogo
  (787 quadros acima de 25 ms em A Prova). Com a cura da [D01](D01-o-disco-fora-do-quadro.md), a fase de jogo da
  S01_J01 e de A Prova passa, sem nenhum quadro acima de 25 ms.
- Falta a prova dela: uma sessão real com o pacote novo, com a linha `desempenho` por trecho no relatório.
