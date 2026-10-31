# F09d — A espera que vive

**Sprint:** F · **Tamanho:** M · **Depende de:** F09b, F09c

## Por quê

A prova visual reprova a tela que fica mais de 5 s quase sem mexer, e depois da F09b é o único defeito que sobra
nas partidas: A Centelha entre duas runas, O Impacto esperando o próximo golpe, A Prova entre as perguntas e A
Galeria no cabo que cai. Do sofá, uma tela parada parece jogo travado.

**A decisão dela (09/10/2026): sempre algo vivo.** Nenhuma espera fica mais de 5 s parada. A régua da prova visual
continua como está (não ganha tolerância por sala); quem muda é a sala.

## Ler antes

- [F09b — os achados da prova visual](F09b-os-achados-da-prova-visual.md#o-que-foi-feito-leva-1-a-fita), o «O que não curei».
- [A arquitetura — a prova visual](../13-arquitetura.md#a-prova-visual--f09)

## O estado de hoje

Medido pela F09b (semente 7, `PASSADAS=fixa`): a tela parada aparece nas partidas 1 a 4, nas quatro esperas acima.
As pranchas estão na pasta `visual-f09b-todas/fixa/` da rodada da a-fita.

## O alvo

Toda espera mostra que o jogo está vivo e o que vem a seguir, com o que a sala já tem e sem texto novo de
metalinguagem:

- **A Centelha, entre as runas:** a próxima runa se anuncia (o anel cresce ou pulsa na batida até ela chegar).
- **O Impacto, antes do golpe:** a ameaça se prepara à vista (o golpe carrega na batida).
- **A Prova, entre as perguntas:** a contagem até a próxima pergunta, na batida.
- **A espera do controle que cai:** a tela de reconectar da [F09c](F09c-o-controle-que-cai-sozinho.md) respira (a
  luz do lugar pulsa).

Com o movimento reduzido ligado (G16), o movimento fica menor, mas não some: a prova roda também nesse modo.

## Passos

1. Rodar a prova visual na base e anotar, por partida, cada tela parada (sala, segundo, duração).
2. Em cada sala, o movimento da espera vem da batida (`Ritmo`) e das cores do `Tema`, nunca de um laço próprio.
3. Refazer as quatro partidas (`PASSADAS=fixa`) e a passada com o movimento reduzido.

## Não fazer

- Não mexer no limite de 5 s nem abrir exceção por sala na régua.
- Não pôr texto novo de espera («Aguarde...»): a espera se mostra pelo mundo.

## Pronto quando

A prova visual passa nas quatro partidas, com e sem o movimento reduzido, sem nenhuma tela parada.

## Provas

- `bash tests/prova_visual.sh` nas quatro partidas (`PASSADAS=fixa`) e com o movimento reduzido.
- `bash tests/prova_do_jogo.sh` segue verde.
- A mordida: tirar o movimento de uma das esperas e ver a prova visual reprovar a tela parada naquela sala.

## Para o André (local)

Jogar as quatro salas na TV e dizer se a espera parece viva sem cansar a vista.

## O que foi feito (voo/salas)

- **A medida antes:** a espera já pulsava na batida desde a costura (`pulso_da_batida` e `amplitude_da_espera` em
  `sala_jogo.gd`; o anel e as luzes da Centelha, a carga do Impacto, a raia da Galeria, a contagem da Prova, o respiro
  da tela de reconectar). Faltava a prova, e a passada `reduzida` da prova visual não reduzia nada: o `--movimento=reduzido`
  não era lido por ninguém. Sem a pulsação a prova nova reprova o Impacto e a Centelha (tela parada de 6 s); com ela
  sobrou parada na Centelha, no Impacto e na Galeria nos trechos em que o pulso ficava abaixo da régua (0,005).
- **A cura:** um respiro de luz da sala inteira na batida (`respiro_da_espera` e `_respirar` em `sala_jogo.gd`, no
  preenchimento que a sala já tem, sem luz nova), ligado na Centelha, no Impacto, na Galeria e na Prova. O respiro é
  luz: segue a opção dos flashes, não a do movimento. O movimento reduzido segue em 40%.
- **O movimento reduzido de verdade:** `prova_visual.gd` passa a ligar `Opcoes.movimento` quando recebe
  `--movimento=reduzido`.
- **A prova da sala:** `tests/espera_viva.sh` joga uma sala (`SALAS=`), com os quatro controles simulados, e fotografa a
  cada 2 s de relógio de parede (o da música), que é o que a TV vê; reprova a tela parada de mais de 5 s com a mesma régua
  da prova visual. Roda com o movimento inteiro e com o reduzido. A contagem e o placar d'A Prova (3 s de jogo cada) ficam
  fora, porque o relógio de parede os estica numa máquina cheia. A mordida: com `amplitude_da_espera` em zero a prova
  reprova o Impacto e a Centelha.
- **A prova do jogo** confere a amplitude da espera (1 inteira, menor que 1 e maior que 0 no reduzido).

### O que ficou de fora

- **O movimento reduzido não fecha:** com o movimento inteiro a prova da sala passa nas quatro (Centelha, Impacto,
  Galeria, Prova). Com o reduzido passa a Galeria; a Centelha e o Impacto têm trechos de 6 s abaixo da régua (a
  Centelha entre duas runas, o Impacto no golpe 1), com o respiro inteiro e também com o movimento a 60% e 80%. A Prova
  reduzida não foi medida. Nas diferenças, os trechos parados e os vivos se alternam a cada ~8 s, o que parece a amostra
  de 2 s caindo na mesma fase da batida; a cura é um movimento que não seja periódico na batida, e não coube no prazo.
  Por isso a ficha segue «a fazer».
- A prova visual de partida inteira (`tests/telas.sh visual`) não rodou: uma partida leva cerca de 40 min na máquina
  cheia e não coube no prazo; a prova da sala a substitui para as quatro esperas. A tela de reconectar não foi
  refeita (a F09c já a fez respirar).
- Para o André: jogar as quatro salas na TV e dizer se o respiro de luz cansa a vista.
