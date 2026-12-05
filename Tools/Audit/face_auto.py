#!/usr/bin/env python3
"""Proposta automática de configuração do rosto a partir de Tools/Face/geo.json: gera o gráfico (2 passadas) e imprime/escreve CFG + overlay para conferência.
uso: face_auto.py <id> <out_dir>   -> <out_dir>/proposal.json, overlay.png"""
import sys, json, subprocess, cv2
cid, out = sys.argv[1], sys.argv[2]
geo = json.load(open('Tools/Face/geo.json'))[cid]
def run(extra):
    subprocess.run(['python3', 'Tools/Audit/face_chart.py', cid, out, '--rear'] + extra, check=True, capture_output=True)
run([])
c = json.load(open(f'{out}/chart.json')); mn, mx, sc = c['mn'], c['mx'], c['scale']
f = lambda x, y: ((x - mn[0]) * sc + 16, (mx[1] - y) * sc + 16)
mx_, my_ = f(geo['mouth'][0], geo['mouth'][1])
prop = {'mouth': [round(mx_), round(my_), round(0.040 * sc)]}
ff = None
if geo['eyes']:
    L = f(*geo['eyes']['eye_l'][:2]); R = f(*geo['eyes']['eye_r'][:2])
    half = min(mx_ - L[0], R[0] - mx_); half = max(half, 0.025 * sc)
    ey = (L[1] + R[1]) / 2
    ff = int(ey + 0.55 * (my_ - ey))
    s = lambda v: round(v * sc)
    prop['eyes'] = [[round(mx_ - half), round(ey), 6, s(0.0153), -s(0.0048), s(0.0042), s(0.0042)], [round(mx_ + half), round(ey), -6, s(0.0153), -s(0.0048), s(0.0042), s(0.0042)]]
    prop['front_from'] = ff
    run([f'--front-from={ff}'])
else:
    run(['--front-from=0'])
json.dump(prop, open(f'{out}/proposal.json', 'w'))
im = cv2.imread(f'{out}/chart_debug.png')
if 'eyes' in prop:
    for e in prop['eyes']:
        cv2.ellipse(im, (e[0], e[1]), (e[3], 28), e[2], 0, 360, (0, 255, 0), 2)
cv2.circle(im, (prop['mouth'][0], prop['mouth'][1]), 6, (0, 255, 0), -1)
cv2.line(im, (prop['mouth'][0] - prop['mouth'][2] // 2, prop['mouth'][1]), (prop['mouth'][0] + prop['mouth'][2] // 2, prop['mouth'][1]), (0, 255, 0), 2)
if ff: cv2.line(im, (0, ff), (1023, ff), (255, 255, 0), 1)
cv2.imwrite(f'{out}/overlay.png', cv2.resize(im, (640, 640)))
print(cid, prop)
