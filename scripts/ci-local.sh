#!/usr/bin/env bash
set -uo pipefail

uso() {
  cat <<'EOF'
ci-local.sh: o CI do GitHub da Forja, rodado em casa pelo próprio YAML (.github/workflows/), no act.

  bash scripts/ci-local.sh --rapido           o que roda em minutos
  bash scripts/ci-local.sh --completo         tudo o que roda em casa
  bash scripts/ci-local.sh --job NOME[,NOME]  só estes, para triar (o PULA-NO-RAPIDO não vale)
  bash scripts/ci-local.sh --listar           o que roda, o que fica fora e por quê
  bash scripts/ci-local.sh --conferir         diz o que rodaria e sai 1 se rodaria alguma coisa
  bash scripts/ci-local.sh --portoes          os portões, a prova deles e a da esteira, na árvore, sem act nem docker

  com --job:  --sem-passo 'job|nome do passo'  tira um passo da cópia do YAML (repetível)
              --perna RÓTULO                    só esta perna da matriz de runners

O log de cada job vai para $FORJA_CASA/ci-local/<data>/<job>.log (padrão: ~/.local/state/forja-casa);
o resumo é a última linha.

rc: 0 tudo verde · 1 algum vermelho (ou, no --conferir, algo a rodar) · 2 não rodou
    (sem act, sem docker, rede, tabela fora do YAML, argumento ruim).
EOF
}

TABELA="$(cat <<'FIM_DA_TABELA'
# O que esta casa decide sobre cada job dos workflows (forja.yml e rotulos.yml). Medido em 06/10/2026 com o
# act 0.2.89:
#   windows  verde em 167 s (apt, o módulo mingw-w64, a conferência da DLL, o upload do artefato)
#   linux    o forja.yml e o scripts/engine.sh pedem o mesmo Godot (4.7.2-stable; o passo «A versão do Godot
#            é a do engine.sh» reprova se divergirem). Na medida de 06/10 o YAML ainda pedia o 4.4.1 e o job
#            ficou vermelho em «A prova do jogo»; o YAML foi alinhado depois.
#   telas, exportar  dependem do `linux` (needs) e ficam sem medida até ele passar.
#   portoes  só python3 e git, sem Godot: os portões por script (scripts/portoes/rodar.sh), a prova deles e a
#            da esteira. Sem o docker, `--portoes` roda os mesmos três comandos direto na árvore.
ROLA|windows|rapido
ROLA|linux|rapido
ROLA|portoes|rapido
ROLA|telas|completo
ROLA|exportar|completo
# modulo-linux (WU01): o módulo do pacote compilado no contêiner manylinux_2_28 (glibc 2.28); o `linux` precisa dele.
ROLA|modulo-linux|rapido
# gauntlet (WE03): a prova da prova (ADR-003), a prova do jogo limpa e com cada defeito do simulador, em quatro
# pernas de matriz que o gauntlet-pernas tira da lista do simulador. Precisa do `linux` (needs) e do artefato do
# módulo. MEDIDA_DA_PERNA
ROLA|gauntlet-pernas|completo
ROLA|gauntlet|completo
FORA-DE-CASA|release|publica: `gh release create` no servidor, e só roda em tag (`if: startsWith(github.ref, 'refs/tags/')`). Nada sai desta casa para o GitHub.
FORA-DE-CASA|area|rotulos.yml: roda em `pull_request_target` e escreve o rótulo no PR pela API do GitHub (`pull-requests: write`); em casa não há PR nem servidor para receber o rótulo.
FORA-DE-CASA|roteiro|rotulos.yml: roda no evento `issues` e escreve no quadro Roteiro da organização com o segredo `ROTEIRO_TOKEN`; em casa não há issue nem o segredo.
FORA-DE-CASA|enxuto|enxuto.yml: chama o conserto do repositório do Hefesto e grava no ramo do PR pela API do GitHub; em casa quem conserta é o gancho de commit.
FIM_DA_TABELA
)"

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CASA="${FORJA_CASA:-$HOME/.local/state/forja-casa}"
ACT_VER="${FORJA_ACT_VER:-0.2.89}"
ACT_SHA256="${FORJA_ACT_SHA256:-0191d6f1f3b716b5c55820032605d05fc3c1cdbf581ebeff655019e5dd1524c0}"
ACT_URL="https://github.com/nektos/act/releases/download/v${ACT_VER}/act_Linux_x86_64.tar.gz"
DOCKERFILE="$RAIZ/scripts/ci-local/Dockerfile"
BASE="catthehacker/ubuntu:act-24.04"
BASE_22="catthehacker/ubuntu:act-22.04"
EM_PARALELO="${CI_LOCAL_JOBS:-2}"
PERNAS="${CI_LOCAL_PERNAS:-1}"
CACHE_ACOES="${CI_LOCAL_CACHE_ACOES:-$HOME/.cache/act}"
DATA="$(date +%Y-%m-%d_%H%M)"
SAIDA="${CI_LOCAL_SAIDA:-$CASA/ci-local/$DATA}"
REDE_PASSO='\]\s+\|\s+(W: Failed to fetch .*(Temporary failure resolving|Could not resolve)|Temporary failure resolving .|fatal: unable to access .*Could not resolve host|curl: \([67]\) |.*Failed to establish a new connection: \[Errno -[23]\]|(Error: )?getaddrinfo (EAI_AGAIN|ENOTFOUND))'
REDE_ACT='^Error: .*(no such host|dial tcp|Temporary failure in name resolution)'
DOCKER_CAIDO='^(Error: |\[[^]]*\] +(failed to remove container|Error while stop job container)).*(context deadline exceeded|Cannot connect to the Docker daemon)'

