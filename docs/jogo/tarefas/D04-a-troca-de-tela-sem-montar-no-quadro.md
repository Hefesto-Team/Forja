# D04 — A troca de tela sem montar no quadro

**Sprint:** D · **Tamanho:** M · **Depende de:** —; junta a [WS07](WS07-a-reserva-pronta-antes-do-jogo.md) e a [WO05](WO05-os-sons-prontos-antes-do-primeiro-toque.md); mexe em `musica.gd`, `som.gd` e `main.gd`

## Por quê

Toda troca de tela ou de sala trava um quadro de 100 a 255 ms, mesmo com o cache de shader cheio. A trava cai no
diferido, onde o jogo roda o `_mostrar` e o `sala.entrar`. Dentro disso estão três trabalhos que dava para fazer antes:

- a trilha da tela é sintetizada inteira no quadro em que a tela abre. Não existe nenhum `.ogg` em
  `godot/assets/ost/telas/`, então título, lobby, salão e pódio são todos sintetizados;
- a sala nova é montada no mesmo quadro;
- os efeitos sonoros são sintetizados no primeiro toque.

## O estado de hoje (medido em 02/11/2026, export release do main f6d050b)

- O bloco da música no `_mostrar` (`main.gd:249-272`: `Ritmo.tocar`, `Musica.tocar`, `_tocar_o_titulo`) leva de 61
  a 72 ms em toda tela que abre pela primeira vez. O `load` do ogg leva menos de 2 ms. O que sobra é o
  `Musica._stream` (`musica.gd:44-62`), que chama `Forja.ctl.sintetizar_pcm16("trilha")`. A WS07 já tinha medido de
  75 a 89 ms por trilha de seção.
- O `sala.entrar` (`Catalogo.criar`, `add_child`, `entrar`) leva de 16 a 165 ms. S01_J01 leva de 81 a 126 ms.
- O `_mostrar` inteiro numa sala leva de 99 a 160 ms. A parte que não é música ainda não tem marca.
- Na Prova de Fogo com o cache cheio, o aviso de cada sala trava: viga 239 ms, impacto 224, galeria 214,
  caminhos 255 e prova 193.
- Os efeitos (WO05, 09/10): 57,7 ms para os 42 nomes, e 9,23 ms só no «sino», num quadro de jogo.

## O alvo

- Ao abrir uma sala, a cena já está pronta e a trilha já está sintetizada.
- As trilhas das telas e das seções são sintetizadas na carga, antes do título, ou num fio de trabalho durante a fase
  de aviso.
- A sala seguinte é criada pelo `Catalogo.criar` enquanto a cortina fecha (a cortina leva 0,15 s), e só entra na
  árvore no quadro da troca.
- Os efeitos são sintetizados na carga (`Som.aquecer`).

## Passos

1. Pôr marca em cada parte do `_mostrar` e do `sala.entrar` e separar o tempo de síntese do resto.
2. Criar o `Musica.preparar(slot)`, sem tocar, e chamá-lo na carga para as telas e na entrada da seção para a trilha
   dela (o alvo da WS07).
3. Criar o `Som.aquecer()` na carga (o alvo da WO05).
4. Montar a sala no fechar da cortina e medir o que sobra no quadro da troca.

## Não fazer

- Não trocar a síntese por ogg nesta ficha: os ogg de tela são outra frente (H05).
- Não mudar a ordem nem o tempo das trocas que se veem.

## Pronto quando

Nenhuma troca de tela ou de sala passa de 50 ms no quadro, com o cache de shader cheio. Hoje são de 100 a 255 ms.

## Provas

- A Prova de Fogo e a partida de três salas, no export release e sem `--fixed-fps`: o dt de cada troca, antes e
  depois.
- A prova do jogo segue verde: a trilha toca no mesmo tempo, e o relógio de ritmo parte do áudio.
- A mordida: tirar o `Musica.preparar` da carga e ver a prova de quadro da D06 reprovar a troca.
