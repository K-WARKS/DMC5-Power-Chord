"""DMC3's Dante motions on DMC5's Dante. Needs Blake-Warks beside this repo (tools/mot.py, tools/model/body.py) or its path in $BLAKE; game data in $KIT (kit/dn_paths.txt, unpacked to $KIT/sh/outdn) and $DMC3 (pl000*.pac).
  from dante import *; P=retarget([(8,33,0,20),(8,34,21,36)...]) -> local poses by joint, as mot.local() gives them; draw with bodies()"""
import os,sys; H=os.path.dirname(os.path.abspath(__file__)); BL=os.environ.get('BLAKE',os.path.join(H,'../../blake-warks')); sys.path[:0]=[H,BL+'/tools',BL+'/tools/model']
from body import *; import dmc3mot as d3
KIT=os.environ.get('KIT','/home/claude/w'); R=KIT+'/sh/outdn/natives/x64/'; D3=os.environ.get('DMC3',KIT+'/dmc3/pac'); CH=R+'character/player/pl0100_dante/'
ids=motlist(R+'animation/player/pl0100/motlist/pl0100_ebo_ivo.motlist.85')[2]; BONES=ids[0].bones; NAMES=[b['name'] for b in BONES]; PAR=[b['parent'] for b in BONES]
par3,off3=d3.skeleton(d3.slots(open(D3+'/pl000.pac','rb').read())[1])
def rm(q): return mat((0,0,0),q)[:3,:3].T                                   # quaternion -> matrix, column vectors
def quat(M):
    M=np.asarray(M); w=np.sqrt(max(0,1+M[0,0]+M[1,1]+M[2,2]))/2
    if w>.05: q=np.array([(M[2,1]-M[1,2])/(4*w),(M[0,2]-M[2,0])/(4*w),(M[1,0]-M[0,1])/(4*w),w])
    else:
        e,v=np.linalg.eigh((M+M.T)/2); u=v[:,-1]; q=np.r_[u*np.sqrt(max(0,1-w*w)),w]
        if np.abs(rm(q)-M).max()>np.abs(rm(q*[1,1,1,-1])-M).max(): q=q*[1,1,1,-1]
    return q/np.linalg.norm(q)
def unit(v): return v/np.linalg.norm(v)
def frame(a,h): a=unit(a); h=unit(h-a*(h@a)); return np.stack([a,h,np.cross(a,h)],1)
BODY=mesh(CH+'pl0100_body/pl0100.mesh.1808282334'); BIND={n:np.linalg.inv(BODY['inv'][k]) for k,n in enumerate(BODY['names'])}   # row vectors
bp=lambda n:BIND[n][3,:3]; br=lambda n:np.stack([unit(r) for r in BIND[n][:3,:3]],1)
G0={}                                                                      # each joint's rotation in DMC3's rest pose (arms out, legs straight)
for n in NAMES:
    if n in BIND: G0[n]=br(n)
def lay(n,a,h,a3,h3): G0[n]=frame(np.array(a3,float),np.array(h3,float))@frame(a,h).T@br(n)
for s,x in(('L_',1),('R_',-1)):
    u,f=bp(s+'Forearm')-bp(s+'UpperArm'),bp(s+'Hand')-bp(s+'Forearm'); h=np.cross(u,f)*1.   # the elbow bends round this; in DMC3 round Y, forwards
    for n,a in((s+'UpperArm',u),(s+'Forearm',f)): lay(n,a,h,(x,0,0),(0,-x,0))
    t,c=bp(s+'Shin')-bp(s+'Thigh'),bp(s+'Foot')-bp(s+'Shin'); k=np.cross(t,c); k=np.array([1.,0,0]) if np.linalg.norm(k)<.002 else k*np.sign(k[0])
    for n,a in((s+'Thigh',t),(s+'Shin',c)): lay(n,a,k,(0,-1,0),(1,0,0))
    e=bp(s+'Toe')-bp(s+'Foot'); y=np.arctan2(e[0],e[2]); c_,s_=np.cos(-y),np.sin(-y); Y=np.array([[c_,0,s_],[0,1,0],[-s_,0,c_]])
    for n in(s+'Foot',s+'Toe'): G0[n]=Y@br(n)
MAP={'Hip':14,'Waist':(14,2,.5),'Stomach':(2,3,.4),'Chest':3,'Neck':4,'Neck_Middle':(4,5,.5),'Head':5}
for s,a,l in(('R_',6,15),('L_',10,19)): MAP.update({s+'Shoulder':a,s+'UpperArm':a+1,s+'Forearm':a+2,s+'Thigh':l,s+'Shin':l+1,s+'Foot':l+2,s+'Toe':l+3})
ll=lambda s:np.linalg.norm(bp(s+'Shin')-bp(s+'Thigh'))+np.linalg.norm(bp(s+'Foot')-bp(s+'Shin')); SC=(ll('L_')+ll('R_'))/2/92.2; UP=bp('L_Foot')[1]-10.7*SC
grip=local(ids[5230],np.array([0.]))                                        # fingers round the guns
def frames3(parts,blend=6):
    """world rotations and places of DMC3's 24 joints, motions one after the other"""
    out=[]
    for g,i,a,b in parts:
        m=d3.motion(d3.pack(D3,g)[i]); new=[d3.world(par3,off3,m,t) for t in range(a,b+1)]
        if out and blend:
            o=out[-1]
            for k in range(min(blend,len(new))):
                w=(k+1)/(blend+1); new[k]=[(rm(slerp(quat(p[0]),quat(q[0]),np.array(w))),p[1]*(1-w)+q[1]*w) for p,q in zip(o,new[k])]
        out+=new
    return out
