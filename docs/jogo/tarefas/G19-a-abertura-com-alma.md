# G19 — A abertura com alma

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| M | G01, G14 | aberta |

## Por quê

A dona do projeto, sobre a tela de intro e a frase de abertura: «tudo tá sem alma, parece ter sido gerado por IA e
não tem identidade nenhuma». A direção de arte precisa atuar.

## O estado de hoje

A medir pela direção de arte: fotos do título, da frase de abertura e da introdução (`godot/scripts/ui/tela_intro.gd`,
G01), lidas contra a bíblia (`docs/jogo/arte/`, sobretudo 01-cinema, 02-cor-e-letra, 06-interface-e-texto e
11-o-que-nunca) e contra a premissa da fita gravada a quatro mãos no README.

## A cura

1. Um diagnóstico curto do que soa genérico (a frase, o enquadramento, o ritmo, a letra, a cor, o som), com a foto.
2. A frase de abertura reescrita com a voz da Forja: concreta, de quem estava no sofá, sem fórmula de trailer.
3. O título e a introdução refeitos para ter identidade: a fita, a etiqueta à mão, os Cavaleiros de Néon, a bigorna.
4. As traduções acompanham.

## Como se prova

- Fotos e prancha do título e da introdução, antes e depois, sem `--fixed-fps`.
- As provas da G01 e `scripts/ci-local.sh --rapido` verdes.
