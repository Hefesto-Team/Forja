# G17 — Os retoques da partida

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| P | G11, G16, F09c | a fazer |

## Por quê

As fotos da entrada [A apresentação](../../devlog/2026-10-30-a-apresentacao/entrada.md) mostram quatro defeitos que se
veem do sofá numa partida comum. Nenhum trava o jogo; todos fazem o jogo parecer inacabado.

## O estado de hoje

Medido nas fotos do depois da entrada (semente 7, topo `018dca4`):

1. **O pódio diz o vencedor duas vezes.** `partida_podio.jpg`: o título grande «ÂMBAR!» e, logo abaixo, «P3 venceu a
   noite». O segundo repete o primeiro com o rótulo do lugar em vez do nome.
2. **O cartão do treino cobre o HUD.** `partida_treino.jpg`: o cartão «Como jogar» da sala cobre o placar do P2 e do P4
   e a placa da sala no alto. Quem joga de P2 e P4 perde o próprio número durante o treino.
3. **O intervalo volta à cara antiga da montagem.** Entre o lado A e o lado B, a tela do intervalo reabre o visual da
   montagem de antes da G16 (o deck, o cassete e a etiqueta desenhados à mão em `ui/tela_virar.gd`), e não o da
   noite atual.
4. **O fim dos Caminhos sai vazio.** `caminhos_fim.jpg`: a câmera do fim mostra as quatro baias escuras, sem nenhum
   personagem e sem o resultado. As outras salas mostram quem venceu no fim.

## A cura

1. O pódio diz o vencedor uma vez: o título fica; a linha de baixo diz o que o título não diz (os pontos da noite, ou
   some).
2. O cartão do treino cabe entre os HUDs: não cobre nenhum dos quatro placares nem a placa da sala, em 1920x1080 e em
   1280x720.
3. O intervalo usa as peças da noite de hoje (as mesmas do salão e das placas), sem desenho à mão que destoe.
4. O fim dos Caminhos mostra os personagens e quem venceu, como o fim das outras salas.

## Como se prova

- As fotos dos roteiros `partida`, `caminhos` e o do intervalo (as mesmas de `scripts/devlog/fotos.sh`) antes e depois,
  vistas uma a uma.
- `tests/prova_do_jogo.sh`, `tests/prova_de_poucos.sh` e `tests/prova_do_fluxo.sh` verdes.
