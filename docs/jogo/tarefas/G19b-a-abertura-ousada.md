# G19b — A abertura ousada

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| M | G19 | feita |

## Por quê

A G19 trouxe a etiqueta escrita à mão, o «Não grava por cima!» e a Dissonância na introdução. A dona do projeto pediu
uma segunda passada, mais ousada: a primeira foi retoque, não identidade.

## O estado de hoje

Pela prancha da G19 (`docs/jogo/tarefas/G19-a-abertura-com-alma.md`):

- O botão «Botão ✕ (Começar)» no título é interface de prateleira, igual a qualquer jogo.
- A cena das quatro armaduras, no fim da introdução, quase não mudou: quatro pedestais em fila, câmera parada.
- O resto do título (o deck, o fundo escuro, a luz) continua neutro em volta da etiqueta.

## Os conceitos

Uma ideia só para o título inteiro, de objeto e de gesto. **A dona do projeto escolheu a 2, em 02/11/2026.**

| | o conceito | o gesto do ✕ | as quatro armaduras |
| --- | --- | --- | --- |
| 1 | **A caneta no carretel.** A fita está frouxa, com uma Bic enfiada no carretel, como se rebobinava em casa. | cada ✕ dá uma volta na caneta; a fita estica e toca | cada volta é a nota de um lugar (Dó, Ré, Fá, Sol); a quarta fecha o acorde |
| 2 | **REC e PLAY juntos.** O deck visto de cima, as teclas de verdade, e a etiqueta «Não grava por cima!» bem ao lado. | ✕ afunda as duas teclas com o clunk; acende a luz vermelha do REC | cada armadura acende quando o VU da sua nota sobe |
| 3 | **A fita entra no deck.** O cassete está fora, na mesa; a porta do deck aberta. | ✕ empurra a fita, a porta fecha, o PLAY afunda sozinho | cada armadura acende num estalo da mecânica do deck |

**A recomendada, a 1.** É o gesto que só quem teve fita conhece, e não se confunde com outro jogo. Amarra o vilão: a
fita frouxa é a Dissonância, e a caneta é o conserto. E é em grupo: cada controle dá uma volta e soa uma nota, e o
acorde só fecha com os quatro. A 2 é forte, mas o REC contradiz o aviso da etiqueta sem explicar. A 3 é o gesto de
qualquer aparelho, não desta noite.

## A cura

1. O convite a começar vira parte da fita (o PLAY do deck, a tecla do aparelho, a etiqueta), não um botão de menu.
2. A cena das quatro armaduras ganha gesto: cada armadura acende na sua nota, a câmera conta quem são os quatro.
3. O título inteiro tem uma ideia visual só, forte, que não se confunde com outro jogo, dentro da bíblia.

## Como se prova

- Prancha antes e depois do título e da introdução, na GPU, sem `--fixed-fps`.
- As provas da G01 e `scripts/ci-local.sh --rapido` verdes.

## O que se fez

- **O título é o gravador visto de cima** (`tela_titulo.gd`), vazando da tela à direita e embaixo, com a alça. A fita
  está sob a tampa transparente, sem reflexo de vidro, com a etiqueta da G19 e o logo como adesivo num retângulo fixo, que a G20 troca. Ao lado:
  o alto-falante, o VU, a luz do REC e o contador de três casas.
- **O convite está na fita:** seis teclas de verdade, REC e PLAY mais largas, e uma tira de fita crepe na face das duas,
  só delas, com «Botão ✕ (Gravar)» escrito à mão: é a fita que prende uma tecla à outra. Não há botão de menu. O ✕ afunda as duas teclas e a fita no mesmo quadro do clunk; a luz do REC
  acende; os carretéis giram; o contador sai de 000. A luz do controle pisca no vermelho do REC (`main.gd`). O corte
  espera o tempo 1, como antes.
- **O REC e o aviso:** o vermelho da caneta da etiqueta é o vermelho do REC (`Tema.SECAO[0]`, sem token novo). O
  contador em 000 e o carretel cheio dizem que a fita está virgem: esta noite se grava; o aviso vale para depois.
- **As quatro armaduras** (`tela_intro.gd`, `neon.gdshader`): o aro de cada pedestal é o VU da nota. Fica apagado e
  sobe em quatro semicolcheias na batida antes da martelada; ao acender, brilha 3,0 e assenta em 1,5. A câmera conta
  os quatro: chega ao P1 e anda de pedestal em pedestal, num travelling de 1,25 batida, até o P4. Depois recua para os
  quatro na volta da música. As batidas, as notas e as marteladas da G01 não mudaram.
- **A prova** (`prova_do_jogo.gd`) agora confere também:
  - REC e PLAY no mesmo quadro;
  - a luz do controle no vermelho do REC;
  - o aro apagado, subindo e cheio;
  - a câmera no pedestal de quem acende.
- **As provas:** `tests/prova_do_jogo.sh` e `ci-local.sh --rapido` verdes. A prancha antes e depois saiu na GPU
  (Forward+), a 1920×1080, sem `--fixed-fps`. A `prova_visual.sh` reprova a partida 1 só fora do título e da introdução,
  pelos achados que a G01 já dava como abertos.
- **Os documentos:** a G01, o [01](../arte/01-cinema.md), o [06](../06-telas-e-fluxo.md) e o
  [README da arte](../arte/README.md) dizem o gravador.
- **Fica fora:**
  - A câmera 3D do título, com o push-in e o foco, continua rodando atrás do gravador, que cobre a tela.
  - Sem controle, a fita crepe diz «✕ (Jogar no teclado)», que é a dica de antes. Não deu para fotografar, porque a
    caixa não tem o módulo.
