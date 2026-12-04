#!/usr/bin/env python3
"""Gera Assets/Weapons/Lumina/hold.json. Uso: lumina_hold.py bx by bz  wx wy wz  px py pz [scale]  (B=direção da lâmina, W=largura, no espaço local do RightHand)"""
import sys, json, numpy as np
a=[float(x) for x in sys.argv[1:]]
Y=np.array(a[0:3]);Y/=np.linalg.norm(Y);X=np.array(a[3:6]);X=X-Y*(X@Y);X/=np.linalg.norm(X);Z=np.cross(X,Y)
json.dump({"X":X.tolist(),"Y":Y.tolist(),"Z":Z.tolist(),"pos":a[6:9],"scale":a[9] if len(a)>9 else 1.0,
 "note":"Eixos do wrapper da Lumina no espaço local do osso RightHand (dedos = +Y local)."},open("Assets/Weapons/Lumina/hold.json","w"),indent=1)