modo=""; alvo=""; conferir=0; listar=0; SEM_PASSO=(); SO_PERNA=""
while [ $# -gt 0 ]; do
  case "$1" in
    --rapido) modo=rapido ;;
    --completo) modo=completo ;;
    --job) shift; alvo="${1:-}"; modo=job ;;
    --sem-passo) shift; SEM_PASSO+=("${1:-}") ;;
    --perna) shift; SO_PERNA="${1:-}" ;;
    --listar) listar=1 ;;
    --conferir) conferir=1 ;;
    --portoes) modo=portoes ;;
    -h|--ajuda) uso; exit 0 ;;
    *) echo "ci-local: argumento desconhecido: $1" >&2; exit 2 ;;
  esac
  shift
done

linhas() {
  printf '%s\n' "$TABELA" | grep -vE '^\s*(#|$)'
}
campo() { linhas | awk -F'|' -v t="$1" -v j="$2" -v n="$3" '$1==t && $2==j {print $n}'; }

[ -n "$(linhas)" ] || { echo "ci-local: a tabela de jobs está vazia" >&2; exit 2; }

jobs_do_yaml() {
  local f
  for f in "$RAIZ"/.github/workflows/*.yml; do
    [ -f "$f" ] || continue
    awk -v f="$(basename "$f")" '
      /^jobs:/ {d=1; next}
      d && /^[^ #]/ {d=0}
      d && /^  [A-Za-z0-9_-]+:[[:space:]]*$/ {j=$1; sub(/:$/, "", j); print f, j}' "$f"
  done
}

arquivo_do_job() { jobs_do_yaml | awk -v j="$1" '$2==j {print $1; exit}'; }

conferir_tabela() {
  local erros=0 j dup t p
  while read -r _ j; do
    [ -n "$j" ] || continue
    t="$(linhas | awk -F'|' -v j="$j" '($1=="ROLA" || $1=="FORA-DE-CASA") && $2==j' | wc -l)"
    [ "$t" = 1 ] || { echo "ci-local: o job '$j' está $t vez(es) na tabela (tem de estar uma: ROLA ou FORA-DE-CASA)" >&2; erros=1; }
  done < <(jobs_do_yaml)
  dup="$(jobs_do_yaml | awk '{print $2}' | sort | uniq -d | head -1)"
  [ -z "$dup" ] || { echo "ci-local: o job '$dup' existe em mais de um workflow; a tabela o nomeia só pelo id" >&2; erros=1; }
  while IFS='|' read -r tipo j resto _; do
    [ -n "$j" ] || continue
    jobs_do_yaml | awk -v j="$j" '$2==j {ok=1} END{exit !ok}' \
      || { echo "ci-local: a tabela cita o job '$j', que nenhum workflow tem" >&2; erros=1; }
    case "$tipo" in
      ROLA) case "$resto" in rapido|completo) ;; *) echo "ci-local: ROLA|$j|$resto: o modo é rapido ou completo" >&2; erros=1 ;; esac ;;
      FORA-DE-CASA) [ -n "$resto" ] || { echo "ci-local: FORA-DE-CASA|$j sem motivo" >&2; erros=1; } ;;
      PULA-NO-RAPIDO) passo_existe "$j" "$resto" || { echo "ci-local: PULA-NO-RAPIDO|$j|$resto: o job não tem esse passo" >&2; erros=1; } ;;
      SEM-NEEDS)
        [ -n "$resto" ] || { echo "ci-local: SEM-NEEDS|$j sem a lista de dependências" >&2; erros=1; }
        [ -n "$(linhas | awk -F'|' -v j="$j" '$1=="SEM-NEEDS" && $2==j {print $4}')" ] || { echo "ci-local: SEM-NEEDS|$j sem motivo" >&2; erros=1; } ;;
      *) echo "ci-local: linha de tipo desconhecido: $tipo|$j" >&2; erros=1 ;;
    esac
  done < <(linhas)
  for p in "${SEM_PASSO[@]:-}"; do
    [ -n "$p" ] || continue
    passo_existe "${p%%|*}" "${p#*|}" || { echo "ci-local: --sem-passo '$p': o job não tem esse passo" >&2; erros=1; }
  done
  return "$erros"
}

passo_existe() {
  local f; f="$(arquivo_do_job "$1")"; [ -n "$f" ] || return 1
  awk -v job="$1" -v passo="$2" '
    /^jobs:/ {d=1; next}
    d && /^  [A-Za-z0-9_-]+:[[:space:]]*$/ {a=$1; sub(/:$/, "", a)}
    d && a==job && $0 == "      - name: " passo {ok=1}
    END{exit !ok}' "$RAIZ/.github/workflows/$f"
}

jobs_do_modo() {
  case "$modo" in
    rapido) linhas | awk -F'|' '$1=="ROLA" && $3=="rapido" {print $2}' ;;
    completo) linhas | awk -F'|' '$1=="ROLA" {print $2}' ;;
    job) echo "$alvo" | tr ',' '\n' ;;
  esac
}

if [ "$modo" = portoes ]; then
  bash "$RAIZ/scripts/portoes/rodar.sh"; rc_p=$?
  bash "$RAIZ/tests/prova_dos_portoes.sh"; rc_q=$?
  bash "$RAIZ/tests/prova_da_esteira.sh"; rc_e=$?
  [ "$rc_p" -eq 2 ] && exit 2
  [ "$rc_p" -eq 0 ] && [ "$rc_q" -eq 0 ] && [ "$rc_e" -eq 0 ] && { echo "ci-local --portoes: verde"; exit 0; }
  echo "ci-local --portoes: VERMELHO (portões rc=$rc_p, prova dos portões rc=$rc_q, prova da esteira rc=$rc_e)"; exit 1
fi

if [ "$listar" = 1 ]; then
  conferir_tabela || exit 2
  echo "roda no act:"
  linhas | awk -F'|' '$1=="ROLA" {printf "  %-22s %s\n", $2, $3}'
  echo "fora de casa:"
  linhas | awk -F'|' '$1=="FORA-DE-CASA" {m = $3; for (i = 4; i <= NF; i++) m = m "|" $i; printf "  %-22s %s\n", $2, (length(m) > 110 ? substr(m, 1, 110) "…" : m)}'
  echo "(o motivo inteiro está na TABELA, no começo de scripts/ci-local.sh)"
  exit 0
fi
[ -n "$modo" ] || { echo "ci-local: diga --rapido, --completo ou --job NOME (--ajuda)" >&2; exit 2; }
[ "$modo" != job ] || [ -n "$alvo" ] || { echo "ci-local: --job pede o nome" >&2; exit 2; }
conferir_tabela || exit 2

mapfile -t JOBS < <(jobs_do_modo)
if [ "$modo" = job ]; then
  for j in "${JOBS[@]}"; do
    [ -n "$(campo ROLA "$j" 2)" ] || { echo "ci-local: o job '$j' não roda em casa (ou não existe): $(campo FORA-DE-CASA "$j" 3)" >&2; exit 2; }
  done
fi
if [ "$conferir" = 1 ]; then
  echo "ci-local --conferir ($modo): rodaria ${#JOBS[@]} job(s): ${JOBS[*]}"
  [ "${#JOBS[@]}" -gt 0 ] && exit 1
  exit 0
fi

baixar_act() {
  local tmp tem
  echo "ci-local: não há act; baixando o $ACT_VER da release oficial para $CASA/bin/act" >&2
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/cil-act.XXXXXX")" || return 2
  if ! curl -fsSL -o "$tmp/act.tar.gz" "$ACT_URL"; then
    rm -rf "$tmp"; echo "ci-local: o act não baixou de $ACT_URL (rede?); nada rodou, e nada rodado não é verde" >&2; return 2
  fi
  tem="$(sha256sum "$tmp/act.tar.gz" | cut -d' ' -f1)"
  if [ "$tem" != "$ACT_SHA256" ]; then
    rm -rf "$tmp"
    echo "ci-local: sha256 do act não confere: $tem (esperado $ACT_SHA256); o arquivo foi apagado, nada rodou" >&2
    return 2
  fi
  if ! tar -xzf "$tmp/act.tar.gz" -C "$tmp" act 2>/dev/null || [ ! -f "$tmp/act" ]; then
    rm -rf "$tmp"; echo "ci-local: o pacote do act não tem o binário act; nada rodou" >&2; return 2
  fi
  mkdir -p "$CASA/bin" && install -m 0755 "$tmp/act" "$CASA/bin/act" || { rm -rf "$tmp"; return 2; }
  rm -rf "$tmp"
  echo "ci-local: act $ACT_VER conferido em $CASA/bin/act" >&2
}
ACT=""
for c in "$CASA/bin/act" "$(command -v act 2>/dev/null || true)"; do
  [ -n "$c" ] && [ -x "$c" ] && { ACT="$c"; break; }
done
if [ -z "$ACT" ]; then
  baixar_act || exit 2
  ACT="$CASA/bin/act"
fi
docker info >/dev/null 2>&1 || { echo "ci-local: o docker não responde; nada rodou, e nada rodado não é verde" >&2; exit 2; }

IMAGEM="${CI_LOCAL_IMAGEM:-}"
if [ -z "$IMAGEM" ]; then
  if [ -f "$DOCKERFILE" ]; then
    IMAGEM="forja-ci-local:$(sha256sum "$DOCKERFILE" | cut -c1-10)"
    if ! docker image inspect "$IMAGEM" >/dev/null 2>&1; then
      echo "ci-local: montando a imagem $IMAGEM sobre $BASE (uma vez só; a base baixa uns 570 MB)" >&2
      docker build -q -t "$IMAGEM" -f "$DOCKERFILE" "$RAIZ/scripts/ci-local" >/dev/null 2>&1 \
        || { echo "ci-local: a imagem $IMAGEM não montou (rede?); nada rodou" >&2; exit 2; }
    fi
  else
    IMAGEM="$BASE"
    docker image inspect "$IMAGEM" >/dev/null 2>&1 || docker pull -q "$IMAGEM" >/dev/null 2>&1 \
      || { echo "ci-local: a imagem $IMAGEM não baixou (rede?); nada rodou" >&2; exit 2; }
  fi
fi
IMAGEM_22=""
DOCKERFILE_22="$RAIZ/scripts/ci-local/Dockerfile.ubuntu-22.04"
for j in "${JOBS[@]}"; do
  [ "$(campo ROLA "$j" 4)" = ubuntu-22.04 ] || continue
  if [ -f "$DOCKERFILE_22" ]; then
    IMAGEM_22="forja-ci-local-22:$(sha256sum "$DOCKERFILE_22" | cut -c1-10)"
    if ! docker image inspect "$IMAGEM_22" >/dev/null 2>&1; then
      echo "ci-local: montando a imagem $IMAGEM_22 sobre $BASE_22 (uma vez só)" >&2
      docker build -q -t "$IMAGEM_22" -f "$DOCKERFILE_22" "$RAIZ/scripts/ci-local" >/dev/null 2>&1 \
        || { echo "ci-local: a imagem $IMAGEM_22 (do job $j) não montou (rede?); nada rodou" >&2; exit 2; }
    fi
  else
    docker image inspect "$BASE_22" >/dev/null 2>&1 || docker pull -q "$BASE_22" >/dev/null 2>&1 \
      || { echo "ci-local: a imagem $BASE_22 (do job $j) não baixou (rede?); nada rodou" >&2; exit 2; }
    IMAGEM_22="$BASE_22"
  fi
done

mkdir -p "$SAIDA" "$CASA/ci-local/artefatos"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/cil.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT

ARV="$TMP/arvore"
clonar() {
  local sha ramo
  sha="$(git -C "$RAIZ" rev-parse HEAD)" && ramo="$(git -C "$RAIZ" symbolic-ref -q --short HEAD || true)" \
    && git clone -q --no-checkout "$RAIZ" "$ARV" || return 1
  if [ -n "$ramo" ]; then git -C "$ARV" symbolic-ref HEAD "refs/heads/$ramo"; else git -C "$ARV" update-ref --no-deref HEAD "$sha"; fi
  git -C "$ARV" reset -q "$sha"
}
clonar 2>/dev/null || { echo "ci-local: não clonou $RAIZ; nada rodou" >&2; exit 2; }
git -C "$RAIZ" checkout-index -a -f --prefix="$ARV/" 2>/dev/null \
  || { echo "ci-local: não exportou o índice de $RAIZ; nada rodou" >&2; exit 2; }

tirar_passo() {
  awk -v job="$2" -v passo="$3" '
    /^jobs:/ {emjobs=1}
    emjobs && /^  [A-Za-z0-9_-]+:[[:space:]]*$/ {atual=$1; sub(/:$/, "", atual)}
    pula && (/^      - / || /^  [A-Za-z0-9_-]+:/ || /^[^ #]/) {pula=0}
    atual==job && $0 == "      - name: " passo {pula=1}
    !pula {print}' "$1" > "$1.n" && mv "$1.n" "$1"
}
tirar_needs() {
  awk -v job="$2" -v tirar="$3" '
    BEGIN {n = split(tirar, t, ","); for (i = 1; i <= n; i++) fora[t[i]] = 1}
    /^jobs:/ {emjobs=1}
    emjobs && /^  [A-Za-z0-9_-]+:[[:space:]]*$/ {atual=$1; sub(/:$/, "", atual)}
    atual==job && /^    needs:/ {
      v = $0; sub(/^    needs:[[:space:]]*/, "", v); gsub(/[\[\]]/, "", v)
      m = split(v, d, /[[:space:]]*,[[:space:]]*/); resto = ""
      for (i = 1; i <= m; i++) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", d[i]); if (d[i] != "" && !(d[i] in fora)) resto = resto (resto == "" ? "" : ", ") d[i] }
      if (resto != "") print "    needs: [" resto "]"
      next
    }
    {print}' "$1" > "$1.n" && mv "$1.n" "$1"
}
REF_DO_RELEASE='^( +)ref: \$\{\{ github\.event\.inputs\.tag \|\| github\.ref \}\}[[:space:]]*$'
tirar_ref() { sed -E "s/$REF_DO_RELEASE/\1lfs: false/" "$1" > "$1.n" && mv "$1.n" "$1"; }
IMAGEM_DO_CONTEINER='^      image: [^ ]+[[:space:]]*$'
com_node() {
  local img nova
  img="$(sed -nE 's/^      image: ([^ ]+)[[:space:]]*$/\1/p' "$1" | head -1)"
  nova="forja-ci-local-node:$(printf '%s' "$img" | sha256sum | cut -c1-10)"
  if ! docker image inspect "$nova" >/dev/null 2>&1; then
    echo "ci-local: o act não põe o node no contêiner do job, como o runner do GitHub põe; montando $nova sobre $img" >&2
    printf 'FROM %s AS node\nFROM %s\nCOPY --from=node /opt/acttoolcache/node/24.19.0/x64/bin/node /usr/local/bin/node\n' "$IMAGEM" "$img" \
      | docker build -q -t "$nova" - >/dev/null 2>&1 \
      || { echo "ci-local: a imagem $nova não montou (rede?)" >&2; return 1; }
  fi
  sed -E "s|^      image: [^ ]+[[:space:]]*$|      image: $nova|" "$1" > "$1.n" && mv "$1.n" "$1"
}
yaml_de() {
  local job="$1" f copia="$TMP/$1.yml" mudou=0 p
  f="$(arquivo_do_job "$job")"; [ -n "$f" ] || return 1
  f="$ARV/.github/workflows/$f"
  cp "$f" "$copia"
  if grep -qE "$REF_DO_RELEASE" "$copia"; then tirar_ref "$copia"; mudou=1; fi
  if grep -qE "$IMAGEM_DO_CONTEINER" "$copia"; then com_node "$copia" || return 1; mudou=1; fi
  if [ "$modo" = rapido ]; then
    while IFS= read -r p; do [ -n "$p" ] && { tirar_passo "$copia" "$job" "$p"; mudou=1; }; done < <(campo PULA-NO-RAPIDO "$job" 3)
  fi
  for p in "${SEM_PASSO[@]:-}"; do
    [ -n "$p" ] && [ "${p%%|*}" = "$job" ] && { tirar_passo "$copia" "$job" "${p#*|}"; mudou=1; }
  done
  while IFS='|' read -r _ o_job deps _; do
    [ -n "$o_job" ] && { tirar_needs "$copia" "$o_job" "$deps"; mudou=1; }
  done < <(linhas | awk -F'|' '$1=="SEM-NEEDS"')
  if [ "$mudou" = 1 ]; then echo "$copia"; else echo "$f"; fi
}

