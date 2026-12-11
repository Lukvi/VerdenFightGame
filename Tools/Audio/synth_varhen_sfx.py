"""SFX ORIGINAIS (síntese) de Varhen — cristal na varinha, dobra espacial, sibilar de drenagem. Uso: python3 synth_varhen_sfx.py <pasta_do_projeto>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from synth import *
out = os.path.join(sys.argv[1], "Assets/Audio/sfx"); os.makedirs(out, exist_ok=True)

def chime(freqs, d, decay=0.9):
    t = t_(d)
    return sum(np.sin(2*np.pi*f*t)*a for f, a in freqs)*env(len(t), 0.001, decay, 2.2)
def swish(d, lo, hi, g=0.6):
    n = noise(d); return norm(lp_fast(hp(n, lo), hi)*np.sin(np.linspace(0, np.pi, len(n)))**1.4, g)
S = {}
CR = ((2093, 1), (3136, .55), (4186, .3))   # estalo agudo de cristal
S["var_swing"] = norm(swish(0.22, 400, 4500, 0.6) + chime(((2637, 1), (3951, .4)), 0.22, 0.2)*0.25, 0.6)
d = 0.2; S["var_hit"] = norm((lp_fast(noise(d), 1600)*0.5 + sweep(260, 80, d)*0.8 + chime(CR, d, 0.18)*0.3)*env(int(SR*d), 0.001, 0.18, 3), 0.9)
d = 0.55; S["var_rubrum"] = norm((lp_fast(hp(noise(d), 300), 2400)*np.sin(np.linspace(0, np.pi, int(SR*d)))**0.7 + sweep(180, 620, d)*0.5)*env(int(SR*d), 0.01, 0.5) + chime(CR, 0.55, 0.5)*0.35, 0.85)
d = 0.7; S["var_verdun"] = norm((sweep(90, 420, d)*0.7 + lp_fast(noise(d), 1400)*0.6*np.sin(np.linspace(0, np.pi, int(SR*d)))) *env(int(SR*d), 0.02, 0.6) + chime(((1568, 1), (2349, .5)), d, 0.6)*0.3, 0.9)
d = 0.8; t = t_(d); S["var_fold"] = norm((sweep(1400, 90, d)*0.6 + lp_fast(hp(noise(d), 200), 1800)*0.5)*env(len(t), 0.004, 0.75, 1.8)*(1+0.4*np.sin(2*np.pi*14*t)), 0.85)
d = 1.0; t = t_(d); S["var_drain"] = norm((hp(noise(d), 1800)*0.5*np.sin(np.linspace(0, np.pi, len(t)))**0.6 + tone(110, d, (1, 2))*0.35)*(1+0.5*np.sin(2*np.pi*9*t)), 0.75)
d = 1.0; t = t_(d); S["var_specters"] = norm(lp_fast(hp(noise(d), 500), 3000)*0.35*np.sin(np.linspace(0, np.pi, len(t)))**0.8 + chime(((784, 1), (1175, .6), (1568, .4)), d, 0.9)*(1+0.3*np.sin(2*np.pi*6*t)), 0.7)
d = 0.9; S["var_purge"] = norm(chime(((3520, 1), (5274, .6), (7040, .3)), d, 0.8) + np.concatenate([lp_fast(hp(noise(0.03), 2500), 6000)*3, np.zeros(int(SR*d) - int(SR*0.03))]), 0.8)
d = 1.8; t = t_(d); S["var_ult_charge"] = norm((sweep(180, 1500, d)*0.35 + tone(110, d, (1, 2, 3))*0.4)*np.linspace(0.2, 1, len(t)) + chime(CR, d, 1.6)*0.25*np.linspace(0, 1, len(t)) + hp(noise(d), 1800)*np.linspace(0, 0.25, len(t)), 0.85)
d = 0.5; S["var_ult_hit"] = norm((lp_fast(noise(d), 900) + sweep(240, 50, d)*1.1 + chime(CR, d, 0.4)*0.35)*env(int(SR*d), 0.001, 0.45, 3), 1.0)
d = 2.3; t = t_(d); S["var_ult_boom"] = norm((lp_fast(noise(d), 500)*0.9 + sweep(100, 24, d)*1.3 + sum(np.sin(2*np.pi*f*t) for f in (392, 587, 784))*0.15)*env(len(t), 0.002, 2.2, 2.4), 1.0)
for k, v in S.items(): save(os.path.join(out, k + ".wav"), v)
print(len(S), "sons gerados")
