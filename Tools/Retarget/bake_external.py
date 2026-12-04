#!/usr/bin/env python3
"""Retarget de pacotes FBX (Motifect, Mixamo) -> rigs de Trinity e Dan, via Blender (bpy). Mesma matemática do bake_kinemiq.py
(swing absoluto de membros, rotação relativa em mãos/pés/cabeça, hips escalado), com mapa de ossos por origem.
Uso: PYTHONPATH=<bpylib> python3 bake_external.py <rest.json> <saida_dir> <lista.json>
lista.json: [{"src":"origem","file":"x.fbx","name":"M_x","flags":["stationary"|"inplace"|"air"], "trim":true}]"""
import sys, os, json
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bake_kinemiq as B
import bpy
from mathutils import Matrix

C = np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]], float)   # Blender Z-up -> Y-up (glTF/Godot)

def side_roles(L):
    s = 'l' if L == 'L' else 'r'
    return {f'clavicle_{s}': 'Shoulder', f'upperarm_{s}': 'Arm', f'lowerarm_{s}': 'Fore', f'hand_{s}': 'Hand', f'thigh_{s}': 'Up', f'calf_{s}': 'Leg', f'foot_{s}': 'Foot', f'ball_{s}': 'Toe'}

def role_map(src):
    m = {}
    if src == 'mixamo':
        P = 'mixamorig:'
        m = {'pelvis': P+'Hips', 'spine_01': P+'Spine', 'spine_02': P+'Spine1', 'neck_01': P+'Neck', 'Head': P+'Head'}
        for L, S in (('L', 'Left'), ('R', 'Right')):
            s = L.lower()
            m.update({f'clavicle_{s}': P+S+'Shoulder', f'upperarm_{s}': P+S+'Arm', f'lowerarm_{s}': P+S+'ForeArm', f'hand_{s}': P+S+'Hand',
                      f'thigh_{s}': P+S+'UpLeg', f'calf_{s}': P+S+'Leg', f'foot_{s}': P+S+'Foot', f'ball_{s}': P+S+'ToeBase'})
    elif src == 'motifect':
        m = {'pelvis': '@OBJ', 'spine_01': 'Spine1', 'spine_02': 'Spine2', 'neck_01': 'Neck1', 'Head': 'Head'}
        for L, S in (('L', 'Left'), ('R', 'Right')):
            s = L.lower()
            m.update({f'clavicle_{s}': S+'Shoulder', f'upperarm_{s}': S+'Arm', f'lowerarm_{s}': S+'ForeArm', f'hand_{s}': S+'Hand',
                      f'thigh_{s}': S+'Leg', f'calf_{s}': S+'Shin', f'foot_{s}': S+'Foot', f'ball_{s}': S+'ToeBase'})
    elif src == 'kaykit':
        m = {'pelvis': 'hips', 'spine_01': 'spine', 'spine_02': 'chest', 'neck_01': 'chest', 'Head': 'head'}
        for L in ('l', 'r'):
            m.update({f'clavicle_{L}': 'chest', f'upperarm_{L}': f'upperarm.{L}', f'lowerarm_{L}': f'lowerarm.{L}', f'hand_{L}': f'hand.{L}',
                      f'thigh_{L}': f'upperleg.{L}', f'calf_{L}': f'lowerleg.{L}', f'foot_{L}': f'foot.{L}', f'ball_{L}': f'toes.{L}'})
    m['spine_03'] = m['spine_02']
    return m

def orth(R):
    return R / np.linalg.norm(R, axis=0)

def get_pose(arm, roles, bonename):
    """posição/rotação global (Y-up) de um papel no quadro atual"""
    dg = bpy.context.evaluated_depsgraph_get()
    ae = arm.evaluated_get(dg)
    W = np.array(ae.matrix_world)
    out = {}
    for r, bn in roles.items():
        M = W if bn == '@OBJ' else W @ np.array(ae.pose.bones[bn].matrix)
        out[r] = (C @ M[:3, 3], C @ (M[:3, :3] / np.linalg.norm(M[:3, :3], axis=0)) @ C.T)
    return out

