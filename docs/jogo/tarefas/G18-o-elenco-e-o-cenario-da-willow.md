# G18 — O elenco e o cenário da WillowBoxArt

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| M | G08, G13 | aberta |

## Por quê

Uma amiga mandou dois pacotes da WillowBoxArt para o elenco dos jogadores e para a decoração. Hoje o elenco são os
12 Mini Characters da Kenney cortados em 36 peças (G13) e o cenário são os kits da Kenney.

## O estado de hoje

- `WillowBoxArt_Free_Halloween_Pack_v1.0.zip`: 27 FBX (5 personagens: bruxa, gato da bruxa, múmia, esqueleto,
  zumbi; planta-monstro; 2 fantasmas; abóbora; 3 lápides; 3 baldes de doce; morcego, vela, placa «TRICK OR TREAT»;
  9 de bruxa: vassouras, caldeirões, velas), um atlas de gradiente 1254x1254 só, unidades em cm, Y para cima.
- `WillowBoxArt_Halloween_Characters_CGTrader_TPose_FBX.zip`: os mesmos 5 personagens em T-pose, sem esqueleto.
- Licença: nenhum arquivo traz o texto. O pacote CGTrader diz «a licença escolhida na listagem vale». Sem a licença
  confirmada, nada disso vai a push.

## A cura

1. Os modelos entram em `godot/assets/willow/`, sem as cenas-fonte (.blend, .mb) e sem o FBX combinado.
2. Os personagens viram parte do elenco dos jogadores pelo mesmo caminho da montagem (G13): escolhíveis na
   construção do cavaleiro, com o néon do lugar como acento, a mesma escala dos bonecos da Kenney e as reações.
3. As peças de decoração entram nos cenários onde a bíblia de arte (`docs/jogo/arte/`) as aceita, sem quebrar
   a direção.
4. `godot/assets/LEIA-ME.md` e `LICENCAS-DE-TERCEIROS.md` ganham a linha da WillowBoxArt com a licença «a confirmar».

## Como se prova

- A construção do cavaleiro mostra os novos personagens nos quatro lugares; foto de cada um, sem `--fixed-fps`.
- Uma sala com a decoração nova, foto antes e depois.
- As provas do repositório (`scripts/ci-local.sh --rapido`) verdes.
