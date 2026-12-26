"""Reads Dante's skeleton, motions and motion scripts out of DMC3 HD's .pac files (little-endian).
  dmc3mot.py <folder with pl000*.pac> list [pack]     motions: pack-slot, first-last frame, L = loops
  dmc3mot.py <folder> script <group> <index>          a motion script, step by step
  dmc3mot.py <folder> sounds <group> <index>          its sounds and voice, by frame
Format notes: docs/DMC3_NOTES.md. PAC layout, track kinds and the script table were first worked out for the PS2 version by
luismateusvargas/dmc-model-extractor and AtomechLLC/game-animation-library (PR 49); written anew here and checked on the HD files."""
import sys, os, struct, math
import numpy as np
U=struct.unpack_from

def slots(b):
    assert b[:4] in (b'PAC\0',b'PNST'); n=U('<I',b,4)[0]; o=U('<%dI'%n,b,8); v=sorted({x for x in o if x})+[len(b)]
    return [b[x:v[v.index(x)+1]] if x else None for x in o]

def pack(d,g): return slots(open(os.path.join(d,'pl000_00_%d.pac'%g),'rb').read())

def skeleton(m):
    """parents, offsets (cm) by bone number, from a MOD"""
    assert m[:4]==b'MOD '
    n=m[0x11]; b=U('<I',m,0x20)[0]; p,o,_,x=U('<4I',m,b); par=[-1]*n   # HD: 64-bit offsets, PS2 has it at 0x1c
    for j in range(n):
        q=m[b+p+j]; par[m[b+o+j]]=-1 if q==255 else q
    return par,np.array([U('<3f',m,b+x+32*i) for i in range(n)])

def motion(s):
    """start, end, tracks {(bone, bit): (kind, keys[frame, value, in, out])}; `left` = bytes after the last track (0-15 is padding)"""
    h=U('<I',s,0)[0]; assert s[4:8]==b'MOT\0'
    st,en,st2,en2=U('<4f',s,8); a,b,nb=U('<3H',s,0x18); mk=U('<%dH'%nb,s,0x1e); cnt=U('<I',s,h)[0]; p=h+4; T={}
    for bone,m in enumerate(mk):
        for c in ORDER:
            if not m>>c&1: continue
            size,nk,kind,_=U('<4H',s,p)
            if kind==2: r=[U('<2f',s,p+8)]; k0=16; w=2
            elif kind==3: r=[U('<2f',s,p+8+8*i) for i in range(3)]; k0=32; w=4
            else: raise ValueError('track kind %d'%kind)
            assert size>=k0+2*w*nk, (bone,c,size,nk,kind)
            K=[]
            for i in range(nk):
                q=U('<%dH'%w,s,p+k0+2*w*i); K.append((q[0]&0x7fff,)+tuple(r[j][0]+r[j][1]*q[j+1]/65535 for j in range(w-1)))
            T[bone,c]=(kind,K); p+=size
    assert len(T)==cnt,(len(T),cnt)
    return dict(start=st,end=en,range2=(st2,en2),head=(a,b),bones=nb,masks=mk,tracks=T,left=len(s)-p)
ORDER=range(9)

def value(tr,t):
    kind,K=tr
    if t<=K[0][0]: return K[0][1]
    for a,b in zip(K,K[1:]):
        if t<=b[0]:
            d=b[0]-a[0]; u=(t-a[0])/d if d else 1
            if kind==2: return a[1]+(b[1]-a[1])*u
            return (2*u**3-3*u*u+1)*a[1]+(u**3-2*u*u+u)*d*a[3]+(3*u*u-2*u**3)*b[1]+(u**3-u*u)*d*b[2]
    return K[-1][1]

def rotx(x,y,z):
    """X, then Y, then Z (measured: his idle's ankles stay at one height only this way)"""
    a,b,c,d,e,f=math.cos(x),math.sin(x),math.cos(y),math.sin(y),math.cos(z),math.sin(z)
    return np.array([[e*c,e*d*b-f*a,e*d*a+f*b],[f*c,f*d*b+e*a,f*d*a-e*b],[-d,c*b,c*a]])

def world(par,off,m,t,under=None):
    """[(rotation, position cm)] by bone at frame t; Y up, he looks along +Z, his right is -X. under=(motion, frame): the body of
    another motion for joints this one leaves out (shots are for the upper body only)"""
    W=[]
    for b,p in enumerate(par):
        v=[None]*9
        for c in range(9):
            q=m['tracks'].get((b,c)); s=t
            if q is None and under and not m['masks'][b]: q=under[0]['tracks'].get((b,c)); s=under[1]
            if q: v[c]=value(q,s)
        R=rotx(*[x or 0 for x in v[3:6]]); T=np.array([off[b][i] if v[6+i] is None else v[6+i] for i in range(3)])
        if p<0: W.append((R,T))
        else: W.append((W[p][0]@R,W[p][1]+W[p][0]@T))
    return W

class Scripts:
    """motion scripts, slot 5 of pl000.pac: which motion a (group, index) plays and what opens when"""
    LEN={0:6,1:8,2:4,3:6,4:6,5:2,6:2,7:2,8:2,0x20:4,0x21:2,0x22:6,0x23:2,0x24:4}
    def __init__(s,d):
        s.s=slots(open(os.path.join(d,'pl000.pac'),'rb').read())[5]; s.u=lambda o:U('<H',s.s,o)[0]; s.base=(10,s.u(2)+4)
    def at(s,table,g,i): b=s.base[table]+s.u(s.base[table]+2*g); return b+s.u(b+2*i)
    def motion(s,g,i): return divmod(s.u(s.at(1,g,i)+6),100)
    def steps(s,g,i):
        o=s.at(0,g,i)
        while 1:
            op=s.s[o]; n=4+2*(op-15) if 0x10<=op<=0x1f else s.LEN[op]; yield s.s[o:o+n]
            if op==2 or op==0 and s.u(o+2)==0x7fff: return
            o+=n

    def sounds(s,g,i):
        """(kind, mode, a, b, frame): kind 0 a sound (bank a, number b), 1 Dante's voice (priority a, line b), 3 by the floor (steps); 4 to 9 the same with a joint. Read by 0x2564d0 in the PS2 code; before them stand 6 bytes for each motion"""
        o=s.at(1,g,i); o+=2+6*s.s[o]; n=s.s[o]; o+=2
        for _ in range(n): k=s.s[o]-0x30; yield (k,)+tuple(s.s[o+1:o+4])+(s.u(o+4),); o+=6 if k<4 else 8

if __name__=='__main__':
    d,cmd=sys.argv[1:3]
    if cmd=='list':
        for g in [int(sys.argv[3])] if len(sys.argv)>3 else range(32):
            print(g,' '.join('%d:%d-%d%s'%(i,m['start'],m['end'],'L' if m['head'][0] else '') for i,m in ((i,motion(x)) for i,x in enumerate(pack(d,g)) if x)))
    elif cmd=='script':
        S=Scripts(d); g,i=map(int,sys.argv[3:5]); print('motion %d-%d'%S.motion(g,i))
        for r in S.steps(g,i): print('  from frame %d'%U('<H',r,2)[0] if r[0]==0 else '    '+r.hex(' '))
    elif cmd=='sounds':
        for k,m,a,b,f in Scripts(d).sounds(*map(int,sys.argv[3:5])): print('  frame %d: %s %d, %d (mode %d)'%(f,{0:'sound',1:'voice',3:'by the floor'}.get(k,'kind %d'%k),a,b,m))