SUJA=""
if ! git -C "$RAIZ" diff --cached --quiet HEAD -- 2>/dev/null; then SUJA=" (índice com mudança não commitada)"; fi

chamar_act() {
  local job="$1" yml="$2" log="$3" porta="$4" rotulo="${5:-}" extras=() cache rc
  cache="$TMP/acoes-$job${rotulo:+-$rotulo}"
  mkdir -p "$CACHE_ACOES"
  cp -a "$CACHE_ACOES/." "$cache/" 2>/dev/null || mkdir -p "$cache"
  if [ -n "$rotulo" ]; then
    extras+=(--matrix "os:$rotulo")
    [ "$rotulo" = ubuntu-22.04 ] && extras+=(-P "ubuntu-22.04=$IMAGEM_22")
  fi
  (
    cd "$ARV" || exit 2
    "$ACT" push -W "$yml" -j "$job" \
      -P "ubuntu-latest=$IMAGEM" -P "ubuntu-24.04=$IMAGEM" "${extras[@]}" \
      --pull=false --rm --container-architecture linux/amd64 "${OFFLINE[@]}" \
      --action-cache-path "$cache" \
      --artifact-server-path "$CASA/ci-local/artefatos" \
      --artifact-server-addr 127.0.0.1 --artifact-server-port "$porta" \
      --cache-server-addr 127.0.0.1 \
      --concurrent-jobs "$PERNAS" \
      --env RUNNER_TOOL_CACHE=/tmp/hostedtoolcache --env AGENT_TOOLSDIRECTORY=/tmp/hostedtoolcache \
      --env GIT_CONFIG_COUNT=1 --env GIT_CONFIG_KEY_0=safe.directory --env 'GIT_CONFIG_VALUE_0=*' \
      ${CI_LOCAL_ACT_EXTRA:-} >"$log" 2>&1
  )
  rc=$?
  ( flock 9; cp -an "$cache/." "$CACHE_ACOES/" 2>/dev/null ) 9>"$CACHE_ACOES/.trava"
  rm -rf "$cache"
  return "$rc"
}

