#!/usr/bin/env bash
set -u
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
FRIO_MS=100

uso() {
  cat <<'EOF'
prova_de_quadro.sh: o jogo exportado na placa de vídeo, sem --fixed-fps, com os relatórios no disco de verdade;
reprova o trecho que fura o orçamento de quadro (docs/jogo/13-arquitetura.md, «O orçamento de quadro»).

  bash tests/prova_de_quadro.sh               a partida de 3 do título ao pódio e a Prova de Fogo, cache frio e quente
  bash tests/prova_de_quadro.sh --autoteste   só o juiz, com linhas do tempo de mentira (sem placa, roda no CI)

  QUAIS="partida fogo"     o que roda (padrão: os dois)
  EXPORTADO=PASTA          usa este export release em vez de exportar de novo
  FORJA_QUADRO_PASTA=DIR   onde ficam os relatórios (padrão: .cache/provas/quadro-<data>); tmpfs não vale
  FORJA_JANELA="CMD"       lançador da janela do jogo, para ela nascer longe da tela de quem usa a máquina
  FORJA_ESTACIONAR="CMD"   leva a janela para o seu lugar depois que ela nasce (o app_id dela é "A Forja");
                           tenta por até 60 s, porque o export frio leva mais de 10 s para abrir a janela

rc: 0 dentro do orçamento · 1 algum trecho furou · 2 não rodou (sem placa, sem tela, pasta em tmpfs, sem export)
EOF
}

julgar() {
  python3 - "$1" "$2" "$3" "$4" "$FRIO_MS" <<'PY'
import glob, json, sys
nome, pasta, cache, fim, frio_ms = sys.argv[1:6]
frio_ms = float(frio_ms)
ev = []
for arq in sorted(glob.glob(pasta + "/linha-do-tempo-*.jsonl")):
    for linha in open(arq, encoding="utf-8"):
        try:
            ev.append(json.loads(linha))
        except ValueError:
            pass
trechos = [e for e in ev if e.get("tipo") == "desempenho" and "pior_ms" in e]
falhas = []
if not trechos:
    falhas.append("nenhum trecho medido na linha do tempo")
if fim and not any(e.get("evento") == fim and e.get("o") == "terminou" for e in ev):
    falhas.append(f"«{fim}» não terminou na linha do tempo")
def rotulo(e):
    r = " ".join(str(e[k]) for k in ("trecho", "slot", "fase", "overlay") if k in e)
    return r + " → " + str(e.get("para", "?")) if e.get("trecho") == "troca" else r
juntos = {}
for e in trechos:
    teto = frio_ms if cache == "frio" else float(e.get("teto_ms", 50.0))
    j = juntos.setdefault(rotulo(e), {"vezes": 0, "quadros": 0, "pior": 0.0, "p99": 0.0, "a25": 0, "a50": 0, "a100": 0, "teto": teto})
    j["vezes"] += 1
    j["quadros"] += int(e.get("quadros", 0))
    j["pior"] = max(j["pior"], float(e["pior_ms"]))
    j["p99"] = max(j["p99"], float(e.get("p99_ms", 0.0)))
    j["a25"] += int(e.get("acima_25", 0))
    j["a50"] += int(e.get("acima_50", 0))
    j["a100"] += int(e.get("acima_100", 0))
    j["teto"] = min(j["teto"], teto)
furados = {k: j for k, j in juntos.items() if j["pior"] > j["teto"]}
print(f"    {nome}: {len(trechos)} trechos medidos, {len(juntos)} distintos, {len(furados)} acima do teto")
for k, j in sorted(furados.items(), key=lambda kv: -kv[1]["pior"]):
    falhas.append(f"{k}: pior quadro {j['pior']:.0f} ms (teto {j['teto']:.0f}), p99 {j['p99']:.0f} ms, "
                  f"{j['a25']}/{j['a50']}/{j['a100']} quadros acima de 25/50/100 ms em {j['quadros']} ({j['vezes']} vez(es))")
with open(pasta + "/../quadros.txt", "w", encoding="utf-8") as f:
    f.write("trecho\tvezes\tquadros\tpior_ms\tp99_ms\tacima_25\tacima_50\tacima_100\tteto_ms\n")
    for k, j in juntos.items():
        f.write(f"{k}\t{j['vezes']}\t{j['quadros']}\t{j['pior']:.1f}\t{j['p99']:.1f}\t{j['a25']}\t{j['a50']}\t{j['a100']}\t{j['teto']:.0f}\n")
for x in falhas:
    print(f"FAIL {nome}: {x}")
sys.exit(1 if falhas else 0)
PY
}

