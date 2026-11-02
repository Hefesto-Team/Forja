# G18b — A Willow no sorteio e na bíblia

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| P | G18 | aberta |

## Por quê

A G18 deixou duas decisões para a dona do projeto. Em 02/11/2026 ela decidiu: o esqueleto e o zumbi da Willow ficam no
elenco, e a bíblia ganha a exceção; os quatro personagens da Willow entram também no sorteio.

## O estado de hoje

- `docs/jogo/arte/04-o-cavaleiro.md:336` recusa esqueleto, zumbi e fantasma como jogador: o `character-skeleton` da
  Kenney é o guardião de Zero Absoluto, e um jogador com a cara do monstro quebra a leitura de quem é inimigo.
- `godot/scripts/cavaleiro.gd:194` (`pre_montado`) e o sorteio (△) só sorteiam os `PERFIS` (os 12 da Kenney); o
  `ELENCO` da Willow só entra por escolha na construção.
- No salão, a conferência da G18 viu a vassoura da esquerda como um monte bege e a poção do caldeirão grande num
  verde-limão perto do P3.

## A cura

1. A bíblia ganha a exceção para a Willow, com o porquê e com o que separa o jogador do monstro na tela (o néon do
   lugar no contorno, a escala, a sala onde o monstro aparece). Os monstros da Kenney continuam fora do elenco.
2. O pré-montado e o sorteio passam a sortear também o `ELENCO`, sem quebrar a regra de não repetir o que outro
   lugar já usa.
3. A vassoura e a poção do salão passam a ler como objeto da Forja, sem verde-limão perto da cor de um lugar.

## Como se prova

- Uma prova do sorteio que mostra os quatro da Willow saindo em sementes conhecidas.
- Foto do salão antes e depois, na GPU.
- `scripts/ci-local.sh --rapido` verde.
