# G19c — As armaduras na luz

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| P | G19b | aberta |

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
