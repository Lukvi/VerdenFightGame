"""SFX ORIGINAIS (síntese) de Caesar, Razor e Penélope — sem samples de terceiros. Uso: python3 synth_trio_sfx.py <pasta_do_projeto>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from synth import *
proj = sys.argv[1]
out = os.path.join(proj, "Assets/Audio/sfx"); os.makedirs(out, exist_ok=True)

def pluck(f, d, damp=0.996):
    n = int(SR*d); N = int(SR/f); buf = rng.uniform(-1, 1, N); y = np.zeros(n)
    for i in range(n):
        y[i] = buf[i % N]; buf[i % N] = damp*0.5*(buf[i % N] + buf[(i+1) % N])
    return y
def shim(x, f, depth=0.3, rate=6): return x*(1+depth*np.sin(2*np.pi*rate*t_(len(x)/SR)))
def swish(d, lo, hi, g=0.6):
    n = noise(d); return norm(lp_fast(hp(n, lo), hi)*np.sin(np.linspace(0, np.pi, len(n)))**1.4, g)
S = {}
# ---- Razor: cordas de marionete, vazio, sussurros
S["raz_string"] = norm(pluck(196, 0.6, 0.997)*env(int(SR*0.6), 0.001, 0.5), 0.8)
S["raz_swing"] = norm(swish(0.28, 250, 1800)*0.8 + pluck(330, 0.28, 0.99)*0.25*env(int(SR*0.28), 0.001, 0.2), 0.65)
d = 0.22; S["raz_hit"] = norm((lp_fast(noise(d), 900)*0.7 + sweep(120, 45, d)*1.0 + pluck(147, d, 0.98)*0.5)*env(int(SR*d), 0.001, 0.2, 3), 0.95)
d = 0.9; t = t_(d); S["raz_puppet"] = norm((lp_fast(noise(d), 700)*0.5*np.sin(np.linspace(0, np.pi, len(t)))**0.8 + (tone(98, d, (1, 2, 3))+tone(103, d, (1, 2)))*0.4*env(len(t), 0.2, 0.5)), 0.7)
d = 1.8; t = t_(d); S["raz_ult_charge"] = norm((sweep(70, 420, d)*0.4 + tone(55, d, (1, 2))*0.5 + pluck(110, d, 0.9995)*0.4)*np.linspace(0.2, 1, len(t)) + hp(noise(d), 1800)*np.linspace(0, 0.25, len(t)), 0.85)
d = 0.55; S["raz_ult_hit"] = norm((lp_fast(noise(d), 700) + sweep(180, 40, d)*1.2 + pluck(73, d, 0.995)*0.6)*env(int(SR*d), 0.001, 0.5, 3), 1.0)
d = 2.4; S["raz_ult_boom"] = norm((lp_fast(noise(d), 380)*0.9 + sweep(80, 22, d)*1.3 + tone(36, d, (1, 2, 3))*0.5)*env(int(SR*d), 0.002, 2.3, 2.6), 1.0)
# ---- Penélope: correntes, névoa, sinos astrais
def rattle(d):
    n = int(SR*d); y = np.zeros(n)
    for k in range(int(d*28)):
        s = int(rng.uniform(0, n-800)); fr = rng.uniform(2200, 5200); tt = t_(0.03)
        y[s:s+len(tt)] += np.sin(2*np.pi*fr*tt)*np.exp(-tt*140)*rng.uniform(0.3, 1.0)
    return y
S["pen_chain"] = norm(rattle(0.7)*env(int(SR*0.7), 0.01, 0.4) + hp(noise(0.7), 3500)*0.1, 0.7)
d = 1.0; S["pen_mist"] = norm(lp_fast(hp(noise(d), 400), 2200)*np.sin(np.linspace(0, np.pi, int(SR*d)))**0.7, 0.5)
d = 1.1; t = t_(d); S["pen_astral"] = norm(sum(np.sin(2*np.pi*f*t)*a for f, a in ((880, 1), (1318, .6), (1760, .4), (2637, .2)))*env(len(t), 0.002, 1.0, 1.8)*(1+0.25*np.sin(2*np.pi*5*t)), 0.65)
S["pen_swing"] = norm(swish(0.25, 600, 4000, 0.6) + rattle(0.25)*0.2, 0.55)
d = 0.2; S["pen_hit"] = norm((lp_fast(noise(d), 1800)*0.5 + sweep(220, 70, d)*0.8 + rattle(d)*0.35)*env(int(SR*d), 0.001, 0.18, 3), 0.9)
d = 1.8; t = t_(d); S["pen_ult_charge"] = norm((sweep(300, 1500, d)*0.35 + rattle(d)*0.5 + tone(220, d, (1, 2))*0.3)*np.linspace(0.2, 1, len(t)), 0.8)
d = 0.5; S["pen_ult_hit"] = norm((rattle(d)*0.6 + sweep(500, 90, d)*0.9 + hp(noise(d), 2500)*0.3)*env(int(SR*d), 0.001, 0.45, 3), 0.95)
d = 2.2; t = t_(d); S["pen_ult_boom"] = norm((tone(110, d, (1, 2, 3, 4))*0.5 + sweep(160, 30, d)*1.0 + rattle(d)*0.4)*env(len(t), 0.002, 2.1, 2.2), 1.0)
# ---- Caesar: rosnado felino, asas, ouro
d = 0.7; t = t_(d); S["cae_growl"] = norm(lp_fast((tone(70, d, (1, 2, 3, 4, 5))*(1+0.4*np.sin(2*np.pi*22*t)) + noise(d)*0.3), 900)*env(len(t), 0.05, 0.4), 0.8)
S["cae_swing"] = norm(swish(0.2, 300, 3500, 0.6), 0.6)
d = 0.2; S["cae_hit"] = norm((lp_fast(noise(d), 1500)*0.6 + sweep(200, 70, d)*0.9)*env(int(SR*d), 0.001, 0.18, 3), 0.9)
d = 1.8; t = t_(d); S["cae_ult_charge"] = norm((sweep(150, 1100, d)*0.4 + tone(75, d, (1, 2, 3))*0.4 + tone(1318, d)*0.15)*np.linspace(0.2, 1, len(t)) + hp(noise(d), 1500)*np.linspace(0, 0.3, len(t)), 0.85)
d = 0.5; S["cae_ult_hit"] = norm((lp_fast(noise(d), 1000) + sweep(260, 60, d)*1.1 + tone(1568, d)*env(int(SR*d), 0.001, 0.3)*0.3)*env(int(SR*d), 0.001, 0.45, 3), 1.0)
d = 2.2; t = t_(d); S["cae_ult_boom"] = norm((lp_fast(noise(d), 600)*0.8 + sweep(100, 26, d)*1.2 + sum(np.sin(2*np.pi*f*t) for f in (523, 784, 1046))*0.15)*env(len(t), 0.002, 2.1, 2.4), 1.0)
for k, v in S.items(): save(os.path.join(out, k + ".wav"), v)
print(len(S), "sons gerados")
