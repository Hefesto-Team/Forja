#!/usr/bin/env python3
import argparse
import fnmatch
import json
import re
import sys
from pathlib import Path

QUADRO = "docs/jogo/tarefas/README.md"
ESPERA = "docs/jogo/o-time/ESPERA-ELA.md"
SECAO = re.compile(r"^##\s+([A-Z])\s+—\s+(.+?)\s*$")
LINHA = re.compile(r"^\|\s*\[?([A-Z][A-Za-z0-9]*)(?:\]\(([^)]+)\))?\s*\|(.*)\|\s*$")
LINK_MD = re.compile(r"\[([^\]]*)\]\([^)]*\)")
CRASE = re.compile(r"`([^`\s]+)`")
PREFIXOS = ("godot/", "scripts/", "tests/", "docs/", "nativo/", "src/", "include/", "cmake/", "tools/",
            "udev/", "oficina/", "experimental/", "third_party/", ".github/")
ESTADOS = ["a fazer", "enriquecida", "pronta", "em voo", "conferida", "jogada", "feito", "espera o André"]
SINONIMOS = {"fazendo": "em voo"}
NO_AR = {"em voo", "conferida", "jogada"}


def estado_de(texto: str):
    t = texto.strip()
    baixo = t.lower()
    if not baixo:
        return "a fazer", None
    for e in ESTADOS + list(SINONIMOS):
        if baixo.startswith(e.lower()) and not baixo[len(e):len(e) + 1].isalnum():
            resto = t[len(e):].strip(" ,:—-")
            m = re.match(r"^\(([^)]+)\)", resto)
            conjunto = (m.group(1) if m else resto.split(",")[0]).strip(" `*") or None
            return SINONIMOS.get(e, e), conjunto
    return None, t


def partes_da_ficha(texto: str):
    achou, atual, corpo = {}, None, []
    for linha in texto.splitlines():
        if linha.startswith("## "):
            if atual is not None:
                achou[atual] = "\n".join(corpo)
            atual, corpo = linha[3:].strip().lower(), []
        elif atual is not None:
            corpo.append(linha)
    if atual is not None:
        achou[atual] = "\n".join(corpo)
    return achou


def caminhos(texto: str, raiz: Path):
    vistos = []
    for c in CRASE.findall(texto):
        c = re.sub(r":\d+(?:[-–]\d+)?$", "", c.strip().rstrip(".,;)"))
        ok = c.startswith(PREFIXOS) or ("/" not in c and (raiz / c).is_file())
        if ok and c not in vistos:
            vistos.append(c)
    return vistos


def arquivos_da_ficha(arq: Path, raiz: Path):
    try:
        partes = partes_da_ficha(arq.read_text(encoding="utf-8"))
    except OSError:
        return [], True
    if "arquivos que mudam" in partes:
        return caminhos(partes["arquivos que mudam"], raiz), False
    resto = "\n".join(v for k, v in partes.items() if k not in ("ler antes", "provas"))
    return caminhos(resto, raiz), True


def cruzam(a: str, b: str) -> bool:
    if a == b:
        return True
    for x, y in ((a, b), (b, a)):
        if x.endswith("/") and y.startswith(x):
            return True
        if any(ch in x for ch in "*?[") and fnmatch.fnmatch(y, x):
            return True
    return False


def cruzamento(lista_a, lista_b):
    return sorted({a for a in lista_a for b in lista_b if cruzam(a, b)})


class EstadoDesconhecido(Exception):
    pass


def ler_quadro(raiz: Path):
    ruins = []
    secoes, atual = [], None
    for linha in (raiz / QUADRO).read_text(encoding="utf-8").splitlines():
        m = SECAO.match(linha)
        if m:
            nome = LINK_MD.sub(r"\1", m.group(2))
            apelido = re.match(r"^(S\d+)\s+—", nome)
            atual = {"letra": m.group(1), "nome": nome, "apelido": apelido.group(1) if apelido else None,
                     "fichas": []}
            secoes.append(atual)
            continue
        if linha.startswith("## "):
            atual = None
            continue
        m = LINHA.match(linha)
        if m and atual is not None:
            cols = [c.strip() for c in m.group(3).split("|")]
            if len(cols) < 4:
                continue
            estado, conjunto = estado_de(cols[-1])
            if estado is None:
                ruins.append(f"{m.group(1)}: «{cols[-1]}»")
                continue
            atual["fichas"].append({"codigo": m.group(1), "arquivo": m.group(2), "titulo": cols[0],
                                    "depende": cols[-2], "estado": estado, "conjunto": conjunto})
    if ruins:
        raise EstadoDesconhecido(ruins)
    return [s for s in secoes if s["fichas"]]


