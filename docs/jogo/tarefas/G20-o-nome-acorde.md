# G20 — O nome Acorde

| Tamanho | Depende de | Estado |
| --- | --- | --- |
| G | G19b, D01 | aberta |

## Por quê

Em 02/11/2026 a dona achou o nome e o logo de «A Forja» péssimos: o jogo de hoje é uma fita gravada a quatro mãos, com
quatro notas que só juntas fecham o acorde, e «forja» diz bigorna e fogo. Ela escolheu **Acorde** (em inglês, *Chord*),
com o logo «ACORDE!», em que o ponto de exclamação é o acorde dos quatro, e decidiu que a forja sai também da ficção.

## O que já existe

Fora do repositório, em `~/.local/state/forja-casa/nome-acorde/`: `nomes.md` (os 11 candidatos e a busca de conflito),
`proposta.md` (o julgamento e o mapa da troca, com contagens) e `logos/acorde*.svg` (principal, claro, ícone, etiqueta,
tinta), feitos à mão, com o texto em contorno.

## A cura

1. **Logo e telas:** os SVGs `acorde*` entram em `godot/assets/` e o jogo usa o SVG direto; os `forja-logo*` (SVG e PNG)
   saem. Só o `.ico` do `.exe` e o ícone do `.desktop` saem do SVG, por script. O nome na tela troca nas nove telas e
   nas traduções.
2. **A forja sai da ficção:** as falas, os textos de tela e o minigame «A Forja de Todos» ganham nome e voz que não
   falam de forja.
3. **Dados dela:** `config/name="Acorde"`, com `use_custom_user_dir` e a migração de `opcoes.cfg`, `colecao.cfg` e
   `relatorios/` da pasta `app_userdata/A Forja`, sem apagar a velha; prova com `HOME` falso.
4. **Pacote:** `scripts/exportar.sh`, `scripts/icone_do_exe.py` e a prova da exportação com o nome novo.
5. **Docs:** README, guias, bíblia e registro trocados por script com tabela de gênero («a Forja» → «o Acorde»), cada
   troca revisada; «o acorde da Forja» vira «o acorde».

Ficam: os identificadores de código (autoload `Forja`, `Forja*`, `forja_*`, `FORJA_*`, udev), o CI e o repositório
`Hefesto-Team/Forja`. Renomear o repositório é decisão da equipe, num passo à parte.

## Como se prova

- `git grep -i forja` só acha identificadores, caminhos de código e o repositório.
- Prova da migração verde; o jogo abre com as opções e a coleção dela.
- Foto do título, dos créditos e do HUD na GPU; `scripts/ci-local.sh --rapido` verde.
