#!/usr/bin/env bash
set -u
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
source "$RAIZ/scripts/engine.sh"
GODOT="$FORJA_GODOT"
[ -x "$GODOT" ] || { echo "sem Godot: rode ./run-local.sh uma vez, ou GODOT=<binário>"; exit 2; }
command -v xvfb-run > /dev/null || { echo "sem xvfb-run (o pacote xvfb)"; exit 2; }

TMP="$(mktemp -d /tmp/forja-espera-viva-XXXXXX)"
trap 'rm -rf "$TMP"' EXIT
source "$RAIZ/tests/caixa.sh"
caixa_montar "$TMP"
printf 'Sink #593\n\tName: no_do_radio_000001\n\tDescription: Alto-falante do Controle 1 (DualSense Wireless Controller)\n\tSample Specification: s16le 2ch 48000Hz\n' > "$TMP/sinks"
export SERVIDOR_DE_MENTIRA="$TMP/sinks"
SAIDA="$(realpath -m "${1:-$TMP/saida}")"
mkdir -p "$SAIDA"
caixa "$GODOT" --headless --path "$RAIZ/godot" --import --quit > "$TMP/import.log" 2>&1

FALHAS=0
for sala in ${SALAS:-centelha impacto prova galeria}; do
  for movimento in ${MOVIMENTOS:-normal reduzido}; do
    rel="$TMP/relatorios-$sala-$movimento"
    pasta="$SAIDA/$sala-$movimento"
    mkdir -p "$rel" "$pasta"
    echo "==> $sala ($movimento)"
    timeout "${LIMITE_S:-1800}" env -u WAYLAND_DISPLAY xvfb-run -a -s "-screen 0 640x360x24" \
      caixa "$GODOT" --rendering-driver opengl3 --audio-driver Dummy --display-driver x11 --fixed-fps 60 \
      --path "$RAIZ/godot" --resolution 640x360 res://testes/espera_viva.tscn \
      -- --simular=4 --robo=bom --semente=7 --relatorios="$rel" --saida="$pasta" --qual="$sala" --movimento="$movimento" \
      > "$pasta/espera.log" 2>&1
    rc=$?
    grep -E "^espera viva|^REPROVADA|SCRIPT ERROR" "$pasta/espera.log" | head -8
    [ "$rc" -eq 0 ] || { echo "FAIL $sala ($movimento) reprovou (rc=$rc)"; FALHAS=$((FALHAS + 1)); }
  done
done
[ "$FALHAS" -eq 0 ] || { echo "espera viva: $FALHAS sala(s) reprovada(s)"; exit 1; }
echo "espera viva ok: nenhuma sala parada mais de 5 s${1:+ ($1)}"