def marcar(raiz: Path, ficha: str, estado: str) -> int:
    if estado_de(estado)[0] is None or not estado.strip() or "|" in estado or "\n" in estado:
        print(f"esteira: «{estado}» não é estado de ficha; os estados: {', '.join(ESTADOS)} "
              f"(docs/jogo/o-time/a-esteira.md#os-estados-de-uma-ficha)", file=sys.stderr)
        return 2
    velho = next((s for s in SINONIMOS if estado.strip().lower().startswith(s)), None)
    if velho:
        print(f"esteira: «{velho}» é o nome antigo; marque «{SINONIMOS[velho]}» com o nome", file=sys.stderr)
        return 2
    caminho = raiz / QUADRO
    linhas = caminho.read_text(encoding="utf-8").split("\n")
    achou = [i for i, l in enumerate(linhas) if (m := LINHA.match(l)) and m.group(1) == ficha]
    if len(achou) != 1:
        print(f"esteira: a ficha {ficha} está {len(achou)} vezes no quadro; nada mudou", file=sys.stderr)
        return 2
    i = achou[0]
    corpo = linhas[i].rstrip().rstrip("|")
    antes = corpo[corpo.rindex("|") + 1:].strip()
    linhas[i] = f"{corpo[:corpo.rindex('|') + 1]} {estado.strip()} |"
    caminho.write_text("\n".join(linhas), encoding="utf-8")
    print(f"{ficha}: de «{antes}» para «{estado.strip()}»")
    return 0


def ler_espera(raiz: Path):
    p = raiz / ESPERA
    if not p.is_file():
        return []
    linhas = []
    for linha in p.read_text(encoding="utf-8").splitlines():
        if not linha.startswith("|") or set(linha.replace("|", "").strip()) <= {"-", " "}:
            continue
        cols = [c.strip() for c in linha.strip().strip("|").split("|")]
        if len(cols) < 3 or cols[0].lower() == "desde":
            continue
        linhas.append({"desde": cols[0], "decide": cols[1], "espera": cols[2]})
    return linhas


def dependencias(texto: str, codigos, por_letra, apelidos):
    t = re.sub(r"\([^)]*\)", " ", texto)
    deps = []
    ref = lambda x: apelidos.get(x, x if x in por_letra else None)  # noqa: E731
    letras = list(por_letra)

    def faixa(m):
        a, b = ref(m.group(1)), ref(m.group(2)) if m.group(2) else None
        if a is None:
            return m.group(0)
        if b is None:
            alvo = [a]
        else:
            i, j = letras.index(a), letras.index(b)
            alvo = letras[min(i, j):max(i, j) + 1]
        for letra in alvo:
            deps.extend(por_letra[letra])
        return " "

    t = re.sub(r"seç(?:ão|ões)\s+([A-Z]\d*)(?:\s+a\s+([A-Z]\d*))?", faixa, t)
    t = re.sub(r"\b(S\d+)\s+a\s+(S\d+)\b", lambda m: faixa(m) if m.group(1) in apelidos else m.group(0), t)
    for tok in re.findall(r"\b[A-Z][A-Z0-9]*\d*\b", t):
        if tok in codigos:
            deps.append(tok)
    sobra = re.sub(r"\b[A-Z][0-9]*\b", lambda m: "" if m.group(0) in codigos else m.group(0), t)
    sobra = re.sub(r"(?:[\s,;—–]|\be\b)+", " ", sobra).strip(" .")
    vazias = {"a", "as", "o", "os", "e", "de", "da", "do", "com", "pronta", "prontas", "feita", "feitas"}
    sobra = "" if all(p.lower() in vazias for p in sobra.split()) else sobra
    return list(dict.fromkeys(deps)), sobra


