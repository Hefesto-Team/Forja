# G17 — Os retoques da partida

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| P | G11, G16, F09c | feito |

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

## O que foi feito

1. **Pódio.** A linha de baixo diz «N pontos na noite» (e o desempate, quando há), em `ui/placar.gd`; o título diz o vencedor uma vez só. A tradução em inglês ganhou o padrão.
2. **Cartão do treino.** O cartão «Como jogar» fica em x 560 a 1824 e y 212 a 870, entre os quatro HUDs e sob a placa da sala. Os chips ficam numa coluna à direita e a lista corre ao lado deles. Visto em 1920x1080 e em 1280x720.
3. **Intervalo.** `ui/tela_virar.gd` usa a etiqueta, a placa e a dica «Seguir» do `ui/desenho.gd`, as mesmas do salão; o desenho à mão saiu.
4. **Fim dos Caminhos.** Medido no topo desta árvore: a câmera do fim em grupo (8f50534 e 6fdf29d) já mostra os quatro personagens de frente; a foto vazia da entrada era de um build anterior. Nada a mudar no jogo; o roteiro `caminhos` ganhou a foto `caminhos_fim_cedo`, que prova isso.

**Ficou de fora.** O fim dos Caminhos com um vencedor: o robô do roteiro termina a sala sem pontos, então a foto mostra o grupo, não o plano fechado no vencedor (o mesmo código das outras salas).

**Para ela conferir à mão.** A etiqueta inclinada e o «Seguir» do intervalo entre os lados; o cartão do treino na TV.
