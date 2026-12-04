#!/usr/bin/env python3
"""Retargeting KinemIQ (Quaternius Universal Skeleton) -> esqueletos de Trinity e Dan.
Uso: bake_kinemiq.py <pasta_do_pacote> <rest.json (export_rest.gd)> <saida_dir>
Método (sem substituir rigs): para ossos de membro/tronco, 'swing' absoluto — a direção do osso na pose da fonte vira a direção
do osso no rig alvo (independe de T/A-pose e de convenção de eixo local); mãos/pés/cabeça: rotação relativa ao pai;
Hips: delta global + deslocamento vertical escalado pela razão das alturas dos quadris. Ossos sem equivalente (capa, asas, arma)
não são tocados. Saída: deltas globais (quaternions xyzw) sobre a rotação de descanso global — o contrato do PoseUtil."""
import sys, json, glob, os, struct
import numpy as np

def read_glb(p):
    d = open(p, 'rb').read(); l, _ = struct.unpack('<II', d[12:20]); j = json.loads(d[20:20+l]); off = 20 + l + 8
    return j, d[off:]

def qmat(q):
    x, y, z, w = q
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])

def mq(R):
    t = np.trace(R)
    if t > 0:
        s = np.sqrt(t+1)*2; q = [(R[2,1]-R[1,2])/s, (R[0,2]-R[2,0])/s, (R[1,0]-R[0,1])/s, s/4]
    elif R[0,0] > R[1,1] and R[0,0] > R[2,2]:
        s = np.sqrt(1+R[0,0]-R[1,1]-R[2,2])*2; q = [s/4, (R[0,1]+R[1,0])/s, (R[0,2]+R[2,0])/s, (R[2,1]-R[1,2])/s]
    elif R[1,1] > R[2,2]:
        s = np.sqrt(1+R[1,1]-R[0,0]-R[2,2])*2; q = [(R[0,1]+R[1,0])/s, s/4, (R[1,2]+R[2,1])/s, (R[0,2]-R[2,0])/s]
    else:
        s = np.sqrt(1+R[2,2]-R[0,0]-R[1,1])*2; q = [(R[0,2]+R[2,0])/s, (R[1,2]+R[2,1])/s, s/4, (R[1,0]-R[0,1])/s]
    q = np.array(q); q /= np.linalg.norm(q); return q if q[3] >= 0 else -q

def slerp(a, b, t):
    d = a @ b
    if d < 0: b = -b; d = -d
    if d > 0.9995: r = a + t*(b-a); return r/np.linalg.norm(r)
    th = np.arccos(d); return (np.sin((1-t)*th)*a + np.sin(t*th)*b)/np.sin(th)

def swing(u, v):
    u = u/np.linalg.norm(u); v = v/np.linalg.norm(v); c = u @ v
    if c < -0.9999:
        ax = np.cross(u, [1, 0, 0]); ax = ax if np.linalg.norm(ax) > 1e-3 else np.cross(u, [0, 0, 1]); ax /= np.linalg.norm(ax)
        return qmat([*ax, 0.0])
    ax = np.cross(u, v); s = np.sqrt((1+c)*2); q = [*(ax/s), s/2]
    return qmat(np.array(q)/np.linalg.norm(q))

class Skel:
    def __init__(self, j):
        self.N = j['nodes']; self.par = {}
        for i, n in enumerate(self.N):
            for c in n.get('children', []): self.par[c] = i
        self.idx = {n['name']: i for i, n in enumerate(self.N)}
        self.order = []; seen = set()
        def visit(i):
            if i in seen: return
            if i in self.par: visit(self.par[i])
            seen.add(i); self.order.append(i)
        for i in range(len(self.N)): visit(i)
    def local(self, i, rot=None, tr=None):
        n = self.N[i]; T = np.eye(4)
        T[:3, :3] = qmat(rot if rot is not None else n.get('rotation', [0, 0, 0, 1]))*np.array(n.get('scale', [1, 1, 1]))
        T[:3, 3] = tr if tr is not None else n.get('translation', [0, 0, 0]); return T
    def glob(self, rots=None, trs=None):
        G = {}
        for i in self.order:
            L = self.local(i, (rots or {}).get(i), (trs or {}).get(i))
            G[i] = G[self.par[i]] @ L if i in self.par else L
        return G

# (osso alvo sufixo, fonte, filho_fonte, filho_alvo)
def swing_map(side):
    S = 'l' if side == 'Left' else 'r'
    return {
        side+'Shoulder': (f'clavicle_{S}', f'upperarm_{S}', side+'UpperArm'),
        side+'UpperArm': (f'upperarm_{S}', f'lowerarm_{S}', side+'LowerArm'),
        side+'LowerArm': (f'lowerarm_{S}', f'hand_{S}', side+'Hand'),
        side+'UpperLeg': (f'thigh_{S}', f'calf_{S}', side+'LowerLeg'),
        side+'LowerLeg': (f'calf_{S}', f'foot_{S}', side+'Foot'),
        side+'Foot': (f'foot_{S}', f'ball_{S}', side+'Toes'),
    }
