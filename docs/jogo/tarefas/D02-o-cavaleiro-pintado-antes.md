# D02 — O cavaleiro pintado antes

**Sprint:** D · **Tamanho:** M · **Depende de:** G08; mexe em `godot/scripts/mundo/pintura.gd` e `godot/scripts/player.gd`

## Por quê

Na entrada do lobby, a tela congela meio segundo. No boot, congela de 0,6 a 1,4 s antes do primeiro quadro. O motivo
é que o jogo pinta as texturas do cavaleiro pixel a pixel, em GDScript, no quadro em que o cavaleiro aparece. A G08
levou o recolorir do estudo (`fita.gd`) para o jogo sem medir o custo.

## O estado de hoje (medido em 02/11/2026, export release do main f6d050b e pacote f72504e)

- `godot/scripts/mundo/pintura.gd:74-90` (`recolorir`): um laço por pixel com `get_pixel`, `set_pixel`, um `Vector2` e
  uma String `"%d@%s"` por pixel. `trocar_matiz` (`:93`) faz o mesmo laço.
- `godot/scripts/player.gd:507-516` (`_vestir`): pede 3 texturas por colormap (tecido, couro, personagem).
- Uma textura 512² em bancada (Godot 4.7.2): de 141 a 149 ms.
- Com marcas no `_mostrar("lobby")`: 531 ms no total, dos quais o `_vestir` leva 450 ms. O `load` do glb fica em 4 ms
  e o `instantiate` abaixo de 2 ms. O pacote f72504e gasta de 533 a 623 ms no mesmo ponto.
- No boot, o `player.visual` gasta de 574 a 1375 ms antes do primeiro quadro.
- O cache estático (`_texturas`) só ajuda da segunda vez em diante: os outros três jogadores custam de 7 a 10 ms cada.

## O alvo

As texturas recoloridas já existem antes do jogo pedir: assadas na importação ou no export (um `.png` por papel e
pele) ou, se o papel depende do jogador, feitas por um shader que gradua a cor na GPU. O GDScript não percorre
pixel nenhum no tempo de execução. A aparência não muda.

## Passos

1. Medir a base com marcas no `_vestir` e no `player.visual` (lobby e boot).
2. Escolher a cura com ela: as texturas assadas (o mesmo `recolorir`, rodado por um script de importação) ou a
   graduação no `SH_CAVALEIRO`.
3. Fazer o mesmo com o `trocar_matiz` dos orcs e com o `Pintura.preparar` (`:134`, o laço por vértice) se a medida
   mostrar que ele pesa.

## Não fazer

- Não mover o laço para um fio e deixar o cavaleiro aparecer sem cor: o custo continua, só que escondido.
- Não mudar a paleta da G08.

## Pronto quando

A entrada no lobby leva menos de 50 ms no quadro (hoje são 503 a 534 ms), e o boot fica abaixo de 300 ms antes do
primeiro quadro (hoje, 574 a 1375 ms). As fotos do lobby ficam iguais às de antes.

## Provas

- A partida medida sem `--fixed-fps`, no export release: o dt do quadro do lobby, antes e depois.
- A foto do lobby e do salão comparada pixel a pixel com a base, tolerância de arredondamento.
- A mordida: devolver o `recolorir` ao `_vestir` e ver a prova de quadro da D06 reprovar o lobby.
