# G19c — As armaduras na luz

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| P | G19b | feita |

## Por quê

A G19b pôs a câmera perto de cada armadura na introdução, mas na GPU elas continuam quase pretas: no
close do P1 só se vê o aro azul, e as do P2 e P3 são silhuetas. O pedestal vizinho entra cortado na borda,
e o enquadramento parece acidente. A conferência da G19b também achou a lente de 18 mm no auge da Dissonância,
abaixo do piso de 24 mm do `docs/jogo/arte/11-o-que-nunca.md`.

## O estado de hoje

Fotos em `~/.local/state/forja-casa/fotos/G19b/` (o close de cada lugar aos 12, 14, 15 e 17 s, e o acorde aos 19 s).
`LENTE_NO_AUGE` vem da G01.

## A cura

1. Cada armadura acende de verdade quando é a vez dela: luz própria na cor do lugar, que mostra a forma, e não só o aro.
2. O close enquadra a armadura do lugar, e o vizinho fica fora do quadro ou entra de propósito.
3. A lente do auge sobe para 24 mm ou mais.

## Como se prova

- Prancha dos closes antes e depois, na GPU, sem `--fixed-fps`.
- As provas da G01 e `scripts/ci-local.sh --rapido` verdes.

## O que se fez

- **A luz da armadura** (`salao.gd`, `luz_da_armadura`): cada pedestal tem uma chave `SpotLight3D` na frente, à esquerda
  e acima, na cor do lugar com 35 % de `TUNGSTENIO`, e um recorte `OmniLight3D` atrás, na cor do lugar, 3,0 cada (o teto
  do jogador no [07](../arte/07-vfx.md)). Acendem junto com `acender`, ficam até o fim da introdução e apagam no `terminar`.
  A forma e o material aparecem; o corpo não é tingido.
- **O close** (`tela_intro.gd`): a câmera fica de 3/4, mais perto, e enquadra a armadura do lugar. Fica uma batida na luz
  de quem acendeu e anda uma batida ao pedestal seguinte, terminando num tempo. As armaduras já acesas entram atrás, de
  propósito, em fila; a próxima, apagada, fica fora do quadro.
- **A lente do auge** (`LENTE_NO_AUGE`) é 24 mm. O [01](../arte/01-cinema.md), o [10](../arte/10-acessibilidade.md), a G16, a
  G01 e a G19b dizem os valores novos.
- As batidas, as notas, as marteladas e a vibração da G01 não mudaram.
- **As provas:** `tests/prova_do_jogo.sh` e `ci-local.sh --rapido` verdes. A prancha dos closes saiu na GPU (Forward+, RTX
  4060, num Xvfb), a 1920×1080, sem `--fixed-fps`.
