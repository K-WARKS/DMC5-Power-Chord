"""Stick figures of DMC3 motions as a page to turn and step through. The page holds game data: it stays on K's PC.
  dmc3view.py <folder with pl000*.pac> <out.html> "Name=8-33,8-34*5,8-39" ...
  a part: <pack>-<slot>[:from-to][*times][@degrees turned per frame][^cm higher][!frames in which a gun fires]"""
import json,re; from dmc3mot import *
D=sys.argv[1]; par,off=skeleton(slots(open(os.path.join(D,'pl000.pac'),'rb').read())[1])
def frames(g,i,a,b,turn,lift,shots,y0):
    m=motion(pack(D,g)[i]); a=int(m['start']) if a is None else a; b=int(m['end']) if b is None else b; o=[]
    for k,t in enumerate(range(a,b+1)):
        P=np.array([w[1] for w in world(par,off,m,t)]); q=math.radians(y0+turn*k); c,n=math.cos(q),math.sin(q)
        o.append(dict(n='%d-%d'%(g,i),f=t,s=t in shots or t-1 in shots,p=np.stack([P[:,0]*c+P[:,2]*n,P[:,1]+lift,P[:,2]*c-P[:,0]*n],1)))
    return o,y0+turn*(b-a+1)
def chain(parts,bl=6):          # six frames of blending, ours, not the game's
    out=[]
    for P in parts:
        if out:
            l=out[-1]['p']
            for k in range(min(bl,len(P))): u=(k+1)/(bl+1); P[k]['p']=l*(1-u)+P[k]['p']*u
        out+=P
    return [dict(n=x['n'],f=x['f'],s=int(x['s']),p=[round(float(v),1) for v in x['p'].ravel()]) for x in out]
M=[]
for a in sys.argv[3:]:
    n,l=a.split('='); parts=[]; y=0
    for g,i,f,t,r,u,h,x in re.findall(r'(\d+)-(\d+)(?::(\d+)-(\d+))?(?:\*(\d+))?(?:@(-?[\d.]+))?(?:\^(-?\d+))?(?:!([\d/]+))?',l):
        for _ in range(int(r or 1)):
            F,y=frames(int(g),int(i),int(f) if f else None,int(t) if t else None,float(u or 0),int(h or 0),{int(v) for v in x.split('/') if v},y if u else 0); parts.append(F)
    M.append(dict(name=n,fr=chain(parts)))
T=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'dmc3view.html')).read()
open(sys.argv[2],'w').write(T.replace('/*DATA*/',json.dumps(dict(par=par,moves=M),separators=(',',':'))))
