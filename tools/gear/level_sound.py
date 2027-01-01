"""Som de subir de nivel: carga que cresce, trovao e acorde brilhante. Tudo sintetizado."""
import os, numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter
R = 44100; N = int(R * 4.2); t = np.arange(N) / R; rng = np.random.default_rng(7); HIT = .95
def band(x, lo, hi): b, a = butter(2, [lo / (R / 2), hi / (R / 2)], "band"); return lfilter(b, a, x)
def low(x, f): b, a = butter(3, f / (R / 2)); return lfilter(b, a, x)
def env(at, rise, fall): return np.where(t < at, 0, np.clip((t - at) / rise, 0, 1) * np.exp(-np.maximum(t - at - rise, 0) / fall))
noise = rng.normal(size=N); out = np.zeros((N, 2))
k = np.clip(t / HIT, 0, 1); up = (t < HIT + .03)
f = 70 * 2 ** (k * 3.2); ph = 2 * np.pi * np.cumsum(f) / R
charge = (np.sin(ph) + .6 * np.sin(2.01 * ph) + .4 * np.sign(np.sin(1.003 * ph)) * .5) * k ** 2.2 * up * .30
air = sum(band(noise, c, c * 1.7) * np.clip(1 - abs(k * 5 - i) / 1.3, 0, 1) for i, c in enumerate((200, 420, 900, 1900, 3900, 7000))) * k ** 1.6 * up * .9
crackle = band(rng.normal(size=N) * (rng.random(N) > .9975) * 9, 900, 9000) * (.25 + k) * (t < 2.2)
s = charge + air + crackle * .5
b = 2 * np.pi * np.cumsum(38 + 95 * np.exp(-np.maximum(t - HIT, 0) * 9)) / R
s += np.sin(b) * env(HIT, .004, .55) * .95 + low(noise, 260) * env(HIT, .003, .42) * 2.6 + band(noise, 700, 6000) * env(HIT, .002, .10) * .65
L = s.copy(); Rr = s.copy()
chord = (261.63, 392.0, 523.25, 659.25, 783.99, 1046.5)
for i, fr in enumerate(chord):
    e = env(HIT + .02 + .015 * i, .03, 1.25); v = sum(np.sin(2 * np.pi * fr * h * (1 + d) * t + i) / h ** 1.5 for h in (1, 2, 3, 4) for d in (-.003, .0031)); p = .5 + .35 * np.sin(i * 2.1); L += v * e * .060 * p; Rr += v * e * .060 * (1 - p)
for i in range(16):
    at = HIT + .10 + .075 * i; fr = (1046.5, 1318.5, 1568, 2093, 2637, 3136)[i % 6] * (2 if i > 9 else 1); v = (np.sin(2 * np.pi * fr * t) + .5 * np.sin(2 * np.pi * fr * 2.76 * t)) * env(at, .002, .34) * .075; p = (i % 4) / 3; L += v * (1 - p * .7); Rr += v * (.3 + p * .7)
m = np.stack([L, Rr], 1)
for d, g in ((.061, .30), (.113, .24), (.191, .18), (.307, .13), (.433, .08)): j = int(d * R); m[j:] += m[:-j, ::-1] * g
m = np.tanh(m * 1.05); m *= np.clip((t[-1] - t) / .6, 0, 1)[:, None]; m *= .92 / abs(m).max()
out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio"); os.makedirs(out, exist_ok=True); wavfile.write(os.path.join(out, "subir_nivel.wav"), R, (m * 32767).astype("i2")); print("ok", abs(m).max())