def bake_clip(arm, act, src, rest, flags, trim, maxn=0):
    roles = role_map(src)
    # descanso: sem ação
    arm.animation_data_create(); arm.animation_data.action = None
    for pb in arm.pose.bones: pb.location = (0, 0, 0); pb.rotation_quaternion = (1, 0, 0, 0); pb.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
    RP = get_pose(arm, roles, None)
    feet_y = min(RP[r][0][1] for r in ('foot_l', 'foot_r', 'ball_l', 'ball_r'))
    stand_h = RP['pelvis'][0][1] - feet_y
    fwd = RP['ball_l'][0] - RP['foot_l'][0]
    arm.animation_data.action = act
    f0, f1 = int(act.frame_range[0]), int(act.frame_range[1]); fps = float(bpy.context.scene.render.fps)
    TB = {b['n']: b for b in rest}
    TR = {n: B.qmat(b['q']) for n, b in TB.items()}; TP = {n: np.array(b['o']) for n, b in TB.items()}
    ratio = TP['Hips'][1] / stand_h
    frames, hips, ground, spd, ft = [], [], [], [], []
    prev = None
    for fr in range(f0, f1 + 1):
        bpy.context.scene.frame_set(fr)
        P = get_pose(arm, roles, None)
        gp = lambda n: P[n][0]; gr = lambda n: P[n][1]
        desired, delta = {}, {}
        Rp0 = RP['pelvis'][1]
        delta['Hips'] = gr('pelvis') @ Rp0.T; desired['Hips'] = delta['Hips'] @ TR['Hips']
        for tn in B.ORDER[1:]:
            if tn in B.TORSO:
                def dsrc(r): return gr(r) @ RP[r][1].T
                if tn == 'Spine':
                    qa, qb = B.mq(dsrc('spine_01')), B.mq(dsrc('spine_03'))
                    if np.dot(qa, qb) < 0: qb = -qb
                    qm = qa + qb; qm /= np.linalg.norm(qm); delta[tn] = B.qmat(qm)
                else:
                    delta[tn] = dsrc(B.TORSO[tn] if tn != 'Chest' else 'spine_03')
                desired[tn] = delta[tn] @ TR[tn]
            elif tn in B.SWING:
                s0, s1, t1 = B.SWING[tn]
                v = gp(s1) - gp(s0); u = TP[t1] - TP[tn]
                if tn in B.RELATIVE_SWING: u = RP[s1][0] - RP[s0][0]
                sw = B.swing(u, v); delta[tn] = sw; desired[tn] = sw @ TR[tn]
            elif tn in B.REL:
                sb, tpar, spar = B.REL[tn]
                T0 = TR[tpar].T @ TR[tn]
                R0 = RP[spar][1].T @ RP[sb][1]; Rrel = gr(spar).T @ gr(sb)
                d = desired[tpar] @ T0 @ R0.T @ Rrel; desired[tn] = d; delta[tn] = d @ TR[tn].T
        frames.append([B.mq(delta[n]).round(5).tolist() for n in B.ORDER])
        pos = {'Hips': TP['Hips']}
        for tn in ['LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'LeftToes', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot', 'RightToes']:
            par = TB[tn]['p']; pn = rest[par]['n']
            pos[tn] = pos[pn] + delta[pn] @ (TP[tn] - TP[pn]) if pn in delta else TP[tn]
            if pn not in pos: pos[pn] = TP[pn]
        hmin = min(pos[b][1] - TP[b][1] for b in ['LeftFoot', 'RightFoot', 'LeftToes', 'RightToes'])
        ground.append(-hmin)
        po = (gp('pelvis') - RP['pelvis'][0]) * ratio
        po[1] = (gp('pelvis')[1] - (stand_h + feet_y if src == 'mixamo' else stand_h)) * ratio
        hips.append(po.tolist())
        # velocidade das extremidades (para achar a fase de golpe)
        ft.append([gp('foot_l')[2] - gp('pelvis')[2], gp('foot_r')[2] - gp('pelvis')[2], gp('foot_l')[1], gp('foot_r')[1]])
        ext = np.array([gp(r) for r in ('hand_l', 'hand_r', 'foot_l', 'foot_r')])
        spd.append(0.0 if prev is None else float(np.max(np.linalg.norm(ext - prev, axis=1))) * fps)
        prev = ext
    hips = np.array(hips); n = len(frames)
    if 'air' not in flags: hips[:, 1] = np.array(ground)
    gs = 0.0
    if 'loco' in flags:
        dxz = np.linalg.norm(hips[-1, [0, 2]] - hips[0, [0, 2]]); gs = float(dxz / max(1e-6, (n - 1) / fps))
        if gs < 0.05:   # clipe no lugar: velocidade de solo = recuo do pé de apoio (o mais baixo) em relação ao quadril
            F = np.array(ft); v = []
            for i in range(1, len(F)):
                k = 0 if F[i, 2] < F[i, 3] else 1
                v.append(max(0.0, -(F[i, k] - F[i - 1, k]) * fps))
            gs = float(np.mean(v) * ratio)
        hips[:, 0] = 0; hips[:, 2] = 0
    elif 'stationary' in flags or 'inplace' in flags:
        hips[:, 0] = 0; hips[:, 2] = 0
    else:
        hips[:, [0, 2]] -= hips[0, [0, 2]]
    spd = np.convolve(np.array(spd), np.ones(3) / 3, 'same')
    a, b = 0, n - 1
    imp = None
    if trim:
        pk = spd.max(); act_i = np.where(spd > 0.30 * pk)[0]
        if len(act_i):
            a = max(0, act_i[0] - int(0.20 * fps)); b = min(n - 1, act_i[-1] + int(0.30 * fps))
            hi = np.where(spd > 0.60 * pk)[0]
            imp = [float((hi[0] - a) / max(1, b - a)), float((hi[-1] - a) / max(1, b - a))]
    if maxn and (b - a + 1) > maxn: b = a + maxn - 1
    sl = slice(a, b + 1)
    hips = hips[sl]
    if not ({'stationary', 'inplace', 'loco'} & set(flags)):
        hips[:, [0, 2]] -= hips[0, [0, 2]]
    res = {'fps': fps, 'n': int(len(hips)), 'q': frames[sl], 'hips': hips.round(4).tolist(), 'gs': round(gs, 3)}
    if imp: res['imp'] = [round(imp[0], 3), round(imp[1], 3)]
    res['fwd_dot'] = round(float(fwd[2] / np.linalg.norm(fwd)), 2)
    return res