SWING = {'Spine': ('spine_01', 'spine_02', 'Chest'), 'Chest': ('spine_02', 'neck_01', 'Neck'), 'Neck': ('neck_01', 'Head', 'Head')}
SWING.update(swing_map('Left')); SWING.update(swing_map('Right'))
REL = {'LeftHand': ('hand_l', 'LeftLowerArm', 'lowerarm_l'), 'RightHand': ('hand_r', 'RightLowerArm', 'lowerarm_r'),
       'LeftToes': ('ball_l', 'LeftFoot', 'foot_l'), 'RightToes': ('ball_r', 'RightFoot', 'foot_r'), 'Head': ('Head', 'Neck', 'neck_01')}
RELATIVE_SWING = {'Spine', 'Chest', 'Neck'}
import os
TORSO_MODE = os.environ.get('TORSO_MODE', 'mid')   # swing | full | mid
TORSO = {'Spine': 'spine_01', 'Chest': 'spine_03', 'Neck': 'neck_01'}   # osso-fonte da rotação completa
# clipes em que o personagem fica no chão: pés são "plantados" (altura do quadril derivada do pé mais baixo)
AIRBORNE = {'Jump_take_off', 'Jump_in_the_air', 'Dodge_roll', 'Death_fall_backwards', 'Move_get_up_from_the_ground', 'Hit_knockback'}
# ataques: sem avanço do quadril (o jogo decide o deslocamento; evita pés deslizando)
STATIONARY = {'Sword_slash', 'Punch_jab_left_2', 'Punch_cross_right_2', 'Punch_hook_right_2', 'Block_with_the_sword', 'Hit_to_the_chest', 'Hit_to_the_head'}
INPLACE = {'Dodge_roll', 'Move_get_up_from_the_ground', 'Hit_knockback', 'Death_fall_backwards'}
ORDER = ['Hips', 'Spine', 'Chest', 'Neck', 'Head', 'LeftShoulder', 'RightShoulder', 'LeftUpperArm', 'RightUpperArm', 'LeftLowerArm', 'RightLowerArm',
         'LeftHand', 'RightHand', 'LeftUpperLeg', 'RightUpperLeg', 'LeftLowerLeg', 'RightLowerLeg', 'LeftFoot', 'RightFoot', 'LeftToes', 'RightToes']

def acc(j, buf, a):
    A = j['accessors'][a]; bv = j['bufferViews'][A['bufferView']]; nc = {'SCALAR': 1, 'VEC3': 3, 'VEC4': 4}[A['type']]
    return np.frombuffer(buf, np.float32, A['count']*nc, bv.get('byteOffset', 0)+A.get('byteOffset', 0)).reshape(A['count'], nc)