def main() -> int:
    ap = argparse.ArgumentParser(description="O que a esteira despacha agora, em JSON.")
    ap.add_argument("--raiz", type=Path, default=Path(__file__).resolve().parent.parent)
    ap.add_argument("--bases", default="F,H,V,X", help="as seções que não esperam enriquecimento")
    ap.add_argument("--limite", type=int, default=4, help="conjuntos juntos, contando os em voo")
    ap.add_argument("--marcar", nargs=2, metavar=("FICHA", "ESTADO"), help="muda o estado da ficha no quadro")
    a = ap.parse_args()
    raiz = a.raiz.resolve()
    bases = {b.strip() for b in a.bases.split(",") if b.strip()}
    try:
        if a.marcar:
            return marcar(raiz, *a.marcar)
        secoes = ler_quadro(raiz)
    except OSError as e:
        print(f"esteira: não li o quadro: {e}", file=sys.stderr)
        return 2
    except EstadoDesconhecido as e:
        print("esteira: estado fora da lista no quadro (os estados: docs/jogo/o-time/a-esteira.md"
              "#os-estados-de-uma-ficha):", file=sys.stderr)
        for r in e.args[0]:
            print(f"  {r}", file=sys.stderr)
        return 2
    espera = ler_espera(raiz)
    pasta = (raiz / QUADRO).parent

    fichas = {f["codigo"]: (s, f) for s in secoes for f in s["fichas"]}
    por_letra = {s["letra"]: [f["codigo"] for f in s["fichas"]] for s in secoes}
    apelidos = {s["apelido"]: s["letra"] for s in secoes if s["apelido"]}
    em_texto = {}
    for s in secoes:
        for f in s["fichas"]:
            f["deps"], sobra = dependencias(f["depende"], fichas, por_letra, apelidos)
            if sobra and f["estado"] != "feito":
                em_texto[f["codigo"]] = sobra
            f["arquivos"], f["estimado"] = arquivos_da_ficha(pasta / f["arquivo"], raiz) if f["arquivo"] else ([], False)

    em_voo = {}
    for s in secoes:
        for f in s["fichas"]:
            if f["estado"] in NO_AR:
                nome = f["conjunto"] or f"secao-{s['letra']}"
                c = em_voo.setdefault(nome, {"secoes": [], "fichas": [], "arquivos": []})
                if s["letra"] not in c["secoes"]:
                    c["secoes"].append(s["letra"])
                c["fichas"].append(f["codigo"])
                c["arquivos"] = list(dict.fromkeys(c["arquivos"] + f["arquivos"]))

    def segura(linha, s):
        texto = f"{linha['decide']} {linha['espera']}"
        if (re.search(r"\benriquecimento\b", texto, re.I) and s["letra"] not in bases
                and any(f["estado"] == "a fazer" for f in s["fichas"])):
            return True
        if re.search(rf"\bse[çc](?:ão|ões)\s+{s['letra']}\b", texto):
            return True
        codigos = {f["codigo"] for f in s["fichas"]}
        if any(tok in codigos for tok in re.findall(r"\b[A-Z]\d+\b", texto)):
            return True
        return any("ESPERA-ELA" in f["depende"] for f in s["fichas"] if f["estado"] != "feito")

    saida_espera = []
    for linha in espera:
        saida_espera.append(dict(linha, segura=[s["letra"] for s in secoes
                                                if any(f["estado"] != "feito" for f in s["fichas"])
                                                and segura(linha, s)]))

    prontas, bloqueadas = [], []
    for s in secoes:
        abertas = [f for f in s["fichas"] if f["estado"] != "feito"]
        if not abertas or any(f["estado"] in NO_AR for f in s["fichas"]):
            continue
        motivos = []
        aceitos = {"pronta", "a fazer"} if s["letra"] in bases else {"pronta"}
        falta = [f"{f['codigo']} ({f['estado']})" for f in abertas if f["estado"] not in aceitos]
        if falta:
            motivos.append("a enriquecer ou revisar: " + ", ".join(falta))
        dentro = {f["codigo"] for f in s["fichas"]}
        fora = []
        for f in abertas:
            for d in f["deps"]:
                if d not in dentro and fichas[d][1]["estado"] != "feito":
                    fora.append(f"{d} ({fichas[d][1]['estado']})")
        if fora:
            motivos.append("dependências não feitas: " + ", ".join(dict.fromkeys(fora)))
        seguram = [l["decide"] for l in espera if segura(l, s)]
        if seguram:
            motivos.append("espera a Vitória: " + "; ".join(seguram))
        arquivos = list(dict.fromkeys(a for f in abertas for a in f["arquivos"]))
        for nome, c in em_voo.items():
            x = cruzamento(arquivos, c["arquivos"])
            if x:
                motivos.append(f"arquivos em voo com {nome}: " + ", ".join(x))
        if motivos:
            bloqueadas.append({"secao": s["letra"], "motivos": motivos})
            continue
        prontas.append({"secao": s["letra"], "nome": s["nome"], "base": s["letra"] in bases,
                        "fichas": [f["codigo"] for f in abertas],
                        "caminhos": [str((pasta / f["arquivo"]).relative_to(raiz)) for f in abertas],
                        "arquivos": arquivos, "estimado": [f["codigo"] for f in abertas if f["estimado"]]})

    vagas = max(0, a.limite - len(em_voo))
    escolhidas, na_fila = [], []
    for p in prontas:
        if len(escolhidas) >= vagas:
            na_fila.append({"secao": p["secao"], "motivo": f"o limite de {a.limite} conjuntos juntos"})
            continue
        x = [(e["secao"], cruzamento(p["arquivos"], e["arquivos"])) for e in escolhidas]
        x = [(sec, arqs) for sec, arqs in x if arqs]
        if x:
            na_fila.append({"secao": p["secao"], "motivo": "; ".join(
                f"arquivos com a seção {sec}: {', '.join(arqs)}" for sec, arqs in x)})
            continue
        escolhidas.append(p)

    json.dump({"prontas_para_despachar": escolhidas, "na_fila": na_fila, "em_voo": em_voo,
               "espera_ela": saida_espera, "bloqueadas": bloqueadas, "dependencias_em_texto": em_texto},
              sys.stdout, ensure_ascii=False, indent=2)
    print()
    return 0


if __name__ == "__main__":
    sys.exit(main())
