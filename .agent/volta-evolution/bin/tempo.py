#!/usr/bin/env python3
"""Fecha o bloco aberto (Fim = FIM) com a hora de agora e soma o acumulado."""
import re, sys, time, pathlib
p = pathlib.Path(__file__).parents[1] / "TIME_TRACKER.md"; s = p.read_text(); now = time.strftime("%H:%M")
def close(m):
    a, b = [int(t[:2]) * 60 + int(t[3:]) for t in (m[2], now)]; d = (b - a) % 1440
    return f"{m[1]}{m[2]} | {now} | {d} min | não cronometrada | ≤ {d} min |"
s = re.sub(r"(?m)^(\| B\d+ \| [^|]+ \| )(\d\d:\d\d) \| FIM \| — \| não cronometrada \| — \|", close, s)
total = sum(int(x) for x in re.findall(r"(?m)^\| B\d+ .*?\| (\d+) min \|", s))
s = re.sub(r"no máximo \d+ min", f"no máximo {total} min", s); s = re.sub(r"Faltam ao menos \d+", f"Faltam ao menos {max(0, 600 - total)}", s)
p.write_text(s); print(now, total)
