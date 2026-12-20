"""Trilha que cresce (docs/roteiro-narrativo.md): quase muda no comeco, e um instrumento volta a cada canto recuperado.
Sintese propria (nenhum servico de fora): cada instrumento e um arquivo do mesmo tamanho, que o jogo toca junto em
sincronia. Uso: python tools/gerar_trilha.py   (precisa de numpy, scipy e soundfile)"""
import os
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 32000
BPM = 66.0
T = 60.0 / BPM                  # um tempo
COMPASSOS = 16
TOTAL = COMPASSOS * 4 * T
N = int(TOTAL * SR)
SAI = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio", "trilha")
rng = np.random.default_rng(7)

# re menor com sexta maior (dorico): escuro, mas com uma fresta
ESCALA = [0, 2, 3, 5, 7, 9, 10]
ACORDES = [(0, "m"), (0, "m"), (5, "M"), (0, "m"), (-2, "M"), (5, "M"), (-5, "m"), (0, "m")]   # dois compassos cada


def hz(semi, base=146.83):
    return base * 2 ** (semi / 12)


def poe(pista, som, t, g=1.0):
    """Soma o som no tempo t; o que passa do fim volta ao comeco (o laco fecha sem emenda)."""
    i = int(t * SR) % N
    idx = (i + np.arange(len(som))) % N
    np.add.at(pista, idx, som * g)


def env(n, a, r):
    e = np.ones(n)
    na, nr = int(a * SR), int(r * SR)
    e[:na] = np.linspace(0, 1, na) ** 1.5
    e[-nr:] *= np.linspace(1, 0, nr) ** 2
    return e


def corda(f, dur, brilho=0.5, queda=0.996):
    """Corda dedilhada (Karplus-Strong)."""
    n = int(dur * SR)
    p = int(SR / f)
    buf = rng.uniform(-1, 1, p)
    buf = np.convolve(np.r_[buf, buf], np.ones(max(1, int((1 - brilho) * 12))) / max(1, int((1 - brilho) * 12)), "same")[:p]
    out = np.empty(n)
    for k in range(0, n, p):
        m = min(p, n - k)
        out[k:k + m] = buf[:m]
        buf = queda * 0.5 * (buf + np.roll(buf, 1))
    return out * env(n, 0.002, min(0.3, dur / 3))


def filtro(x, lo=None, hi=None):
    if lo:
        x = sosfilt(butter(2, lo, "highpass", fs=SR, output="sos"), x)
    if hi:
        x = sosfilt(butter(2, hi, "lowpass", fs=SR, output="sos"), x)
    return x


def sala(x, mistura=0.3):
    """Reverberacao curta de caverna, tambem em laco."""
    n = int(2.2 * SR)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / (0.5 * SR))
    ir = filtro(ir, 200, 3200)
    ir /= np.sqrt((ir ** 2).sum())
    molhado = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(ir, N), N)
    return x * (1 - mistura) + molhado * mistura


