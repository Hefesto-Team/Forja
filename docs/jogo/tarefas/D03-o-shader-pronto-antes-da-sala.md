# D03 — O shader pronto antes da sala

**Sprint:** D · **Tamanho:** M · **Depende de:** —; mexe em `godot/scripts/main.gd` (a carga) e nas salas com `Shader.new()`

## Por quê

Da primeira vez que uma sala aparece, o motor compila os shaders e os pipelines dela no quadro em que ela é
desenhada. A tela para de 0,3 a 2,8 s, inclusive no meio de um minigame. Quem paga é a primeira partida de cada pacote
novo, de cada driver novo e de cada máquina nova, como a do André. Na máquina dela, o cache em disco
(`~/.local/share/godot/app_userdata/A Forja/shader_cache`, 90 MB) esconde o problema até a próxima atualização.

## O estado de hoje (medido em 02/11/2026, export release do main f6d050b, cache de shader vazio, depois cheio)

| momento | cache vazio (ms) | cache cheio (ms) | quanto é desenho |
| --- | ---: | ---: | --- |
| aviso de A Viga | 2825 | 239 | 2368 ms |
| meio do jogo de O Canto | 2319 | sem pico | 2297 ms |
| aviso de A Prova | 930 | 91 | 875 ms |
| intro | 320 | 61 | — |

- `godot/scripts/salas/viga.gd:130`: `Shader.new()` com o código em texto, criado em tempo de execução.
- Não há em `godot/scripts` nenhuma pré-carga, nenhum `ResourceLoader.load_threaded*` e nenhuma cena de aquecimento.
- O pacote f72504e trava igual (aviso de A Prova: 954 ms com o cache vazio).

## O alvo

Todo material que o jogo pode desenhar é compilado uma vez, atrás da carga que já existe, antes do título: uma cena
de aquecimento que instancia cada material e cada combinação de luz das salas fora da câmera por um quadro. Os
shaders criados por texto (`Shader.new()`) viram recursos `.gdshader` carregados, para entrar no cache e na
pré-carga.

## Passos

1. Medir a base com o cache vazio (`XDG_DATA_HOME` e `__GL_SHADER_DISK_CACHE_PATH` novos): a Prova de Fogo inteira,
   anotando o dt e o desenho de cada sala.
2. Fazer a cena de aquecimento e passar os `Shader.new()` das salas para arquivo.
3. Repetir a medida com o cache vazio.

## Não fazer

- Não confiar no cache em disco como cura: ele some a cada pacote e a cada driver.
- Não esconder o pico atrás de uma cortina mais longa.

## Pronto quando

Com o cache de shader vazio, nenhuma sala passa de 100 ms no quadro de entrada nem no meio do jogo. A carga antes do
título pode crescer, mas é medida e aparece na tela como carga.

## Provas

- A Prova de Fogo (`--prova-de-fogo --simular=4 --robo`), com o cache vazio e sem `--fixed-fps`: o dt e o desenho de
  cada sala, antes e depois.
- A mordida: tirar uma sala da cena de aquecimento e ver a prova de quadro da D06 reprovar a primeira entrada dela.

## Para o André (local)

Abrir o pacote novo pela primeira vez, sem cache, e passar pelas nove salas.
