# G18 — O elenco e o cenário da WillowBoxArt

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| M | G08, G13 | feita |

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

## O que se fez

- **O elenco.** Bruxa, múmia, esqueleto e zumbi vêm em T, sem esqueleto. `testes/cortar_willow.gd` corta cada um em
  cabeça, superior e inferior, prende cada triângulo a um dos 7 ossos da Kenney e encaixa cada parte no lugar dela
  (quadril, pescoço, ombro). Saem `willow/pecas/willow-*.res`, no formato das 36 peças. Animam com as 32 animações
  da Kenney e se misturam com as peças dela.
- **Os stats.** Nenhum número novo: cada personagem veste o perfil de um dos 12 ([elenco.csv](../sistemas/elenco.csv)):
  bruxa = female-b, múmia = male-b, esqueleto = male-d, zumbi = male-c. O pré-montado e o sorteio sorteiam também o
  elenco ([G18b](G18b-a-willow-no-sorteio-e-na-biblia.md)).
- **A cor.** Cada malha da Willow tinge o próprio atlas pela `Pintura` (tecido, couro, personagem), com o néon do
  lugar no contorno e no friso, como a Kenney. A malha da Willow tem faixa, costela e mecha soltas, e no Forward+ o
  contorno riscava cada uma por dentro; o contorno dela recua 0.08 na profundidade (`recuo` no `contorno.gdshader`)
  e só a silhueta acende.
- **O cenário.** No salão, três caldeirões (os cadinhos da forja) e duas vassouras (a escória), tingidos como
  `objeto`: o verde da poção some e não briga com o lima do P3.
- **A foto.** `ROTEIRO=elenco` no `captura_jogo.gd`: os quatro inteiros, os quatro misturados e o salão.

## O que ficou fora, e por quê

- A planta-monstro: sem pernas, não cabe no esqueleto de 7 ossos.
- O gato da bruxa e os 5 personagens posados: quadrúpede ou pose fixa, sem como animar.
- A placa «TRICK OR TREAT», a abóbora, os baldes de doce e o morcego: são Halloween, e a Forja é uma forja de néon
  numa fita; o laranja da abóbora encosta no âmbar do P4.
- Os fantasmas: o fantasma é o inimigo da Neblina.
- As lápides e as velas: as lápides já vêm do Graveyard Kit nas salas que as pedem; as velas, na escala do jogo, somem.

## O limite

- A bíblia ([arte/04](../arte/04-o-cavaleiro.md#o-elenco-da-willow-a-exceção)) recusa o esqueleto, o zumbi e o
  fantasma da Kenney como jogador. O esqueleto e o zumbi da Willow ficam, como exceção escrita lá.
- O corte é rígido (um osso por triângulo), como o da Kenney: o cotovelo e o joelho não dobram.
- A licença da WillowBoxArt está a confirmar; sem ela, nada disso vai a push.