autoteste() {
  local d erros=0
  d="$(mktemp -d)"
  caso() {
    local esperado="$1" cache="$2"
    shift 2
    rm -rf "$d/rel" && mkdir -p "$d/rel"
    printf '%s\n' "$@" > "$d/rel/linha-do-tempo-1.jsonl"
    julgar autoteste "$d/rel" "$cache" partida > "$d/saida" 2>&1
    local rc=$?
    if [ "$rc" -ne "$esperado" ]; then
      echo "FAIL autoteste: esperava rc $esperado, veio $rc ($cache: $*)"
      cat "$d/saida"
      erros=$((erros + 1))
    fi
  }
  local fim='{"tipo":"sala","evento":"partida","o":"terminou"}'
  local jogo25='{"tipo":"desempenho","trecho":"sala","slot":"prova","fase":"jogo","pior_ms":24.0,"p99_ms":12.0,"quadros":900,"teto_ms":25.0,"para":"sala prova fim"}'
  local jogo30='{"tipo":"desempenho","trecho":"sala","slot":"prova","fase":"jogo","pior_ms":30.0,"p99_ms":12.0,"acima_25":1,"quadros":900,"teto_ms":25.0,"para":"sala prova fim"}'
  local troca40='{"tipo":"desempenho","trecho":"troca","pior_ms":40.0,"p99_ms":40.0,"quadros":40,"teto_ms":50.0,"para":"lobby"}'
  local troca90='{"tipo":"desempenho","trecho":"troca","pior_ms":90.0,"p99_ms":90.0,"acima_25":1,"acima_50":1,"quadros":40,"teto_ms":50.0,"para":"lobby"}'
  local troca120='{"tipo":"desempenho","trecho":"troca","pior_ms":120.0,"p99_ms":120.0,"acima_25":1,"acima_50":1,"acima_100":1,"quadros":40,"teto_ms":50.0,"para":"lobby"}'
  caso 0 quente "$jogo25" "$troca40" "$fim"
  caso 1 quente "$jogo30" "$troca40" "$fim"
  caso 1 quente "$jogo25" "$troca90" "$fim"
  caso 0 frio "$jogo30" "$troca90" "$fim"
  caso 1 frio "$jogo25" "$troca120" "$fim"
  caso 1 quente "$jogo25" "$troca40"
  caso 1 quente "$fim"
  rm -rf "$d"
  [ "$erros" -eq 0 ] || exit 1
  echo "autoteste da prova de quadro ok — 25 ms na fase de jogo, 50 ms fora dela, ${FRIO_MS} ms com o cache frio, e o fim exigido"
}

case "${1:-}" in
  --autoteste) autoteste; exit 0 ;;
  -h | --ajuda) uso; exit 0 ;;
  "") ;;
  *) uso >&2; exit 2 ;;
esac

[ -n "${DISPLAY:-}" ] || { echo "sem tela (DISPLAY): a prova de quadro roda numa máquina com monitor e placa de vídeo"; exit 2; }
LIGAR=""
for d in /dev/dri /dev/nvidia*; do [ -e "$d" ] && LIGAR="$LIGAR $d"; done
[ -n "$LIGAR" ] || { echo "sem placa de vídeo (/dev/dri, /dev/nvidia*): a prova de quadro não roda no renderizador por software"; exit 2; }

PASTA="${FORJA_QUADRO_PASTA:-$RAIZ/.cache/provas/quadro-$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$PASTA" || exit 2
PASTA="$(cd "$PASTA" && pwd)"
SISTEMA="$(stat -f -c %T "$PASTA")"
case "$SISTEMA" in
  tmpfs | ramfs) echo "a pasta $PASTA está em $SISTEMA: a espera de disco some; use uma pasta no disco"; exit 2 ;;
esac

source "$RAIZ/tests/caixa.sh"
caixa_montar "$PASTA"

if [ -n "${EXPORTADO:-}" ]; then
  [ -x "$EXPORTADO/forja.x86_64" ] || { echo "sem $EXPORTADO/forja.x86_64"; exit 2; }
  cp -a "$EXPORTADO" "$PASTA/jogo"
else
  source "$RAIZ/scripts/engine.sh"
  GODOT="$FORJA_GODOT"
  [ -x "$GODOT" ] || { echo "sem Godot: rode ./run-local.sh uma vez, ou GODOT=<binário>"; exit 2; }
  DADOS="${FORJA_CACHE:-$RAIZ/.cache}/godot-dados"
  [ -f "$DADOS/godot/export_templates/${FORJA_GODOT_VER/-/.}/linux_release.x86_64" ] \
    || { echo "sem os modelos de exportação: scripts/exportar.sh linux os baixa"; exit 2; }
  echo "==> o export release, em $PASTA/jogo"
  mkdir -p "$PASTA/jogo"
  XDG_DATA_HOME="$DADOS" "$GODOT" --headless --path "$RAIZ/godot" --import > "$PASTA/exportar.log" 2>&1
  XDG_DATA_HOME="$DADOS" "$GODOT" --headless --path "$RAIZ/godot" --export-release Linux "$PASTA/jogo/forja.x86_64" >> "$PASTA/exportar.log" 2>&1 \
    && [ -s "$PASTA/jogo/forja.pck" ] || { tail -n 20 "$PASTA/exportar.log"; echo "a exportação falhou ($PASTA/exportar.log)"; exit 2; }
