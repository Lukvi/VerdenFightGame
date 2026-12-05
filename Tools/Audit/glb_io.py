"""Leitura/escrita mínima de GLB de personagem (1 mesh, 1 primitive, skin). Reescreve a BIN do zero."""
import json, struct
import numpy as np

CT = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
NC = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

class Glb:
    def __init__(self, path):
        b = open(path, 'rb').read()
        n = struct.unpack('<I', b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        off = 20 + n
        bl = struct.unpack('<I', b[off:off + 4])[0]
        self.bin = b[off + 8:off + 8 + bl]
        p = self.j['meshes'][0]['primitives'][0]
        at = p['attributes']
        self.P = self.acc(at['POSITION']).astype(np.float32)
        self.N = self.acc(at['NORMAL']).astype(np.float32)
        self.UV = self.acc(at['TEXCOORD_0']).astype(np.float32)
        self.J = self.acc(at['JOINTS_0']).astype(np.uint8)
        self.W = self.acc(at['WEIGHTS_0']).astype(np.float32)
        self.T = self.acc(p['indices']).reshape(-1, 3).astype(np.int64)
        self.C = None   # COLOR_0 opcional (float RGBA)
        self.names = [self.j['nodes'][k]['name'] for k in self.j['skins'][0]['joints']]

    def acc(self, i):
        a = self.j['accessors'][i]; bv = self.j['bufferViews'][a['bufferView']]
        nc = NC[a['type']]
        o = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        arr = np.frombuffer(self.bin, dtype=CT[a['componentType']], count=a['count'] * nc, offset=o)
        return arr.reshape(a['count'], nc) if nc > 1 else arr

    def image_bytes(self, i):
        bv = self.j['bufferViews'][self.j['images'][i]['bufferView']]
        o = bv.get('byteOffset', 0)
        return self.bin[o:o + bv['byteLength']]

    def save(self, path, albedo_png=None, albedo_image_index=1):
        """Grava P,N,UV,J,W,T(,C) atuais. albedo_png: bytes de PNG que substituem a imagem base (índice 1)."""
        j = json.loads(json.dumps(self.j))
        chunks = []; views = []; accs = []
        def add(arr, comp, typ, target=None, minmax=False):
            raw = np.ascontiguousarray(arr).tobytes()
            pad = (-sum(len(c) for c in chunks)) % 4
            if pad: chunks.append(b'\0' * pad)
            off = sum(len(c) for c in chunks); chunks.append(raw)
            bv = {'buffer': 0, 'byteOffset': off, 'byteLength': len(raw)}
            if target: bv['target'] = target
            views.append(bv)
            a = {'bufferView': len(views) - 1, 'componentType': comp, 'count': int(len(arr)), 'type': typ}
            if minmax:
                a['min'] = arr.min(0).astype(float).tolist(); a['max'] = arr.max(0).astype(float).tolist()
            accs.append(a); return len(accs) - 1
        at = {}
        at['POSITION'] = add(self.P.astype(np.float32), 5126, 'VEC3', 34962, True)
        at['NORMAL'] = add(self.N.astype(np.float32), 5126, 'VEC3', 34962)
        at['TEXCOORD_0'] = add(self.UV.astype(np.float32), 5126, 'VEC2', 34962)
        at['JOINTS_0'] = add(self.J.astype(np.uint8), 5121, 'VEC4', 34962)
        at['WEIGHTS_0'] = add(self.W.astype(np.float32), 5126, 'VEC4', 34962)
        if self.C is not None:
            at['COLOR_0'] = add(self.C.astype(np.float32), 5126, 'VEC4', 34962)
        T = self.T.reshape(-1)
        idx = add(T.astype(np.uint32) if T.max() > 65535 else T.astype(np.uint16), 5125 if T.max() > 65535 else 5123, 'SCALAR', 34963)
        # imagens e IBM: copia os bytes originais
        for k, im in enumerate(j['images']):
            if k == albedo_image_index and albedo_png is not None:
                raw = albedo_png; im['mimeType'] = 'image/png'
            else:
                raw = self.image_bytes(k)
            pad = (-sum(len(c) for c in chunks)) % 4
            if pad: chunks.append(b'\0' * pad)
            off = sum(len(c) for c in chunks); chunks.append(raw)
            views.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(raw)}); im['bufferView'] = len(views) - 1
        ibm = self.acc(j['skins'][0]['inverseBindMatrices']).astype(np.float32)
        ibi = add(ibm, 5126, 'MAT4')
        j['skins'][0]['inverseBindMatrices'] = ibi
        j['meshes'][0]['primitives'][0]['attributes'] = at
        j['meshes'][0]['primitives'][0]['indices'] = idx
        j['accessors'] = accs; j['bufferViews'] = views
        blob = b''.join(chunks); blob += b'\0' * ((-len(blob)) % 4)
        j['buffers'] = [{'byteLength': len(blob)}]
        js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * ((-len(js)) % 4)
        out = b'glTF' + struct.pack('<II', 2, 12 + 8 + len(js) + 8 + len(blob)) + struct.pack('<I', len(js)) + b'JSON' + js + struct.pack('<I', len(blob)) + b'BIN\0' + blob
        open(path, 'wb').write(out)
