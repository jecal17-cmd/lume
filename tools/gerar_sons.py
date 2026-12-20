"""Sons do jogo e ambiente de cada area, por sintese propria (nenhum servico de fora). Provisorios: o nome leva
"placeholder". Uso: python tools/gerar_sons.py   (precisa de numpy, scipy e soundfile)"""
import os
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 32000
AUD = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")
rng = np.random.default_rng(11)


def tempo(d):
    return np.arange(int(d * SR)) / SR


def ruido(n, lo, hi):
    x = rng.normal(0, 1, n)
    return sosfilt(butter(2, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def desliza(f0, f1, d, curva=1.0):
    t = tempo(d)
    return np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * (t / d) ** curva) / SR)


def grava(nome, x, pico):
    x = x / np.abs(x).max() * pico
    n = int(0.004 * SR)
    x[:n] *= np.linspace(0, 1, n)
    x[-n:] *= np.linspace(1, 0, n)
    sf.write(os.path.join(AUD, "sons", nome + "_placeholder.wav"), x, SR, subtype="PCM_16")


def sino(notas, d, passo):
    t = tempo(d)
    x = np.zeros(len(t))
    for i, f in enumerate(notas):
        k = int(i * passo * SR)
        tt = t[:len(t) - k]
        x[k:] += sum(a * np.sin(2 * np.pi * f * h * tt) * np.exp(-tt * q) for h, a, q in ((1, 1, 4), (2.01, 0.4, 7), (3.9, 0.15, 12)))
    return x


def sons():
    os.makedirs(os.path.join(AUD, "sons"), exist_ok=True)
    t = tempo(0.16)
    grava("bicada", desliza(900, 260, 0.16) * np.exp(-t * 38) + 0.7 * ruido(len(t), 1200, 5000) * np.exp(-t * 60), 0.5)
    t = tempo(0.5)
    grava("queda", desliza(320, 70, 0.5, 0.5) * np.exp(-t * 8) + 0.5 * ruido(len(t), 150, 900) * np.exp(-t * 11), 0.5)
    t = tempo(0.35)
    grava("gancho", ruido(len(t), 500, 3800) * np.exp(-((t - 0.07) / 0.05) ** 2) + 0.6 * desliza(180, 420, 0.35) * np.exp(-t * 14), 0.42)
    grava("item", sino([880, 1174.7, 1318.5], 1.1, 0.09), 0.34)
    grava("chama", sino([440, 587.3, 740, 880], 1.9, 0.14), 0.4)
    t = tempo(1.8)
    eco = sino([587.3, 698.5, 440], 1.8, 0.3)
    for a, g in ((0.22, 0.45), (0.44, 0.2)):
        k = int(a * SR)
        eco[k:] += g * eco[:-k].copy()
    grava("eco", eco, 0.34)
    t = tempo(0.7)
    grava("agua", ruido(len(t), 300, 2600) * np.exp(-t * 7) * (1 + 0.5 * np.sin(2 * np.pi * 17 * t)) + 0.4 * desliza(500, 130, 0.7, 0.4) * np.exp(-t * 9), 0.4)
    t = tempo(0.9)
    grava("brasa", ruido(len(t), 180, 1800) * np.minimum(t / 0.08, 1) * np.exp(-t * 4.5) + 0.5 * desliza(90, 160, 0.9) * np.exp(-t * 4), 0.45)
    x = np.zeros(int(0.9 * SR))
    for _ in range(26):      # gravetos que estalam
        n = int(rng.uniform(0.004, 0.02) * SR)
        i = int(rng.beta(1.2, 2.5) * (len(x) - n))
        x[i:i + n] += ruido(n + 64, 700, 6000)[64:] * np.linspace(1, 0, n) ** 2 * rng.uniform(0.3, 1)
    grava("raizes", x, 0.45)
    t = tempo(0.35)
    grava("asas", ruido(len(t), 200, 1400) * np.sin(np.pi * t / 0.35) ** 2, 0.2)