fi
printf '[autoload]\n\nProvaDeQuadro="*%s"\n' "$RAIZ/tests/prova_de_quadro.gd" > "$PASTA/jogo/override.cfg"
EXE="$PASTA/jogo/forja.x86_64"

estacionar() {
  [ -n "${FORJA_ESTACIONAR:-}" ] || return 0
  local n=0
  until $FORJA_ESTACIONAR > /dev/null 2>&1; do
    n=$((n + 1))
    [ -s "$1" ] || [ "$n" -ge 30 ] && return 0
    sleep 2
  done
}

lancar() {
  local fim="$1" log="$2"
  shift 2
  rm -f "$fim"
  if [ -z "${FORJA_JANELA:-}" ]; then
    "$@" > "$log" 2>&1
    echo $? > "$fim"
    return
  fi
  $FORJA_JANELA bash -c 'fim="$0"; log="$1"; shift; "$@" > "$log" 2>&1; echo $? > "$fim"' "$fim" "$log" "$@"
  estacionar "$fim"
  local n=0
  while [ ! -s "$fim" ] && [ "$n" -lt 2000 ]; do
    sleep 2
    n=$((n + 2))
  done
}

FALHAS=0
rodar() {
  local qual="$1" cache="$2" fim="$3" partida="$4"
  shift 4
  local base="$PASTA/$qual" rel="$PASTA/$qual-$cache"
  mkdir -p "$base/dados" "$base/config" "$base/shader" "$rel/relatorios"
  local carga_antes carga_depois
  carga_antes="$(cut -d' ' -f1-3 /proc/loadavg)"
  echo "==> $qual, cache $cache (carga antes: $carga_antes)"
  lancar "$rel/rc" "$rel/jogo.log" env XDG_DATA_HOME="$base/dados" XDG_CONFIG_HOME="$base/config" \
    __GL_SHADER_DISK_CACHE_PATH="$base/shader" __GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1 MESA_SHADER_CACHE_DIR="$base/shader" \
    SDL_AUDIO_DRIVER=dummy QUADRO_PARTIDA="$partida" CAIXA_LIGAR="$LIGAR" \
    timeout --kill-after=10 1800 caixa "$EXE" --display-driver x11 --audio-driver Dummy --resolution 1920x1080 \
    -- --simular=4 --robo --semente=7 --sair-no-fim --relatorios="$rel/relatorios" "$@"
  carga_depois="$(cut -d' ' -f1-3 /proc/loadavg)"
  printf '%s %s: carga antes %s, depois %s\n' "$qual" "$cache" "$carga_antes" "$carga_depois" >> "$PASTA/carga.txt"
  local rc
  rc="$(cat "$rel/rc" 2> /dev/null || echo "?")"
  grep -m1 -E "^(Vulkan|OpenGL).*Using Device" "$rel/jogo.log" | sed 's/^/    /'
  if grep -qiE "llvmpipe|lavapipe|softpipe" "$rel/jogo.log"; then
    echo "FAIL $qual $cache: o jogo abriu no renderizador por software"
    FALHAS=$((FALHAS + 1))
    return
  fi
  [ "$rc" = 0 ] || { echo "FAIL $qual $cache: o jogo saiu com $rc ($rel/jogo.log)"; FALHAS=$((FALHAS + 1)); }
  julgar "$qual $cache" "$rel/relatorios" "$cache" "$fim" || FALHAS=$((FALHAS + 1))
}

echo "==> os relatórios em $PASTA ($SISTEMA)"
for qual in ${QUAIS:-partida fogo}; do
  case "$qual" in
    partida)
      rodar partida frio partida 3
      rodar partida quente partida 3
      ;;
    fogo)
      rodar fogo frio prova_de_fogo "" --prova-de-fogo
      rodar fogo quente prova_de_fogo "" --prova-de-fogo
      ;;
    *) echo "QUAIS: partida ou fogo, não «$qual»"; exit 2 ;;
  esac
done
rm -rf "${PASTA:?}/jogo" "${PASTA:?}/bin" "${PASTA:?}/sys-vazio"
find "$(dirname "$PASTA")" -mindepth 1 -maxdepth 1 -type d -name 'quadro-[0-9]*' -printf '%f\n' | LC_ALL=C sort -r |
  tail -n +6 | while IFS= read -r velha; do rm -rf "${PASTA%/*}/${velha:?}"; done
echo "a carga: $PASTA/carga.txt · os trechos: $PASTA/*/quadros.txt"
[ "$FALHAS" -eq 0 ] || { echo "prova de quadro: $FALHAS rodada(s) fora do orçamento"; exit 1; }
echo "prova de quadro ok — todo trecho dentro do orçamento, cache frio e quente, relatórios em $SISTEMA"