INICIO_DO_PASSO=$'\xe2\xad\x90 Run '
FALHA_DO_PASSO=$'\xe2\x9d\x8c  Failure - '
so_a_rede_reprovou() {
  local log="$1" redes act_rede=0
  redes="$(grep -nE -e "$REDE_PASSO" "$log" | cut -d: -f1 | tr '\n' ' ')"
  grep -qE "$REDE_ACT" "$log" && act_rede=1
  awk -v redes="$redes" -v act="$act_rede" -v run="$INICIO_DO_PASSO" -v falha="$FALHA_DO_PASSO" '
    BEGIN { n = split(redes, r, " "); for (i = 1; i <= n; i++) eh[r[i]] = 1 }
    { p = ""; if (match($0, /^\[[^]]*\]/)) p = substr($0, 1, RLENGTH) }
    p != "" && index($0, run) { rede[p] = 0 }
    p != "" && (NR in eh) { rede[p] = 1 }
    p != "" && index($0, falha) { f++; if (rede[p] || (act && index($0, "Set up job"))) fr++ }
    END { exit !((f > 0 && f == fr) || (f == 0 && (n > 0 || act))) }' "$log"
}

rodar_job() {
  local job="$1" i="$2" yml log rc=0 r ini porta rot rotulos=("")
  log="$SAIDA/$job.log"
  ini=$(date +%s)
  yml="$(yaml_de "$job")" || { echo "ci-local: o job '$job' não está em workflow nenhum" > "$log"; echo 2 > "$SAIDA/$job.rc"; return 2; }
  porta=$((20000 + ($$ % 1000) * 40 + i % 40))
  [ "$(campo ROLA "$job" 4)" = ubuntu-22.04 ] && rotulos=(ubuntu-24.04 ubuntu-22.04)
  [ -n "$SO_PERNA" ] && [ "${#rotulos[@]}" -gt 1 ] && rotulos=("$SO_PERNA")
  : > "$log"
  for rot in "${rotulos[@]}"; do
    if [ -z "$rot" ]; then
      chamar_act "$job" "$yml" "$log" "$porta"; r=$?
    else
      chamar_act "$job" "$yml" "$log.$rot" "$porta" "$rot"; r=$?
      { echo "=== a perna $rot (rc=$r)"; cat "$log.$rot"; } >> "$log"; rm -f "$log.$rot"
    fi
    if [ "$r" != 0 ]; then case "$rc" in 0 | 2) rc=$r ;; esac; fi
  done
  if [ "$rc" != 0 ] && [ "$rc" != 2 ] && so_a_rede_reprovou "$log"; then
    echo "ci-local: a rede caiu no meio deste job; ele não rodou de verdade (o log tem a linha)" >> "$log"
    echo rede > "$SAIDA/$job.motivo"; rc=2
  elif [ "$rc" != 0 ] && [ "$rc" != 2 ] && ! grep -qF "$FALHA_DO_PASSO" "$log" && grep -qE "$DOCKER_CAIDO" "$log"; then
    echo "ci-local: o docker não respondeu a tempo neste job; ele não rodou de verdade (o log tem a linha)" >> "$log"
    echo docker > "$SAIDA/$job.motivo"; rc=2
  fi
  echo "$rc" > "$SAIDA/$job.rc"
  echo $(( $(date +%s) - ini )) > "$SAIDA/$job.seg"
  return "$rc"
}

