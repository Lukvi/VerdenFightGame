"""Gera SFX e músicas ORIGINAIS por síntese (numpy). Sem samples de terceiros => sem licença a respeitar.
Uso: python3 synth.py <pasta_do_projeto>"""
import sys, os, wave
import numpy as np
SR = 22050
rng = np.random.default_rng(7)

def t_(d): return np.arange(int(SR*d))/SR
def env(n, a=0.005, r=0.1, curve=2.0):
    e = np.ones(n); na=min(n,max(1,int(a*SR))); nr=min(n,max(1,int(r*SR)))
    e[:na]=np.linspace(0,1,na); e[-nr:]=np.minimum(e[-nr:], np.linspace(1,0,nr)**curve); return e
def noise(d): return rng.uniform(-1,1,int(SR*d))
def lp(x, fc):
    a = np.exp(-2*np.pi*fc/SR); y=np.zeros_like(x); s=0.0
    for i in range(len(x)): s=(1-a)*x[i]+a*s; y[i]=s
    return y
def lp_fast(x, fc):
    k=max(1,int(SR/fc/2)); return np.convolve(x, np.ones(k)/k, mode="same")
def hp(x, fc): return x-lp_fast(x,fc)
def sweep(f0,f1,d):
    t=t_(d); f=np.linspace(f0,f1,len(t)); return np.sin(2*np.pi*np.cumsum(f)/SR)
def tone(f,d,harm=(1,)):
    t=t_(d); return sum(np.sin(2*np.pi*f*h*t)/h for h in harm)/len(harm)