def main():
    pk, restp, outd = sys.argv[1:4]
    mj, _ = read_glb(os.path.join(pk, 'KinemIQ_Mannequin.glb')); M = Skel(mj); MG = M.glob()
    rest = json.load(open(restp)); os.makedirs(outd, exist_ok=True)
    for ch in rest:
        tb = {b['n']: b for b in rest[ch]}
        TR = {n: qmat(b['q']) for n, b in tb.items()}; TP = {n: np.array(b['o']) for n, b in tb.items()}
        ratio = TP['Hips'][1] / MG[M.idx['pelvis']][1, 3]
        out = {'bones': ORDER, 'clips': {}}
        for f in sorted(glob.glob(os.path.join(pk, 'GLB', '*.glb'))):
            j, buf = read_glb(f); S = Skel(j); an = j['animations'][0]; name = an['name']
            rt = {}; tt = {}
            for c in an['channels']:
                i = c['target']['node']; s = an['samplers'][c['sampler']]
                t = acc(j, buf, s['input'])[:, 0]; v = acc(j, buf, s['output'])
                (rt if c['target']['path'] == 'rotation' else tt)[i] = (t, v)
            nfr = max(len(t) for t, _ in rt.values()); fps = 30.0
            tmax = max(t[-1] for t, _ in rt.values()); nfr = int(round(tmax*fps))+1
            frames = []; hips = []; ground = []
            for k in range(nfr):
                tm = k/fps; rots = {}; trs = {}
                for i, (t, v) in rt.items():
                    kk = min(np.searchsorted(t, tm, 'right')-1, len(t)-1)
                    if kk >= len(t)-1: rots[i] = v[-1]
                    else: rots[i] = slerp(v[kk]/np.linalg.norm(v[kk]), v[kk+1]/np.linalg.norm(v[kk+1]), (tm-t[kk])/(t[kk+1]-t[kk]))
                for i, (t, v) in tt.items():
                    kk = min(np.searchsorted(t, tm, 'right')-1, len(t)-1)
                    trs[i] = v[-1] if kk >= len(t)-1 else v[kk] + (v[kk+1]-v[kk])*(tm-t[kk])/(t[kk+1]-t[kk])
                G = S.glob(rots, trs)
                def gp(n): return G[S.idx[n]][:3, 3]
                def gr(n, GG=G, SS=S):
                    m = GG[SS.idx[n]][:3, :3]; return m/np.linalg.norm(m, axis=0)
                desired = {}; delta = {}
                # Hips
                Rp = gr('pelvis'); Rp0 = MG[M.idx['pelvis']][:3, :3]; Rp0 = Rp0/np.linalg.norm(Rp0, axis=0)
                delta['Hips'] = Rp @ Rp0.T; desired['Hips'] = delta['Hips'] @ TR['Hips']
                for tn in ORDER[1:]:
                    if tn in TORSO and TORSO_MODE != 'swing':   # tronco/pescoço: rotação global COMPLETA (inclui torção); swing puro deixava o quadril girar sozinho e torcia a cintura
                        def dsrc(sr):
                            R0 = MG[M.idx[sr]][:3, :3]; R0 = R0/np.linalg.norm(R0, axis=0)
                            return gr(sr) @ R0.T
                        if tn == 'Spine' and TORSO_MODE == 'mid':
                            a, b = dsrc('spine_01'), dsrc('spine_03')
                            qa, qb = mq(a), mq(b)
                            if np.dot(qa, qb) < 0: qb = -qb
                            qm = qa + qb; qm /= np.linalg.norm(qm); delta[tn] = qmat(qm)
                        else:
                            delta[tn] = dsrc('spine_03' if tn == 'Spine' else TORSO[tn])
                        desired[tn] = delta[tn] @ TR[tn]
                    elif tn in SWING:
                        s0, s1, t1 = SWING[tn]
                        v = gp(s1)-gp(s0); u = TP[t1]-TP[tn]
                        if tn in RELATIVE_SWING:   # tronco: só a variação em relação ao descanso da fonte (não importa a inclinação do mannequin)
                            u = MG[M.idx[s1]][:3, 3]-MG[M.idx[s0]][:3, 3]
                        sw = swing(u, v); delta[tn] = sw; desired[tn] = sw @ TR[tn]
                    elif tn in REL:
                        sb, tpar, spar = REL[tn]
                        T0 = TR[tpar].T @ TR[tn]
                        sp0 = MG[M.idx[spar]][:3, :3]; sp0 = sp0/np.linalg.norm(sp0, axis=0); sb0 = MG[M.idx[sb]][:3, :3]; sb0 = sb0/np.linalg.norm(sb0, axis=0)
                        R0 = sp0.T @ sb0; Rrel = gr(spar).T @ gr(sb)
                        d = desired[tpar] @ T0 @ R0.T @ Rrel; desired[tn] = d; delta[tn] = d @ TR[tn].T
                frames.append([mq(delta[n]).round(5).tolist() for n in ORDER])
                # altura do pé mais baixo (sem deslocamento do quadril) -> plantar
                pos = {'Hips': TP['Hips']}
                for tn in ['LeftUpperLeg', 'LeftLowerLeg', 'LeftFoot', 'LeftToes', 'RightUpperLeg', 'RightLowerLeg', 'RightFoot', 'RightToes']:
                    par = tb[tn]['p']; pn = rest[ch][par]['n']
                    pos[tn] = pos[pn] + delta[pn] @ (TP[tn]-TP[pn]) if pn in delta else TP[tn]
                    if pn not in pos: pos[pn] = TP[pn]
                hmin = min(pos[b][1]-TP[b][1] for b in ['LeftFoot', 'RightFoot', 'LeftToes', 'RightToes'])
                ground.append(-hmin)
                po = (gp('pelvis') - MG[M.idx['pelvis']][:3, 3])*ratio
                hips.append(po.tolist())
            hips = np.array(hips)
            if name not in AIRBORNE:
                hips[:, 1] = np.array(ground)
            if name in STATIONARY:
                hips[:, 0] = 0; hips[:, 2] = 0
            gs = 0.0
            if 'Walk' in name or 'Run' in name:
                for i, (t, v) in tt.items():
                    if S.N[i]['name'] == 'pelvis': gs = float(np.linalg.norm((v[-1]-v[0])[:2]))/float(t[-1])*ratio
            if name in INPLACE:
                hips[:, 0] = 0; hips[:, 2] = 0
            else:
                hips[:, [0, 2]] -= hips[0, [0, 2]]
                if abs(hips[-1, 0]) > 0.05 or abs(hips[-1, 2]) > 0.05:  # tira deriva (root motion embutido no pelvis)
                    for ax in (0, 2): hips[:, ax] -= np.linspace(0, hips[-1, ax], len(hips))
            out['clips'][name] = {'fps': fps, 'n': nfr, 'q': frames, 'hips': hips.round(4).tolist(), 'gs': round(gs, 3)}
        json.dump(out, open(os.path.join(outd, ch+'.json'), 'w'), separators=(',', ':'))
        print(ch, len(out['clips']), 'clipes', os.path.getsize(os.path.join(outd, ch+'.json'))//1024, 'KB')
if __name__ == "__main__":
    main()