acoes_em_falta() {
  local j f u ref
  for j in "${JOBS[@]}"; do
    f="$(arquivo_do_job "$j")"; [ -n "$f" ] || continue
    grep -hoE 'uses: *[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+[^ ]*@[^ ]+' "$ARV/.github/workflows/$f"
  done | sed -E 's/^uses: *//' | sort -u | while read -r u; do
    case "$u" in actions/checkout@*) continue ;; esac
    ref="${u#*@}"; u="${u%%@*}"
    [ -d "$CACHE_ACOES/$(echo "$u" | cut -d/ -f1,2 | tr / -)@${ref//\//-}" ] || echo "$u@$ref"
  done
}
OFFLINE=()
if [ -z "$(acoes_em_falta)" ]; then OFFLINE=(--action-offline-mode); fi

needs_do_job() {
  local f tira; f="$(arquivo_do_job "$1")"; [ -n "$f" ] || return 0
  tira=",$(campo SEM-NEEDS "$1" 3),"
  awk -v job="$1" '
    /^jobs:/ {emjobs=1}
    emjobs && /^  [A-Za-z0-9_-]+:[[:space:]]*$/ {atual=$1; sub(/:$/, "", atual)}
    atual==job && /^    needs:/ {v=$0; sub(/^    needs:[[:space:]]*/, "", v); gsub(/[\[\]]/, "", v); n=split(v, d, /[[:space:]]*,[[:space:]]*/); for (i=1;i<=n;i++) if (d[i] != "") print d[i]}
  ' "$RAIZ/.github/workflows/$f" | while read -r d; do case "$tira" in *",$d,"*) ;; *) echo "$d" ;; esac; done
}
plano_do_job() {
  local fila=("$1") visto=" " atual d
  while [ "${#fila[@]}" -gt 0 ]; do
    atual="${fila[0]}"; fila=("${fila[@]:1}")
    case "$visto" in *" $atual "*) continue ;; esac
    visto="$visto$atual "
    while read -r d; do [ -n "$d" ] && fila+=("$d"); done < <(needs_do_job "$atual")
  done
  for d in $visto; do echo "$d"; done
}
declare -A COBERTO=()
for j in "${JOBS[@]}"; do
  for k in "${JOBS[@]}"; do
    [ "$j" != "$k" ] && plano_do_job "$k" | grep -qx "$j" && { COBERTO[$j]=$k; break; }
  done