# ---------- ambiente: lacos de 24 s, feitos no dominio da frequencia para fechar sem emenda ----------
D = 24.0
N = int(D * SR)
FR = np.fft.rfftfreq(N, 1 / SR)
TT = np.arange(N) / SR


def fundo(centro, largura, g, ondas=3):
    x = np.fft.irfft(np.fft.rfft(rng.normal(0, 1, N)) * np.exp(-((np.log(FR + 1) - np.log(centro)) ** 2) / largura), N)
    return g * x / np.abs(x).max() * (0.65 + 0.35 * np.sin(2 * np.pi * ondas * TT / D + rng.uniform(0, 6)))


def solta(p, som, quando, g):
    idx = (int(quando * SR) + np.arange(len(som))) % N
    np.add.at(p, idx, som * g)


def gota(f):
    t = tempo(0.4)
    return np.sin(2 * np.pi * (f * t + 1.5 * (1 - np.exp(-t * 40)))) * np.exp(-t * 14)


def grilo(f, pulsos, passo):
    t = tempo(pulsos * passo)
    return np.sin(2 * np.pi * f * t) * np.maximum(0, np.sin(2 * np.pi * t / passo)) ** 3 * np.sin(np.pi * t / t[-1])


def estalo():
    n = int(rng.uniform(0.003, 0.012) * SR)
    return ruido(n + 64, 900, 7000)[64:] * np.linspace(1, 0, n) ** 3


def vezes(p, faz, quantos, gmin, gmax):
    for _ in range(quantos):
        solta(p, faz(), rng.uniform(0, D), rng.uniform(gmin, gmax))


def ambientes():
    os.makedirs(os.path.join(AUD, "ambiente"), exist_ok=True)
    feitos = {}
    p = fundo(260, 0.6, 0.5, 2); vezes(p, lambda: gota(rng.uniform(700, 1500)), 7, 0.1, 0.25); feitos["raizes"] = p
    p = fundo(420, 0.5, 0.45) + fundo(900, 0.3, 0.12, 5); vezes(p, lambda: gota(rng.uniform(300, 700)), 10, 0.1, 0.3)
    vezes(p, lambda: grilo(rng.uniform(2300, 2600), 5, 0.06), 6, 0.03, 0.07); feitos["mangue"] = p
    p = fundo(170, 0.5, 0.55, 2); vezes(p, lambda: gota(rng.uniform(800, 2000)), 22, 0.1, 0.4)
    for a, g in ((0.31, 0.35), (0.62, 0.15)):
        p = p + g * np.roll(p, int(a * SR))
    feitos["grota"] = p
    p = fundo(1400, 0.5, 0.4, 4) + fundo(500, 0.4, 0.3, 3); vezes(p, lambda: grilo(rng.uniform(3000, 3600), 9, 0.05), 14, 0.03, 0.09); feitos["mata"] = p
    p = fundo(330, 0.5, 0.6, 4) + fundo(1500, 0.5, 0.2, 4); vezes(p, lambda: gota(rng.uniform(250, 600)), 26, 0.1, 0.3); feitos["mares"] = p
    p = fundo(600, 0.35, 0.5, 2) + fundo(2600, 0.3, 0.1, 5); vezes(p, estalo, 40, 0.05, 0.25); feitos["sertao"] = p
    p = fundo(95, 0.5, 0.65, 2) + fundo(800, 0.5, 0.12, 3); vezes(p, estalo, 110, 0.05, 0.3); feitos["coracao"] = p
    for nome, x in feitos.items():
        x = x / np.abs(x).max() * 0.22
        arq = os.path.join(AUD, "ambiente", nome + "_placeholder.ogg")
        with sf.SoundFile(arq, "w", SR, 1, format="OGG", subtype="VORBIS") as s:
            for i in range(0, N, SR):
                s.write(x[i:i + SR])
        print(nome, os.path.getsize(arq) // 1024, "KB")


if __name__ == "__main__":
    sons()
    ambientes()
