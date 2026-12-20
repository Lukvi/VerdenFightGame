"""SFX ORIGINAIS (síntese) da recarga de energia: pulso a cada ~0,4 s e acorde de energia cheia. Uso: python3 synth_charge_sfx.py <pasta_do_projeto>"""
import sys, os
sys.path.insert(0, os.path.dirname(__file__))
from synth import *
out = os.path.join(sys.argv[1], "Assets/Audio/sfx"); os.makedirs(out, exist_ok=True)
S = {}
d = 0.42; t = t_(d)
S["charge_pulse"] = norm((sweep(220, 520, d)*0.45 + tone(330, d, (1, 2))*0.3 + lp_fast(hp(noise(d), 600), 2500)*0.18)*env(len(t), 0.02, 0.38, 1.6), 0.55)
d = 0.9; t = t_(d)
ch = sum(np.sin(2*np.pi*f*t)*a for f, a in ((523, 1), (784, .7), (1046, .5), (1568, .25)))
S["charge_full"] = norm(ch*env(len(t), 0.004, 0.85, 2.0) + lp_fast(hp(noise(d), 1500), 5000)*0.12*env(len(t), 0.001, 0.2), 0.8)
for k, v in S.items(): save(os.path.join(out, k + ".wav"), v)
