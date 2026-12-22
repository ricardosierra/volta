#!/usr/bin/env python3
"""Sintetiza todo o áudio do VOLTA (docs/audio/audio-direction.md).

Uso: python3 tools/audio/build_audio.py [sfx|music|all]
Dependências: numpy, soundfile (codifica OGG Vorbis).

Nada é gravado nem baixado: osciladores, ruído e envelopes. Efeitos e música compartilham o
tom de Lá menor, para uma captura soar dentro da trilha. As camadas de música têm o mesmo
comprimento exato e são escritas em anel (a cauda da última nota cai no começo), então
repetem sem emenda e podem entrar e sair por volume.
"""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

SR = 44100
OUT = Path(__file__).resolve().parents[2] / "assets" / "audio"
RNG = np.random.default_rng(20261222)
A2 = 110.0

BPM = 116.0
BEAT = 60.0 / BPM
BARS = 16
LOOP = int(round(BARS * 4 * BEAT * SR))


# ------------------------------------------------------------------ blocos

def t_of(sec):
    return np.arange(int(sec * SR)) / SR


def note(semitones, base=A2):
    return base * 2.0 ** (semitones / 12.0)


def env(n, attack=0.005, decay=0.2, curve=1.0):
    """Ataque linear e queda exponencial; termina em zero para não estalar."""
    a = max(1, int(attack * SR))
    out = np.ones(n)
    out[:min(a, n)] = np.linspace(0, 1, min(a, n))
    out *= np.exp(-np.maximum(0, np.arange(n) - a) / (decay * SR)) ** curve
    fade = min(n, int(0.008 * SR))
    out[-fade:] *= np.linspace(1, 0, fade)
    return out


def saw(freq, sec, bright=1.0, detune=0.0):
    """Dente de serra aditivo, sem aliasing. `bright` controla a queda dos harmônicos."""
    t = t_of(sec)
    out = np.zeros_like(t)
    for shift in ([0.0] if detune == 0 else [-detune, detune]):
        f = freq * 2 ** (shift / 1200.0)
        for k in range(1, max(2, min(40, int(12000 / f)))):
            out += np.sin(2 * np.pi * f * k * t + k * 0.7) / k ** (1.0 + 1.0 / max(bright, 0.05))
    return out / (1 if detune == 0 else 2)


