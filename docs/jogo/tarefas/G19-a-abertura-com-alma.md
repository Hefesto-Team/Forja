# G19 — A abertura com alma

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| M | G01, G14 | feita |

## Por quê

A dona do projeto, sobre a tela de intro e a frase de abertura: «tudo tá sem alma, parece ter sido gerado por IA e
não tem identidade nenhuma». A direção de arte precisa atuar.

## O estado de hoje

Medido em 02/11 com o jogo rodando sem `--fixed-fps`, a 1920×1080, quatro controles simulados: o título parado, o PLAY
e a introdução a cada marco. Lido contra a bíblia (`docs/jogo/arte/`) e contra a premissa da fita.

**A frase.** «Nove salas, quatro cavaleiros» está na etiqueta do título e na etiqueta do lado A, ao virar a fita
(`tela_titulo.gd`, `tela_virar.gd`). É a fórmula de slogan de trailer: dois números, dois substantivos, simetria de
vírgula. Conta o conteúdo da caixa como uma loja contaria, e ninguém que grava uma fita para os amigos escreve isso
na etiqueta. Não tem sofá, não tem noite, não tem dono.

**A etiqueta.** A bíblia diz que a etiqueta é a voz de quem gravou, e que tudo o que ela diz é escrito à mão
([06](../arte/06-interface-e-texto.md#a-etiqueta)). No título, o nome está em Bungee com o eco vermelho deslocado,
a letra do grito impressa, e a etiqueta está reta no milímetro, sem pauta, sem dobra, sem a linha impressa do lado.
É o «logo retrô» de modelo pronto, e não a etiqueta de alguém.

**O enquadramento.** Tudo centrado e simétrico: o cassete no eixo, a etiqueta no eixo, os carretéis no eixo, o
botão no eixo. Nada foi colocado por uma mão.

**O brilho sem motivo.** Uma faixa violeta atravessa a tela inteira atrás do cassete, em y 364. Não é de ninguém
(nem jogador, nem seção, nem forja) e não conta nada: reprova a pergunta 1 do teste da bíblia.

**O tempo.** A introdução anda em segundos redondos (4, 6,5, 9, 12,5, 14, 15,5, 17, 19, 24), não na música de
115 BPM. A música cala aos 4,0 s, no meio do segundo tempo do compasso; as quatro marteladas caem a 23,96, 26,83,
29,70 e 32,57 batidas, nenhuma no tempo. O pilar 3 («tudo cai na batida») não vale na primeira coisa que o grupo vê.

**A Dissonância.** A fita enrosca e o que se vê é um escurecimento com faixas cinzentas sorteadas: o filtro de
«glitch» genérico. Não há o rasgo da fita (o pós da fita já sabe rasgar) nem o som que desafina; a música só some.

| antes | arquivo |
| --- | --- |
| o título parado | `fotos/G19/antes/1-titulo.png` |
| o PLAY, a fita descendo | `fotos/G19/antes/3-play-meio.png` |
| a Dissonância | `fotos/G19/antes/7-intro-06.png` |
| as quatro armaduras | `fotos/G19/antes/10-intro-17.png` |

## A frase

Três versões, com o inglês na mesma voz:

| | português | inglês | |
| --- | --- | --- | --- |
| 1 | «Não grava por cima!» | «Don't tape over this!» | **a escolhida** |
| 2 | «Sexta lá em casa, traz o controle» | «Friday at mine, bring a controller» | |
| 3 | «Gravada no sofá, a quatro mãos» | «Taped on the couch, four of us» | |

**Por que a 1.** É o que se escrevia de verdade na etiqueta da fita que importava, de caneta vermelha e sublinhado.
É concreta (um objeto e um aviso), é de quem estava no sofá, e diz sem explicar que esta noite vale guardar. Ri sem
reprovar ninguém. E amarra o vilão: a Dissonância é a fita estragando; quem escreveu o aviso já tinha medo dela.
Tem 19 caracteres e se lê do sofá. O inglês usa o idioma de fita (*tape over*), não a tradução palavra por palavra.

A 2 é um convite bom, mas prende a noite a um dia da semana. A 3 é a voz do README: explica o conceito em vez de
ser um objeto da noite, e «a quatro mãos» é figura literária.

## A cura

1. **A etiqueta escrita à mão** (`tela_titulo.gd` e a face A em `tela_virar.gd`, que é a mesma etiqueta): o nome
   «A Forja» em Permanent Marker, e o aviso «Não grava por cima!» de caneta vermelha (`SECAO[0]`, 52 px, acima do
   piso de 48 px do par com a etiqueta), sublinhado por um traço que falha uma vez. A pauta em `ETIQUETA_SOMBRA`, a
   linha impressa «LADO A» em VT323 `TINTA_SUAVE`, o canto dobrado. A etiqueta colada torta, −1,2°, parada; o logo é
   um adesivo, girado −4°.
2. **Sai a faixa violeta** atrás do cassete. A brasa fica: é a luz da forja, pulsa na batida, tem dono.
3. **A introdução na batida** (`tela_intro.gd`, 115 BPM, `t = 0` é o tempo 1 do corte do PLAY): a fita enrosca na
   batida 8 (4,17 s), a câmera sai na 16 e chega aos pedestais na 24, junto da primeira martelada; as quatro
   armaduras acendem nas batidas 24, 27, 30 e 33 (12,52 / 14,09 / 15,65 / 17,22 s); a forja reacende e a música
   volta na 36 (18,78 s); a introdução acaba na 48 (25,04 s), doze compassos, no tempo 1 da faixa que voltou.
4. **A Dissonância é a fita enroscando**, como a bíblia já mandava ([01](../arte/01-cinema.md#a-dissonância)): no
   último tempo antes do enrosco a música arrasta (`pitch_scale` de 1,0 a 0,94 em 1 batida); no enrosco ela cala e o
   tom volta em 2 batidas enquanto some; vem o rasgo longo ([06](../arte/06-interface-e-texto.md#o-rasgo-de-vhs):
   `rasgo` 0,6, `aberracao` 8,0 no pós do mundo, sobe em 1 batida e desce em 2, a `semente` nova a cada 2 quadros), o
   roll de 6° (2 batidas, volta em 1) e, no auge, a lente abre de 35 a 18 mm em 1 batida e fecha em 1. Com o piscar
   desligado, sem rasgo; com o movimento reduzido, sem rasgo, sem roll e sem a lente.

## Como se prova

- Fotos e prancha do título e da introdução, antes e depois, sem `--fixed-fps`.
- As provas da G01 e `scripts/ci-local.sh --rapido` verdes.

## O que se fez

- `tela_titulo.gd`: a etiqueta da cura 1, sem a faixa violeta. `tela_virar.gd`: a face A com o mesmo nome à mão, a
  mesma frase e o mesmo sublinhado (`TelaTitulo.sublinhado`). `traducoes.gd`: «Não grava por cima!» → «Don't tape over this!».
- `tela_intro.gd`: a linha do tempo em batidas e a Dissonância da cura 4; `main.gd` passa o tocador da faixa à
  introdução, começa o relógio dela na fase da música (a cortina de 0,15 s deixava tudo ~0,3 batida atrasado) e aplica
  o roll e a lente. A G01 e o storyboard do [01](../arte/01-cinema.md) dizem 25 s.
- A prova: `tests/prova_do_jogo.sh` (as marteladas entre 12,5 e 17,5 s, a armadura grafite antes de 12 s e acesa
  depois de 18 s, o corte no tempo 1) e `ci-local.sh --portoes` verdes. As fotos de antes e depois, a 1920×1080 sem
  `--fixed-fps`, saem de um roteiro que fotografa o título, o PLAY e a introdução a cada marco.
