#!/usr/bin/env python3
"""Prepara os pacotes externos de VFX (CC0) para o jogo. Uso: prepare_vfx.py <pasta com brk/ kpp/ ksm/ evr extraídos> <Assets/VFX>
Os originais NÃO são alterados (somente lidos). Saídas: atlas de cortes (slash), flipbooks reduzidos a <=2048 px,
partículas selecionadas e manifest.json com a grade de cada flipbook."""
import sys, os, json, glob, re
from PIL import Image
src, dst = sys.argv[1:3]
B = os.path.join(src, 'brk/brackeys_vfx_bundle')
man = {'flipbooks': {}, 'slash': {}, 'particles': [], 'smoke': []}
for d in ('slash', 'flipbooks', 'particles', 'smoke'): os.makedirs(os.path.join(dst, d), exist_ok=True)

# 1) cortes de espada (pacote "Everything"): cada pasta 1..5 = tipo; quadros individuais -> atlas Nx1
for folder, name in (('Classic', 'gold'), ('Alternative 2', 'blue'), ('Alternative 3', 'orange')):
    for t in range(1, 6):
        fs = sorted(glob.glob(os.path.join(src, 'evr', folder, str(t), '*.png')))
        ims = [Image.open(f).convert('RGBA') for f in fs]
        cw = max(i.width for i in ims); ch = max(i.height for i in ims)
        A = Image.new('RGBA', (cw * len(ims), ch), (0, 0, 0, 0))
        for k, im in enumerate(ims): A.paste(im, (k * cw + (cw - im.width) // 2, (ch - im.height) // 2), im)
        out = f'slash/{name}_{t}.png'; A.save(os.path.join(dst, out), optimize=True)
        man['slash'][f'{name}_{t}'] = {'file': out, 'cols': len(ims), 'rows': 1, 'cell': [cw, ch]}

# 2) flipbooks pré-desenhados (CodeManu, CC0): <nome>_<cols>x<rows>.png
def flip(path, key=None, maxw=1280):
    m = re.search(r'_(\d+)x(\d+)\.', path); cols, rows = int(m.group(1)), int(m.group(2))
    im = Image.open(path).convert('RGBA'); cw, ch = im.width // cols, im.height // rows
    s = min(1.0, maxw / (cw * cols)); ncw, nch = max(1, int(cw * s)), max(1, int(ch * s))
    im = im.crop((0, 0, cw * cols, ch * rows)).resize((ncw * cols, nch * rows), Image.LANCZOS)
    key = key or re.sub(r'_\d+x\d+\..*', '', os.path.basename(path))
    out = f'flipbooks/{key}.png'; im.save(os.path.join(dst, out), optimize=True)
    man['flipbooks'][key] = {'file': out, 'cols': cols, 'rows': rows, 'frames': cols * rows}
for n in ['big_hit_6x5', 'impact_white_6x4', 'explosion_6x5', 'charge_7x6', 'electric_ring_6x5', 'star_explosion_6x5', 'vortex_6x5',
          'wavy_blue_6x5', 'fire_ring_6x5', 'lightstreaks_6x5', 'fire_point_6x5', 'dithered_fire_6x5']:
    flip(os.path.join(B, 'predrawn', n + '.png'))
# 3) flipbooks de fumaça/fogo 8x8 (Thomas Iché, CC0), 1024 -> 1024 (cada quadro 128 px)
for n in ["explosion_smoke_01_8x8", "wispy_smoke_01_8x8"]:
    p = os.path.join(B, 'flipbooks', n + '.tga'); im = Image.open(p).convert('RGBA')
    if n.startswith('fire'):   # fogo sem alfa: usa luminância como alfa (mistura aditiva)
        import numpy as np
        a = np.array(im).astype(float); lum = a[..., :3].max(axis=2); a[..., 3] = lum; im = Image.fromarray(a.astype('uint8'))
    key = n.replace('_8x8', ''); out = f'flipbooks/{key}.png'; im.save(os.path.join(dst, out), optimize=True)
    man['flipbooks'][key] = {'file': out, 'cols': 8, 'rows': 8, 'frames': 64}
# 4) partículas (texturas alfa selecionadas, Picster/Kenney, CC0), 512 -> 256 para economizar
PART = ['circle_05', 'flare_01', 'light_01', 'light_02', 'light_03', 'magic_01', 'magic_02', 'magic_03', 'magic_05', 'muzzle_01', 'muzzle_03', 'muzzle_05',
        'smoke_01', 'smoke_03', 'smoke_07', 'smoke_08', 'spark_01', 'spark_03', 'spark_05', 'star_01', 'star_04', 'star_06', 'trace_01', 'trace_03', 'twirl_01', 'twirl_02',
        'scorch_01', 'scorch_02', 'dirt_01', 'dirt_02', 'slash_01', 'slash_03', 'scratch_01', 'spotlight_02']
for n in PART:
    p = os.path.join(B, 'particles', 'alpha', n + '_a.png')
    if not os.path.exists(p): print('falta', n); continue
    im = Image.open(p).convert('RGBA'); im = im.resize((256, 256), Image.LANCZOS) if im.width > 256 else im
    im.save(os.path.join(dst, 'particles', n + '.png'), optimize=True); man['particles'].append(n)
# 5) fumaça branca (Kenney Smoke Particles, CC0): 12 quadros, 256 px
for k in range(12):
    p = os.path.join(src, 'ksm/PNG/White puff', f'whitePuff{k:02d}.png')
    im = Image.open(p).convert('RGBA'); im.thumbnail((256, 256), Image.LANCZOS)
    n = f'whitepuff_{k:02d}'; im.save(os.path.join(dst, 'smoke', n + '.png'), optimize=True); man['smoke'].append(n)
json.dump(man, open(os.path.join(dst, 'manifest.json'), 'w'), indent=1)
print({k: len(v) for k, v in man.items()}); os.system(f'du -sh {dst}')