def sine(freq, sec, end=None):
    t = t_of(sec)
    if end is None:
        return np.sin(2 * np.pi * freq * t)
    f = freq * (end / freq) ** (t / sec)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def band(x, low, high):
    """Passa-faixa por FFT com bordas suaves."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    gain = 1 / (1 + (low / np.maximum(f, 1)) ** 4) / (1 + (f / high) ** 4)
    return np.fft.irfft(spec * gain, len(x))


def sweep_noise(sec, f0, f1, width=0.6):
    """Ruído cuja faixa caminha de f0 a f1 (sopro, passagem)."""
    n = int(sec * SR)
    size = 1024
    raw = RNG.standard_normal(n + size * 2)
    out = np.zeros(n + size * 2)
    win = np.hanning(size)
    for start in range(0, n + size, size // 2):
        p = min(1.0, start / max(1, n))
        fc = f0 * (f1 / f0) ** p
        out[start:start + size] += band(raw[start:start + size] * win, fc * (1 - width / 2), fc * (1 + width / 2))
    return out[size // 2:size // 2 + n]


def room(x, sec=0.35, mix=0.2, tone=5000):
    ir = RNG.standard_normal(int(sec * SR)) * np.exp(-np.arange(int(sec * SR)) / (sec * SR / 5))
    ir = band(ir, 200, tone)
    size = len(x) + len(ir)
    wet = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)
    wet *= np.max(np.abs(x)) / (np.max(np.abs(wet)) + 1e-9)
    dry = np.concatenate([x, np.zeros(len(ir))])
    return dry * (1 - mix) + wet * mix


def mix(*parts):
    """Soma (atraso_s, ganho, sinal)."""
    total = max(int(d * SR) + len(s) for d, _, s in parts)
    out = np.zeros(total)
    for delay, gain, s in parts:
        at = int(delay * SR)
        out[at:at + len(s)] += s * gain
    return out


def pluck(freq, sec, bright=0.8, decay=0.18):
    s = saw(freq, sec, bright, 6)
    return s * env(len(s), 0.003, decay)


def save(path, x, peak=0.8, quality=0.45, loop=False):
    x = x - np.mean(x)
    if not loop:
        # Todo efeito termina em silêncio: um corte seco no fim soa como estalo.
        tail = min(len(x), int(0.02 * SR))
        x[-tail:] *= np.linspace(1, 0, tail) ** 2
    x = x / (np.max(np.abs(x)) + 1e-9) * peak
    path.parent.mkdir(parents=True, exist_ok=True)
    sf.write(path, x.astype(np.float32), SR, format="OGG", subtype="VORBIS", compression_level=1 - quality)
    print(f"{path.relative_to(OUT)}  {len(x) / SR:.2f}s  {path.stat().st_size // 1024} KB")


# ------------------------------------------------------------------ efeitos

def chord(semis, sec, bright, decay, spread=0.0, base=A2 * 2):
    return mix(*[(i * spread, 1.0 / len(semis), pluck(note(s, base), sec, bright, decay)) for i, s in enumerate(semis)])


def sfx():
    out = OUT / "sfx"
    s = {}
    s["click"] = mix((0, 1, sine(1400, .05, 900) * env(int(.05 * SR), .001, .010)))
    s["back"] = mix((0, 1, sine(900, .07, 520) * env(int(.07 * SR), .001, .016)))
    s["count"] = mix((0, 1, sine(note(12, 220), .16) * env(int(.16 * SR), .002, .045)),
                     (0, .25, sine(note(24, 220), .1) * env(int(.1 * SR), .002, .02)))
    s["go"] = room(chord([0, 7, 12, 16 - 1], .5, 1.2, .16, base=440), .3, .18)
    # Sair do Claim: sopro grave e curto.
    leave = sweep_noise(.26, 260, 900, .9)
    s["leave"] = leave * np.hanning(len(leave))
    # Capturas: a mesma família de acorde, cada vez mais cheia e longa.
    s["seal_small"] = room(chord([0, 7, 12], .32, .9, .09, .028, 440), .22, .15)
    s["seal_medium"] = room(mix((0, .8, chord([0, 3, 7, 12], .6, 1.0, .17, .034, 440)),
                                (0, .35, sweep_noise(.4, 700, 4200, .7) * np.hanning(int(.4 * SR))),
                                (0, .5, sine(110, .3, 82) * env(int(.3 * SR), .004, .09))), .4, .2)
    s["seal_large"] = room(mix((0, .8, chord([0, 3, 7, 12, 15, 19], 1.1, 1.2, .34, .042, 440)),
                               (0, .45, sweep_noise(.7, 400, 7000, .8) * np.hanning(int(.7 * SR))),
                               (0, .9, sine(98, .8, 41) * env(int(.8 * SR), .004, .24)),
                               (.12, .5, chord([24, 27, 31], .9, .7, .22, .05, 440))), .8, .28)
    # Roubo: estalo de vidro por cima da captura.
    glass = [(RNG.uniform(0, .14), RNG.uniform(.3, 1), sine(RNG.uniform(2600, 7200), .2) * env(int(.2 * SR), .001, RNG.uniform(.015, .05)))
             for _ in range(16)]
    s["steal"] = room(mix(*glass), .25, .2, 9000)
    # Corte: impacto seco, estilhaço e cauda curta.
    s["break"] = room(mix((0, 1.0, sine(210, .24, 48) * env(int(.24 * SR), .001, .06)),
                          (0, .7, band(RNG.standard_normal(int(.12 * SR)), 900, 7000) * env(int(.12 * SR), .001, .022)),
                          (.02, .4, mix(*glass[:9]))), .5, .24)
    # Morte: tom que despenca. O silêncio da música, cortada na hora, faz o resto.
    s["death"] = room(mix((0, 1.0, sine(330, .9, 55) * env(int(.9 * SR), .002, .30)),
                          (0, .5, sine(332 * 1.5, .9, 58) * env(int(.9 * SR), .002, .22)),
                          (0, .6, band(RNG.standard_normal(int(.3 * SR)), 120, 1800) * env(int(.3 * SR), .001, .07))), .7, .25)
    # Rastro perdido: curto-circuito.
    zap = np.sign(sine(95, .3, 60)) * (RNG.random(int(.3 * SR)) > .35) * env(int(.3 * SR), .001, .08)
    s["backwash"] = band(mix((0, .8, zap), (0, .4, sine(700, .22, 160) * env(int(.22 * SR), .001, .06))), 90, 5200)
    s["overload"] = mix(*[(i * .09, 1, sine(1760, .05) * env(int(.05 * SR), .001, .014)) for i in range(3)])
    s["surge"] = room(mix((0, 1, pluck(440, .3, .7, .10)), (0, .4, sine(880, .3) * env(int(.3 * SR), .002, .10))), .25, .15)
    # Power-ups: um desenho melódico por tipo.
    shapes = {"bulwark": [0, 7, 7], "overdrive": [0, 7, 12, 19], "arc_guard": [12, 7, 12], "pulse": [0, 12, 0, 12],
              "amplify": [0, 3, 7, 10, 12], "drag_field": [12, 8, 3, 0]}
    for name, semis in shapes.items():
        s["power_" + name] = room(mix(*[(i * .065, .8, pluck(note(x, 440), .28, .9, .09)) for i, x in enumerate(semis)]), .3, .18)
    s["shield"] = room(mix((0, 1, sine(520, .4, 490) * env(int(.4 * SR), .001, .12)),
                           (0, .6, sine(1310, .4) * env(int(.4 * SR), .001, .07)),
                           (0, .4, band(RNG.standard_normal(int(.06 * SR)), 1500, 8000) * env(int(.06 * SR), .001, .012))), .35, .22)
    s["bonus"] = room(mix((0, .8, pluck(note(12, 440), .25, .8, .08)), (.07, .9, pluck(note(19, 440), .35, .8, .12))), .3, .2)
    s["respawn"] = room(mix((0, .7, sweep_noise(.35, 500, 3000, .6) * np.hanning(int(.35 * SR))),
                            (.12, .8, chord([0, 7], .4, .7, .12, .05, 440))), .3, .18)
    s["final_push"] = room(mix((0, .55, sweep_noise(1.0, 200, 5200, .5) * np.linspace(0, 1, int(1.0 * SR)) ** 2),
                               (.0, .6, sine(110, 1.0, 440) * np.linspace(0, 1, int(1.0 * SR)) ** 2),
                               (1.0, 1.0, chord([0, 7, 12, 15], .7, 1.2, .2, 0, 440))), .5, .22)
    s["warning"] = mix(*[(i * .16, 1, saw(330, .1, .5) * env(int(.1 * SR), .003, .04)) for i in range(2)])
    win = [0, 3, 7, 12, 15, 19, 24]
    s["win"] = room(mix(*[(i * .085, .75, pluck(note(x, 440), .6, 1.0, .2)) for i, x in enumerate(win)],
                        (.6, .9, chord([0, 7, 12, 16, 24], 1.4, 1.1, .45, .015, 440)),
                        (.6, .7, sine(110, .9, 82) * env(int(.9 * SR), .004, .28))), .9, .28)
    s["lose"] = room(mix(*[(i * .17, .8, pluck(note(x, 440), .8, .6, .26)) for i, x in enumerate([7, 3, 2, -5])]), .8, .28)
    for name, x in s.items():
        save(out / f"{name}.ogg", x, .82)


# ------------------------------------------------------------------ música

CHORDS = [[0, 3, 7], [-4, 0, 3], [3, 7, 10], [-2, 2, 5]]  # Am F C G, duas barras cada
ROOTS = [0, -4, 3, -2]


def ring(buf, at, x, gain=1.0):
    idx = (int(at * SR) + np.arange(len(x))) % len(buf)
    np.add.at(buf, idx, x * gain)


def bar_chord(bar):
    return (bar // 2) % 4


def kick():
    return sine(150, .26, 44) * env(int(.26 * SR), .001, .085)


def base_layer():
    buf = np.zeros(LOOP)
    k = kick()
    for bar in range(BARS):
        root = note(ROOTS[bar_chord(bar)], A2 / 2)
        for beat in range(4):
            ring(buf, (bar * 4 + beat) * BEAT, k, .95)
        for step, length in ((0, .75), (1.5, .4), (2.5, .4), (3.25, .3)):
            s = saw(root, length * BEAT * 1.3, .42, 5)
            ring(buf, (bar * 4 + step) * BEAT, s * env(len(s), .006, .20), .55)
        if bar % 2 == 0:
            for semi in CHORDS[bar_chord(bar)]:
                sec = 8 * BEAT
                pad = saw(note(semi, A2 * 2), sec, .28, 9)
                shape = np.minimum(np.linspace(0, 6, len(pad)), 1) * np.minimum(np.linspace(6, 0, len(pad)), 1)
                ring(buf, bar * 4 * BEAT, pad * shape, .085)
    return buf


def rhythm_layer():
    buf = np.zeros(LOOP)
    hat = band(RNG.standard_normal(int(.05 * SR)), 7000, 15000) * env(int(.05 * SR), .001, .011)
    open_hat = band(RNG.standard_normal(int(.16 * SR)), 6500, 14000) * env(int(.16 * SR), .001, .045)
    clap = band(RNG.standard_normal(int(.18 * SR)), 1100, 6500) * env(int(.18 * SR), .001, .045)
    for bar in range(BARS):
        for step in range(16):
            at = (bar * 4 + step / 4) * BEAT
            ring(buf, at, hat, .32 if step % 4 else .15)
            if step % 4 == 2:
                ring(buf, at, open_hat, .30)
        for beat in (1, 3):
            ring(buf, (bar * 4 + beat) * BEAT, clap, .62)
        if bar % 4 == 3:
            for step in (14, 15):
                ring(buf, (bar * 4 + step / 4) * BEAT, clap, .38)
    return buf


def tension_layer():
    buf = np.zeros(LOOP)
    order = [0, 2, 1, 2, 0, 1, 2, 1]
    for bar in range(BARS):
        semis = CHORDS[bar_chord(bar)]
        for step in range(16):
            semi = semis[order[step % 8]] + (12 if step % 16 >= 8 else 0)
            accent = 1.0 if step % 4 == 0 else .62
            ring(buf, (bar * 4 + step / 4) * BEAT, pluck(note(semi, A2 * 2), .22, .7, .065), .34 * accent)
    return buf


MELODY = [  # (tempo no trecho de 8 barras, semitom, duração em tempos)
    (0, 12, 1.5), (1.5, 10, .5), (2, 7, 1), (3.5, 10, .5), (4, 12, 2), (7, 15, 1),
    (8, 12, 1.5), (9.5, 8, .5), (10, 7, 2), (13, 8, .5), (13.5, 10, .5), (14, 7, 2),
    (16, 15, 1.5), (17.5, 14, .5), (18, 10, 1), (19.5, 14, .5), (20, 15, 2), (23, 19, 1),
    (24, 17, 1.5), (25.5, 14, .5), (26, 10, 2), (29, 9 + 1, .5), (29.5, 14, .5), (30, 10, 2),
]


def melody_layer():
    buf = np.zeros(LOOP)
    for half in range(2):
        for at, semi, length in MELODY:
            sec = length * BEAT + .25
            s = saw(note(semi, A2 * 2), sec, .75, 8) * env(int(sec * SR), .012, length * BEAT * .55 + .08)
            ring(buf, (half * 32 + at) * BEAT, s, .42)
            ring(buf, (half * 32 + at + .75) * BEAT, s, .13)  # eco pontuado
    return buf


def surge_layer():
    buf = np.zeros(LOOP)
    for bar in range(BARS):
        semis = CHORDS[bar_chord(bar)]
        for step in (0, .75, 1.5, 2.25, 3, 3.5):
            for semi in semis:
                ring(buf, (bar * 4 + step) * BEAT, pluck(note(semi + 12, A2 * 2), .3, 1.1, .09), .17)
        ring(buf, (bar * 4 + 3) * BEAT, sweep_noise(BEAT, 1200, 6000, .5) * np.hanning(int(BEAT * SR)), .13)
    return buf


def push_layer():
    """Final Push: a harmonia sobe uma quarta e a caixa dobra."""
    buf = np.zeros(LOOP)
    snare = band(RNG.standard_normal(int(.11 * SR)), 700, 7000) * env(int(.11 * SR), .001, .03)
    for bar in range(BARS):
        root = ROOTS[bar_chord(bar)] + 5
        for step in range(16):
            at = (bar * 4 + step / 4) * BEAT
            ring(buf, at, snare, .12 + .12 * (step % 8) / 8)
            if step % 2 == 0:
                s = saw(note(root, A2), .16, .8, 7)
                ring(buf, at, s * env(len(s), .003, .06), .34)
        for semi in (0, 7, 12):
            sec = 4 * BEAT
            s = saw(note(root + semi, A2 * 2), sec, .5, 11)
            ring(buf, bar * 4 * BEAT, s * np.hanning(len(s)) ** .5, .07)
    return buf


def music():
    out = OUT / "music"
    layers = {"base": base_layer, "rhythm": rhythm_layer, "tension": tension_layer,
              "melody": melody_layer, "surge": surge_layer, "push": push_layer}
    # Um só ganho para todas: o equilíbrio entre camadas é parte da composição.
    # Somadas nos volumes de VoltaMusic, as camadas não passam de 0,75: sobra espaço para os efeitos.
    peaks = {"base": .58, "rhythm": .40, "tension": .33, "melody": .36, "surge": .32, "push": .38}
    for name, build in layers.items():
        x = np.tanh(build() * 1.1)
        assert len(x) == LOOP
        save(out / f"{name}.ogg", x, peaks[name], .35, loop=True)


if __name__ == "__main__":
    what = sys.argv[1] if len(sys.argv) > 1 else "all"
    if what in ("sfx", "all"):
        sfx()
    if what in ("music", "all"):
        music()