def norm(x,g=0.9): return x/(np.max(np.abs(x))+1e-9)*g
def save(path,x):
    x=np.clip(x,-1,1); d=(x*32767).astype("<i2")
    with wave.open(path,"wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())

def sfx():
    S={}
    t=t_(0.08); S["ui_move"]=norm(np.sin(2*np.pi*880*t)*env(len(t),0.002,0.06),0.5)
    t=t_(0.25); S["ui_select"]=norm((np.sin(2*np.pi*660*t)+np.sin(2*np.pi*990*t)*0.6)*env(len(t),0.003,0.2),0.6)
    t=t_(0.18); S["ui_back"]=norm(sweep(600,300,0.18)*env(len(t),0.002,0.14),0.5)
    for nm,d,fc,g in (("hit_light",0.12,2500,0.8),("hit_heavy",0.28,1200,1.0)):
        n=noise(d); body=sweep(160 if nm=="hit_light" else 90,50,d)
        x=(lp_fast(n,fc)*0.6+body*0.9)*env(len(n),0.001,d*0.9,3); S[nm]=norm(x,g)
    d=0.15; S["block"]=norm((hp(noise(d),800)*0.5+sweep(900,500,d)*0.5)*env(int(SR*d),0.001,0.12,3),0.7)
    d=0.4; S["parry"]=norm((tone(1400,d,(1,2,3))*env(int(SR*d),0.001,0.35,2)+hp(noise(d),3000)*env(int(SR*d),0.001,0.05)*0.6),0.8)
    d=0.22; n=hp(noise(d),500); S["whoosh"]=norm(lp_fast(n,3000)*np.sin(np.linspace(0,np.pi,len(n)))**1.5,0.55)
    d=0.35; n=hp(noise(d),300); S["whoosh_big"]=norm(lp_fast(n,2000)*np.sin(np.linspace(0,np.pi,len(n)))**1.2,0.7)
    d=0.5; n=noise(d); S["water"]=norm(lp_fast(n,1800)*(1+0.4*np.sin(2*np.pi*14*t_(d)))*env(len(n),0.03,0.4),0.6)
    d=0.9; n=noise(d); S["steam"]=norm(hp(n,2000)*np.sin(np.linspace(0,np.pi,len(n)))**0.6,0.5)
    d=0.12; S["dart"]=norm((tone(1800,d)*env(int(SR*d),0.001,0.1)+hp(noise(d),2500)*0.4*env(int(SR*d),0.001,0.06)),0.6)
    d=0.4; S["flap"]=norm(lp_fast(noise(d),600)*(np.sin(2*np.pi*9*t_(d))**2)*env(int(SR*d),0.01,0.3),0.7)
    d=1.6; t=t_(d); S["ult_charge"]=norm((sweep(120,900,d)*0.5+tone(60,d)*0.5+hp(noise(d),1500)*np.linspace(0,0.5,len(t)))*np.linspace(0.2,1,len(t)),0.8)
    d=1.8; n=noise(d); S["ult_boom"]=norm((lp_fast(n,500)*0.9+sweep(90,28,d)*1.2)*env(len(n),0.002,1.7,2.5),1.0)
    d=0.5; S["ult_hit"]=norm((lp_fast(noise(d),900)+sweep(220,60,d)*1.1)*env(int(SR*d),0.001,0.45,3),0.95)
    d=1.2; t=t_(d); S["ko"]=norm((sweep(300,40,d)*env(len(t),0.002,1.1,2)+lp_fast(noise(d),700)*env(len(t),0.002,0.5,3)*0.7),0.95)
    d=2.2; t=t_(d); S["gong"]=norm(sum(np.sin(2*np.pi*f*t+rng.uniform(0,6))*a for f,a in ((110,1),(165,.6),(233,.5),(331,.35),(497,.2)))*env(len(t),0.004,2.1,1.6),0.8)
    d=0.6; t=t_(d); S["round_start"]=norm((tone(330,d,(1,2,3))*env(len(t),0.005,0.5))*0.6,0.7)
    d=1.5; t=t_(d); S["win"]=np.zeros(len(t))
    for i,(f,st) in enumerate(((392,0),(494,.18),(587,.36),(784,.55))):
        k=int(st*SR); seg=tone(f,0.9,(1,2,3))*env(int(SR*0.9),0.005,0.8)
        e=min(len(t)-k,len(seg)); S["win"][k:k+e]+=seg[:e]*0.5
    S["win"]=norm(S["win"],0.7)
    return S

NOTE=lambda n: 440*2**((n-69)/12)
def pad(freqs,d,vol=0.12):
    t=t_(d); x=sum(np.sin(2*np.pi*f*t)+0.4*np.sin(2*np.pi*f*2.01*t) for f in freqs)/len(freqs)
    return x*env(len(t),0.6,0.7,1.0)*vol
def music_menu():
    bar=3.6; seq=[(57,60,64),(53,57,60),(55,59,62),(52,56,59)]  # Am F G E
    out=np.zeros(int(SR*bar*len(seq)*2))
    mel=[69,72,71,69,67,69,64,0, 65,69,67,65,64,65,60,0]
    for r in range(2):
        for i,ch in enumerate(seq):
            o=int(SR*bar*(r*4+i)); p=pad([NOTE(n-12) for n in ch],bar+0.8); out[o:o+len(p)]+=p[:len(out)-o]
            bass=tone(NOTE(ch[0]-24),bar,(1,2))*env(int(SR*bar),0.05,0.6)*0.16; out[o:o+len(bass)]+=bass[:len(out)-o]
            for k in range(4):
                n=mel[(i*4+k)%len(mel)]
                if n: 
                    s=tone(NOTE(n),0.9,(1,2,3))*env(int(SR*0.9),0.01,0.8)*0.07; q=o+int(SR*bar*k/4); out[q:q+len(s)]+=s[:len(out)-q]
    return norm(out,0.6)
def music_fight():
    bpm=124; beat=60/bpm; bars=16; total=bars*4*beat
    out=np.zeros(int(SR*total))
    prog=[45,45,41,43]  # A A F G (bass roots)
    for b in range(bars*4):
        o=int(SR*b*beat)
        # kick
        if b%1==0:
            k=sweep(130,45,0.2)*env(int(SR*0.2),0.001,0.18,2)*0.9; out[o:o+len(k)]+=k[:len(out)-o]
        # snare on 2,4
        if b%2==1:
            s=(hp(noise(0.18),1200)*0.5)*env(int(SR*0.18),0.001,0.16,2); out[o:o+len(s)]+=s[:len(out)-o]
        # hat 8ths
        for h in (0,0.5):
            q=o+int(SR*h*beat); hh=hp(noise(0.05),6000)*env(int(SR*0.05),0.001,0.04)*0.25; out[q:q+len(hh)]+=hh[:len(out)-q]
        root=prog[(b//4)%4]
        for h in (0,0.5):
            q=o+int(SR*h*beat); bs=tone(NOTE(root),beat*0.45,(1,2,3))*env(int(SR*beat*0.45),0.003,0.3)*0.35; out[q:q+len(bs)]+=bs[:len(out)-q]
    lead=[69,0,72,71,69,0,67,64, 65,0,69,67,65,0,64,60]
    for b in range(bars*2):
        for k in range(8):
            n=lead[k+(b%2)*0] if (b//4)%2 else 0
            if n:
                q=int(SR*(b*2*beat+k*beat/4)); s=tone(NOTE(n+ (12 if (b//8)%2 else 0)),beat*0.5,(1,2))*env(int(SR*beat*0.5),0.005,0.4)*0.12; out[q:q+len(s)]+=s[:max(0,len(out)-q)]
    pa=pad([NOTE(57),NOTE(60),NOTE(64)],total,0.0)
    return norm(out,0.7)

if __name__=="__main__":
    root=sys.argv[1]
    for k,v in sfx().items(): save(os.path.join(root,"Assets/Audio/sfx",k+".wav"),v)
    save(os.path.join(root,"Assets/Music/menu.wav"),music_menu())
    save(os.path.join(root,"Assets/Music/fight.wav"),music_fight())
    print("ok")
