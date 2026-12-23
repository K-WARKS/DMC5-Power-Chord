"""Stick figures of DMC3 motions as a page to turn and step through. The page holds game data: it stays on K's PC.
  dmc3view.py <folder with pl000*.pac> <out.html> "Name=8-33,8-34*5,8-39" ..."""
import json,re; from dmc3mot import *
D=sys.argv[1]; par,off=skeleton(slots(open(os.path.join(D,'pl000.pac'),'rb').read())[1])
def frames(g,i): m=motion(pack(D,g)[i]); return [dict(n='%d-%d'%(g,i),f=t,p=np.array([w[1] for w in world(par,off,m,t)])) for t in range(int(m['start']),int(m['end'])+1)]
def chain(parts,bl=6):          # six frames of blending, ours, not the game's
    out=[]
    for P in parts:
        if out:
            l=out[-1]['p']
            for k in range(min(bl,len(P))): u=(k+1)/(bl+1); P[k]['p']=l*(1-u)+P[k]['p']*u
        out+=P
    return [dict(n=x['n'],f=x['f'],p=[round(float(v),1) for v in x['p'].ravel()]) for x in out]
M=[]
for a in sys.argv[3:]:
    n,l=a.split('='); M.append(dict(name=n,fr=chain([frames(int(g),int(i)) for g,i,r in re.findall(r'(\d+)-(\d+)(?:\*(\d+))?',l) for _ in range(int(r or 1))])))
T=open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'dmc3view.html')).read()
open(sys.argv[2],'w').write(T.replace('/*DATA*/',json.dumps(dict(par=par,moves=M),separators=(',',':'))))