def ik(hip,knee,foot,goal):
    """turns for thigh and shin that put the foot on goal, knee kept in its plane"""
    a,b=np.linalg.norm(knee-hip),np.linalg.norm(foot-knee); d=goal-hip; L=min(np.linalg.norm(d),(a+b)*.9995); d=unit(d); p=knee-hip; p=unit(p-d*(p@d)); c=(a*a+L*L-b*b)/(2*a*L)
    k2=hip+a*(d*c+p*np.sqrt(max(0,1-c*c))); f2=hip+d*L
    def arc(u,v): u,v=unit(u),unit(v); x=np.cross(u,v); w=1+u@v; return rm(unit(np.r_[x,w]))
    return arc(knee-hip,k2-hip),arc(foot-knee,f2-k2)
def retarget(F,feet=None):
    """DMC5 local poses {joint: (t[F,3], q[F,4])}; feet(k, 'L_'/'R_', ankle) may move an ankle's goal (m)"""
    n=len(F); T={b['name']:np.repeat(b['t'][None],n,0) for b in BONES}; Q={b['name']:np.repeat(b['q'][None],n,0) for b in BONES}; err=[]
    rest={b['name']:b for b in BONES}
    for k,W3 in enumerate(F):
        G={}; P={}
        def g3(e):
            if isinstance(e,int): return W3[e][0]
            return rm(slerp(quat(W3[e[0]][0]),quat(W3[e[1]][0]),np.array(e[2])))
        def run(extra={}):
            for j,nm in enumerate(NAMES):
                p=PAR[j]; pn=NAMES[p] if p>=0 else None; pr=G[pn] if pn else np.eye(3)
                if nm in MAP and nm in G0: g=g3(MAP[nm])@G0[nm]; g=extra.get(nm,np.eye(3))@g
                elif nm in('L_Hand','R_Hand'):
                    s=nm[:2]; r=np.eye(3)
                    for q in(s+'Palm',s+'WeaponHand'): r=r@rm(grip[q][1][0])
                    g=W3[13 if s=='L_' else 9][0]@r.T
                elif nm[:2] in('L_','R_') and any(x in nm for x in('Palm','F1','F2','F3','Thumb','WeaponHand')): g=pr@rm(grip[nm][1][0])
                else: g=pr@rm(rest[nm]['q'])
                G[nm]=g; P[nm]=(P[pn] if pn else 0)+pr@T[nm][k] if pn else T[nm][k]
        T['root'][k]=0; Q['root'][k]=[0,0,0,1]; run()
        goal={s:W3[a][1]*SC+[0,UP,0] for s,a in(('L_',21),('R_',17))}
        mid=(W3[15][1]+W3[19][1])/2*SC+[0,UP,0]; T['Hip'][k]+=mid-(P['L_Thigh']+P['R_Thigh'])/2; run(); ex={}
        for s in goal:
            z=goal[s] if feet is None else feet(k,s,goal[s]); a,b=ik(P[s+'Thigh'],P[s+'Shin'],P[s+'Foot'],z); ex[s+'Thigh']=a; ex[s+'Shin']=b; err.append(np.linalg.norm(P[s+'Foot']-z))
        run(ex)
        for j,nm in enumerate(NAMES): pr=G[NAMES[PAR[j]]] if PAR[j]>=0 else np.eye(3); Q[nm][k]=quat(pr.T@G[nm])
    return {n_:(T[n_],Q[n_]) for n_ in NAMES},err
class Pose:
    def __init__(s,pose,bones=BONES): s.pose=pose; s.bones=bones
HEAD=mesh(CH+'pl0100_01_head/pl0100_01.mesh.1808282334'); HAIR=mesh(CH+'pl0100_03_hair/pl0100_03.mesh.1808282334',1); GUN={s:mesh(R+'character/weapon/wp01_001_0%d/wp01_001_0%d.mesh.1808282334'%(i,i)) for s,i in(('L_',0),('R_',1))}
PAL=np.array([[150,40,42],[70,62,62],[115,34,36],[88,72,60],[60,60,68],[120,100,90],[95,85,80],[80,80,90],[100,60,55],[70,70,70]],float)
def bodies(pose,shot=()):
    """per frame [(vertices, triangles, colours, part)] of Dante with his guns"""
    W=world(BONES,pose); n=len(W['root'][0]); out=[]
    cb=np.zeros((len(BODY['pos']),3)); cb[BODY['tri'].ravel()]=np.repeat(PAL[BODY['mat']%10],3,0)
    for f in range(n):
        r=[(skin(BODY,W,f),BODY['tri'],cb,np.zeros(len(cb),int))]
        for M,c in((HEAD,(225,190,165)),(HAIR,(215,215,220))): r.append((skin(M,W,f),M['tri'],np.tile(np.array(c,float),(len(M['pos']),1)),np.full(len(M['pos']),5)))
        for s,c in(('L_',(200,200,208)),('R_',(48,48,54))):
            A=mat(W[s+'WeaponHand'][0][f],W[s+'WeaponHand'][1][f]); M=GUN[s]; r.append(((np.c_[M['pos'],np.ones(len(M['pos']))]@A)[:,:3],M['tri'],np.tile(np.array(c,float),(len(M['pos']),1)),np.full(len(M['pos']),3)))
            if (f,s) in shot:
                x=1 if s=='L_' else -1; b=np.array([[.30*x,0,.09],[.42*x,.05,.09],[.42*x,-.05,.09],[.42*x,0,.14],[.42*x,0,.04],[.62*x,0,.09]]); r.append(((np.c_[b,np.ones(6)]@A)[:,:3],np.array([[0,1,3],[0,3,2],[0,2,4],[0,4,1],[5,1,3],[5,3,2],[5,2,4],[5,4,1]]),np.tile([255.,215,70],(6,1)),np.full(6,4)))
        out.append(r)
    return out