def notas(c):
    raiz, tipo = ACORDES[(c // 2) % 8]
    return [raiz, raiz + (3 if tipo == "m" else 4), raiz + 7, raiz + 12]


def base():
    """Quase muda: um sopro grave e gotas raras."""
    t = np.arange(N) / SR
    p = np.zeros(N)
    for semi, g in ((-12, 0.5), (-5, 0.25), (0, 0.16)):
        f = round(hz(semi) * TOTAL) / TOTAL          # numero inteiro de ciclos no laco
        for d, gd in ((0, 1.0), (3, 0.5), (-2, 0.5)):
            fd = f + d / TOTAL
            p += g * gd * np.sin(2 * np.pi * fd * t) * (0.65 + 0.35 * np.sin(2 * np.pi * (2 + abs(d)) * t / TOTAL + semi))
    vento = np.fft.rfft(rng.normal(0, 1, N))
    fr = np.fft.rfftfreq(N, 1 / SR)
    vento *= np.exp(-((np.log(fr + 1) - np.log(320)) ** 2) / 0.5)
    vento = np.fft.irfft(vento, N)
    vento /= np.abs(vento).max()
    p = p * 0.5 + vento * 0.16 * (0.55 + 0.45 * np.sin(2 * np.pi * 3 * t / TOTAL))
    for k in range(9):
        n = int(0.5 * SR)
        tt = np.arange(n) / SR
        f = hz(rng.choice([24, 27, 31, 34]))
        poe(p, np.sin(2 * np.pi * (f + 60 * np.exp(-tt * 40)) * tt) * np.exp(-tt * 11), rng.uniform(0, TOTAL), 0.12)
    return sala(p, 0.35)


def berimbau():
    """Corda de aco com dois tons (solta e presa na pedra) e o caxixi junto do toque."""
    p = np.zeros(N)
    for c in range(COMPASSOS):
        raiz = ACORDES[(c // 2) % 8][0]
        for b, tom, g in ((0, 0, 1.0), (0.75, 0, 0.5), (1.0, 2, 0.8), (2.0, 0, 0.9), (2.5, 2, 0.5), (3.0, 2, 0.75), (3.5, 0, 0.4)):
            if c % 4 == 3 and b > 2:
                continue
            f = hz(raiz - 12 + tom)
            n = int(1.3 * SR)
            tt = np.arange(n) / SR
            som = sum(a * np.sin(2 * np.pi * f * h * tt * (1 + 0.0004 * h * h)) * np.exp(-tt * (2.2 + h * 0.9))
                      for h, a in ((1, 1.0), (2, 0.7), (3, 0.5), (4, 0.28), (5, 0.2), (7, 0.1)))
            som *= 1 + 0.4 * np.sin(2 * np.pi * 5.5 * tt) * np.exp(-tt * 2)    # a cabaca abre e fecha
            poe(p, som * env(n, 0.002, 0.2), (c * 4 + b) * T, 0.3 * g)
            m = int(0.09 * SR)
            poe(p, filtro(rng.normal(0, 1, m), 3500) * np.exp(-np.arange(m) / (0.018 * SR)), (c * 4 + b) * T, 0.07 * g)
    return sala(p, 0.2)


def violao():
    p = np.zeros(N)
    desenho = [0, 2, 1, 3, 2, 1, 3, 2]
    for c in range(COMPASSOS):
        ns = notas(c)
        poe(p, corda(hz(ns[0] - 12), 3.2, 0.35, 0.998), c * 4 * T, 0.55)
        for k, i in enumerate(desenho):
            if k == 0:
                continue
            poe(p, corda(hz(ns[i]), 2.0, 0.4, 0.997), (c * 4 + k * 0.5) * T + rng.uniform(0, 0.012), 0.34 + 0.08 * (k % 2))
    return sala(filtro(p, 70, 4200), 0.22)


FRASES = [[(0, 12, 1.5), (1.5, 14, 0.5), (2, 15, 2)], [(0, 14, 1), (1, 12, 1), (2, 10, 2)],
          [(0, 9, 1), (1, 12, 1), (2, 17, 2)], [(0, 15, 1.5), (1.5, 14, 0.5), (2, 12, 2)],
          [(0, 10, 1), (1, 14, 1), (2, 17, 2)], [(0, 17, 1.5), (1.5, 15, 0.5), (2, 14, 2)],
          [(0, 14, 1), (1, 10, 1), (2, 7, 2)], [(0, 10, 1), (1, 9, 1), (2, 12, 2)]]


def sopro(f, dur, ar=0.12):
    n = int(dur * SR)
    tt = np.arange(n) / SR
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.0 * tt) * np.clip(tt / 0.5, 0, 1)
    fase = 2 * np.pi * np.cumsum(f * vib) / SR
    som = np.sin(fase) + 0.22 * np.sin(2 * fase) + 0.07 * np.sin(3 * fase)
    som += ar * filtro(rng.normal(0, 1, n), f * 0.9, f * 3)
    return som * env(n, 0.07, min(0.25, dur / 2))


def flauta():
    p = np.zeros(N)
    for c in range(0, COMPASSOS, 2):      # um compasso canta, o outro escuta
        for b, s, d in FRASES[c // 2]:
            poe(p, sopro(hz(s), d * T * 1.08), (c * 4 + b) * T, 0.24)
    return sala(p, 0.4)


def cuica():
    """Um gemido que desliza, respondendo a flauta nos compassos vazios."""
    p = np.zeros(N)
    for c in range(1, COMPASSOS, 2):
        for b, s0, s1, d in ((1.0, 0, 5, 0.35), (1.5, 5, 2, 0.3), (2.25, 2, 7, 0.45), (3.0, 7, 0, 0.6)):
            n = int(d * SR)
            x = np.linspace(0, 1, n)
            fase = 2 * np.pi * np.cumsum(hz(s0 + (s1 - s0) * x ** 0.7)) / SR
            som = np.tanh(2.2 * np.sin(fase) + 0.5 * np.sin(2 * fase)) * (1 + 0.25 * np.sin(2 * np.pi * 31 * x * d))
            poe(p, filtro(som, 180, 1500) * env(n, 0.03, d * 0.5), (c * 4 + b) * T, 0.16)
    return sala(p, 0.25)


def violao2():
    """A segunda voz do violao (Sertao): acordes batidos baixinho, no contratempo."""
    p = np.zeros(N)
    for c in range(COMPASSOS):
        ns = notas(c)
        for b, g in ((0.5, 0.8), (1.5, 1.0), (2.5, 0.7), (3.25, 0.5), (3.5, 0.8)):
            for k, s in enumerate(ns[1:] + [ns[1] + 12]):
                poe(p, corda(hz(s), 0.7, 0.6, 0.99), (c * 4 + b) * T + k * 0.014, 0.13 * g)
    return sala(filtro(p, 160, 5000), 0.2)


def flauta2():
    """A ultima voz (Coracao): canta junto com a flauta, uma terca abaixo, e enche os compassos vazios."""
    p = np.zeros(N)
    def terca(s):
        g = ESCALA.index(s % 12) if s % 12 in ESCALA else 0
        g2 = g - 2
        return ESCALA[g2 % 7] + 12 * (s // 12 + (g2 // 7))
    for c in range(0, COMPASSOS, 2):
        for b, s, d in FRASES[c // 2]:
            poe(p, sopro(hz(terca(s)), d * T * 1.08, 0.08), (c * 4 + b) * T, 0.17)
        poe(p, sopro(hz(notas(c + 1)[2]), 3.2 * T, 0.08), (c * 4 + 4.5) * T, 0.12)
    return sala(p, 0.45)


def main():
    os.makedirs(SAI, exist_ok=True)
    soma = np.zeros(N)
    for nome, f in (("base", base), ("berimbau", berimbau), ("violao", violao), ("flauta", flauta),
                    ("cuica", cuica), ("violao2", violao2), ("flauta2", flauta2)):
        x = f()
        x *= {"base": 0.22, "berimbau": 0.3, "violao": 0.3, "flauta": 0.26, "cuica": 0.15, "violao2": 0.16, "flauta2": 0.18}[nome] / np.abs(x).max()
        soma += x
        arq = os.path.join(SAI, nome + "_placeholder.ogg")
        with sf.SoundFile(arq, "w", SR, 1, format="OGG", subtype="VORBIS") as s:
            for i in range(0, N, SR):
                s.write(x[i:i + SR])
        print(nome, os.path.getsize(arq) // 1024, "KB, pico", round(float(np.abs(x).max()), 2), "rms", round(float(np.sqrt((x ** 2).mean())), 3))
    print("tudo junto: pico", round(float(np.abs(soma).max()), 2), "duracao", round(TOTAL, 2))


if __name__ == "__main__":
    main()