done

INI=$(date +%s)
i=0
for j in "${JOBS[@]}"; do
  [ -n "$j" ] || continue
  [ -z "${COBERTO[$j]:-}" ] || continue
  while [ "$(jobs -rp | wc -l)" -ge "$EM_PARALELO" ]; do wait -n 2>/dev/null || true; done
  ( while read -r d; do exec {trava}>"$TMP/trava-$d"; flock "$trava"; done < <(plano_do_job "$j" | sort)
    rodar_job "$j" "$i"; rc=$?
    if [ "$rc" = 0 ]; then echo "ci-local: $j verde ($(cat "$SAIDA/$j.seg")s)" >&2
    elif [ "$rc" = 2 ]; then echo "ci-local: $j NÃO RODOU$([ -f "$SAIDA/$j.motivo" ] && echo " ($(cat "$SAIDA/$j.motivo"))") (log $SAIDA/$j.log)" >&2
    else echo "ci-local: $j VERMELHO rc=$rc (log $SAIDA/$j.log)" >&2; fi ) &
  i=$((i + 1))
done
wait
for j in "${!COBERTO[@]}"; do
  k="${COBERTO[$j]}"
  cp "$SAIDA/$k.rc" "$SAIDA/$j.rc" 2>/dev/null || echo 2 > "$SAIDA/$j.rc"
  echo "rodou dentro do plano de $k: veja $SAIDA/$k.log" > "$SAIDA/$j.log"
  echo "ci-local: $j rodou dentro do plano de $k (rc=$(cat "$SAIDA/$j.rc"))" >&2