def main():
    restp, outd, lst = sys.argv[1:4]
    rest = json.load(open(restp)); items = json.load(open(lst)); os.makedirs(outd, exist_ok=True)
    out = {ch: {'bones': B.ORDER, 'clips': {}} for ch in rest}
    byfile = {}
    for it in items: byfile.setdefault(it['file'], []).append(it)
    for path, its in byfile.items():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=path)
        arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
        for it in its:
            act = None
            for a in bpy.data.actions:
                if it.get('action') is None or a.name == it['action'] or a.name.endswith('|' + it['action']): act = a; break
            if act is None: print('SEM ACAO', it); continue
            for ch in rest:
                try:
                    out[ch]['clips'][it['name']] = bake_clip(arm, act, it['src'], rest[ch], it.get('flags', []), it.get('trim', True), it.get('maxn', 0))
                except Exception as e:
                    import traceback; traceback.print_exc(); print('ERRO', it['name'], ch, e)
            c = out['trinity']['clips'].get(it['name'], {})
            print('ok', it['name'], c.get('n'), 'imp', c.get('imp'), 'gs', c.get('gs'), 'fwd', c.get('fwd_dot')); sys.stdout.flush()
    for ch in out:
        json.dump(out[ch], open(os.path.join(outd, ch + '.json'), 'w'), separators=(',', ':'))
        print(ch, len(out[ch]['clips']), os.path.getsize(os.path.join(outd, ch + '.json')) // 1024, 'KB')
main()
