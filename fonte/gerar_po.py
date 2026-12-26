#!/usr/bin/env python3
"""Gera languages/ptbr_complemento.po a partir de t1.txt, t2.txt e correcoes.txt.
Uso: gerar_po.py <pasta com po.py> <strings.pot> <portuguese_br.po oficial>"""
import re, sys, pathlib
sys.path.insert(0, sys.argv[1]); import po
aqui = pathlib.Path(__file__).parent
pot, pt = po.load(sys.argv[2]), po.load(sys.argv[3])
faltam = [k for k, v in pot.items() if v[0] and not pt[k][1]]
grupos = {}
for k in faltam: grupos.setdefault(pot[k][0], []).append(k)
grupos = list(grupos.items())
trad = {}
for f in ("t1.txt", "t2.txt"):
    for l in (aqui / f).read_text("utf-8").splitlines():
        n, t = l.split("|", 1); assert int(n) not in trad, n; trad[int(n)] = t
erros = []
if set(trad) != set(range(len(grupos))): erros.append(f"faltam índices {sorted(set(range(len(grupos))) ^ set(trad))[:20]}")
saida = {k: trad[i] for i, (_, ks) in enumerate(grupos) for k in ks}
fix = {}
for l in (aqui / "correcoes.txt").read_text("utf-8").splitlines():
    if l and not l.startswith("#"):
        k, t = l.split("|", 1); fix[k] = t
        if k not in pot: erros.append("chave inexistente " + k)
        elif pt[k][1] == t: erros.append("correção inútil " + k)
saida.update(fix)
campos = lambda s: sorted(re.findall(r"%[\d.]*[sdf]|\{\w+\}", s))
for k, t in saida.items():
    e = pot[k][0]
    if campos(e) != campos(t): erros.append(f"marcadores {k}: {e} | {t}")
    if re.search(r'(?<!\\)"', t) or e.count("\\n") != t.count("\\n"): erros.append(f"escape {k}: {t}")
    if e.isupper() and len(e) > 6 and not t.isupper(): erros.append(f"caixa {k}: {t}")
if erros: sys.exit("\n".join(erros))
out = ['msgid ""\nmsgstr ""\n"Language: pt\\n"\n"Content-Type: text/plain; charset=utf-8\\n"\n"Content-Transfer-Encoding: 8bit\\n"\n"POT Version: 2.0"\n\n']
for k in sorted(saida): out.append(f'\n#. {k}\nmsgctxt "{k}"\nmsgid "{pot[k][0]}"\nmsgstr "{saida[k]}"\n')
d = aqui.parent / "portugues-brasil/languages/ptbr_complemento.po"
d.write_text("".join(out) + "\n", "utf-8", newline="\n")
print(f"{len(saida)} textos: {len(faltam)} que faltavam, {len(set(fix) - set(faltam))} correções da oficial")