done

VERDE=(); VERMELHO=(); NAO_RODOU=()
for j in "${JOBS[@]}"; do
  [ -n "$j" ] || continue
  rc="$(cat "$SAIDA/$j.rc" 2>/dev/null || echo 2)"
  case "$rc" in 0) VERDE+=("$j") ;; 2) NAO_RODOU+=("$j") ;; *) VERMELHO+=("$j") ;; esac
done

FORA=$(linhas | awk -F'|' '$1=="FORA-DE-CASA"' | wc -l)
RES="ci-local --$modo: ${#VERDE[@]} verde(s), ${#VERMELHO[@]} vermelho(s)"
[ "${#VERMELHO[@]}" -gt 0 ] && RES="$RES [${VERMELHO[*]}]"
RES="$RES, ${#NAO_RODOU[@]} não rodado(s)"
[ "${#NAO_RODOU[@]}" -gt 0 ] && RES="$RES [${NAO_RODOU[*]}]"
RES="$RES; $FORA fora de casa declarado(s); $(( $(date +%s) - INI ))s; logs em $SAIDA$SUJA"
mkdir -p "$CASA/ci-local"
REPO="$(git -C "$RAIZ" remote get-url origin 2>/dev/null | sed -E 's#.*[/:]##; s#\.git$##')"
[ -n "$REPO" ] || REPO="$(basename "$(dirname "$(git -C "$RAIZ" rev-parse --path-format=absolute --git-common-dir 2>/dev/null || echo "$RAIZ/.git")")")"
printf '%s|%s|%s|%s\n' "$(date +%Y-%m-%dT%H:%M)" "$REPO" "$(git -C "$RAIZ" rev-parse --short=12 HEAD 2>/dev/null || echo -)" "$RES" \
  > "$CASA/ci-local/ultimo-$modo.txt"
echo "$RES"
[ "${#VERMELHO[@]}" -gt 0 ] && exit 1
[ "${#NAO_RODOU[@]}" -gt 0 ] && exit 2
exit 0
