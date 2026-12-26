"""Free Ride on DMC5's Dante on a lying Hell Caina: python3 ride_film.py <out.mp4> [stills.png] [writhe|own]. DMC3's motions, speeds, steering and spin (docs/DMC3_NOTES.md); made up for the film: the curve, how he comes down, the body's way after his leap.
writhe: under him the demon writhes as DMC3's Hell does (em000.pac motion 30, its turns on top of Hell Caina's own pose); own: Hell Caina's own answer to a shot while lying (603)"""
import sys,subprocess; from dante import *; from bisect import bisect_right
from PIL import ImageDraw
HOW=sys.argv[3] if len(sys.argv)>3 else 'writhe'; RIDE,LIFT55=45,26.0      # frames he rides before the spin
SPIN=84; AFTER=2                                                          # the spin: 60 frames at least, then on until he looks ahead (0-11 from its beginning, so he pushes once more, as in DMC3); frames before the leap
# --- Dante: (pack, slot, from, to, cm higher)
P0=[(0,9,38,50,0),(0,10,0,30,0),(0,11,91,91+RIDE-1,0)]; loop=[(8,55,k%28,k%28,LIFT55) for k in range(60)]; tail=[(0,11,91,91+SPIN-60+AFTER-1,0)]; end=[(0,9,7,52,0)]
def play(parts,out,blend=6):
    for g,i,a,b,up in parts:
        m=d3.motion(d3.pack(D3,g)[i]); new=[[(r,p+[0,up,0]) for r,p in d3.world(par3,off3,m,t)] for t in range(a,b+1)]
        if out and blend:
            o=out[-1]
            for k in range(min(blend,len(new))): w=(k+1)/(blend+1); new[k]=[(rm(slerp(quat(p[0]),quat(q[0]),np.array(w))),p[1]*(1-w)+q[1]*w) for p,q in zip(o,new[k])]
        out+=new
    return out
def root0(fr,j=0): return [[(r,p-fr[k][j][1]*[1,0,1]) for r,p in fr[k]] for k in range(len(fr))]
fall=root0(play(P0[:1],[]));
for k,f in enumerate(fall): h=(len(fall)-1-k)*8.0+0; lo=min(f[18][1][1],f[22][1][1]); fall[k]=[(r,p+[0,28-lo+h,0]) for r,p in f]      # down at 4.8 m/s, soles on the body at the end
F=play(P0[1:],fall); F0=len(F); L=play(loop[:1],list(F)); L+= [f for k in range(1,60) for f in play([loop[k]],[],0)]; F=play(tail,L); LEAP=len(F); F=play(end,F,3); n=len(F)
LAND=13; PUSH=LAND+31; SP=PUSH+RIDE                                          # frames: on the body; the ride begins; the spin begins
# --- the way: speed +1 cm a frame up to 21.5; a curve by the stick; the spin -12.86 degrees a frame
yaw=np.zeros(n); face=np.zeros(n); pos=np.zeros((n,3)); v=0.0
for k in range(1,n):
    yaw[k]=yaw[k-1]+(2.2 if PUSH+14<=k<PUSH+RIDE else 0.0)
    if PUSH<=k<LEAP: v=min(21.5,v+1); a=np.radians(yaw[k]); pos[k]=pos[k-1]+[np.sin(a)*v/100,0,np.cos(a)*v/100]
    else: pos[k]=pos[k-1]
    face[k]=yaw[k]
    if SP<=k<SP+SPIN: face[k]=yaw[k]-360.0*3*(k-SP)/SPIN
shots=[(SP+28*r+x,s) for r in range(3) for x,s in((0,'R_'),(6,'L_'),(14,'R_'),(20,'L_')) if 28*r+x<60]
print('frames',n,'lands',LAND,'pushes off',PUSH,'spins',SP,'leaps',LEAP,'way %.1f m'%np.linalg.norm(np.diff(pos,axis=0),axis=1).sum(),'shots',len(shots))
# --- Hell Caina, head ahead, its hip 25 cm ahead of his middle (DMC3)
EM=mesh(R+'character/enemy/em0000/em0000.mesh.1808282334'); eids=motlist(R+'animation/enemy/em0000/motlist/em0000_damage.motlist.85')[2]; EB=eids[601].bones; EN=[b['name'] for b in EB]; EP=[b['parent'] for b in EB]
Lie=local(eids[601],np.array([0.])); WL=world(EB,Lie); hip=WL['Hip'][0][0]; ax=WL['Chest'][0][0]-hip; Y0=np.arctan2(ax[0],ax[2])      # head's direction
def ry(a): c,s=np.cos(a),np.sin(a); return np.array([[c,0,s],[0,1,0],[-s,0,c]])
s3=d3.slots(open(D3+'/em000.pac','rb').read()); m3=d3.slots(s3[35]); ep,eo=d3.skeleton(s3[1]); W3=lambda i,t:d3.world(ep,eo,d3.motion(m3[i]),t)
ref=W3(56,0); a3=ref[3][1]-ref[1][1]; A=ry(Y0-np.arctan2(a3[0],a3[2]))
EM3={'Hip':1,'Chest':3,'Neck':4,'Head':5}
for s,arm,leg in(('R_',6,15),('L_',10,18)): EM3.update({s+'Shoulder':arm,s+'UpperArm':arm+1,s+'Forearm':arm+2,s+'Hand':arm+3,s+'Thigh':leg,s+'Shin':leg+1,s+'Foot':leg+2})
def writhing(t):
    """DMC3's turns away from its lying pose, on top of Hell Caina's; the hip stays under his boot"""
    w=W3(30,t) if t<85 else W3(56,(t-85)%99)
    def pose_(f):
        G={}; Y={}; pose={}
        for j,nm in enumerate(EN):
            pn=EN[EP[j]] if EP[j]>=0 else None; pr=G[pn] if pn else np.eye(3); g=pr@rm(Lie[nm][1][0])
            if nm in EM3: k=EM3[nm]; q=quat(A@w[k][0]@ref[k][0].T@A.T); g=rm(slerp(np.array([0,0,0,1.]),q,np.array(f.get(limb(nm),1.))))@rm(WL[nm][1][0])
            G[nm]=g; Y[nm]=(Y[pn] if pn else 0)+pr@Lie[nm][0][0]; pose[nm]=(Lie[nm][0],quat(pr.T@g)[None])
        return pose,Y
    f={}                                                                    # a limb that would go into the floor turns less
    for _ in range(12):
        pose,Y=pose_(f); bad={limb(nm) for nm in EM3 if limb(nm) and Y[nm][1]<min(.05,WL[nm][0][0][1])-.01}
        if not bad: break
        for l in bad: f[l]=f.get(l,1.)-.09
    return pose
def limb(nm): return nm[:2]+('arm' if any(x in nm for x in('Arm','arm','Hand','Shoulder')) else 'leg') if nm[:2] in('L_','R_') else None
def caina(pose): W=world(EB,pose); v_=skin(EM,W,0); h=W['Hip'][0][0]; return (v_-[h[0],0,h[2]])@ry(-Y0).T,h        # rows: turned so that the head looks along +z, hip at 0
still,_=caina(Lie); low=np.percentile(still[:,1],1); print('lowest',low)
BODY0=np.array([0,0,.25*SC*1.0])
# heights: what is under each sole (the body as it lies)
own=BODY['bi'][np.arange(len(BODY['bi'])),BODY['bw'].argmax(1)]; SOLE={s:np.array([x in(s+'Foot',s+'Toe',s+'Foot_twist') for x in BODY['names']])[own] for s in('R_','L_')}
kk=PUSH+40; Pz,_=retarget(F[kk:kk+1]); Wz=world(BONES,Pz); vz=skin(BODY,Wz,0); up={}
for s in('R_','L_'):
    q=vz[SOLE[s]]; low_=q[:,1].min(); c=q[q[:,1]<low_+.03].mean(0); d=still+BODY0-c; near=np.hypot(d[:,0],d[:,2])<.07; top=np.percentile((still+BODY0)[near,1],85) if near.any() else 0; up[s]=top-.015-low_; print(s,'sole at',c.round(2),'body there',round(float(top),2),'-> %.2f'%up[s])
def feet(k,s,g):
    w=1.0
    if k>=LEAP: w=max(0,1-(k-LEAP)/4)
    if s=='L_' and k<LEAP: w=np.clip((F[k][22][1][1]-5)/20,0,1)                 # down on the floor for the push
    return g+[0,up[s]*w,0]
P,_=retarget(F,feet); B=bodies(P,{(k+d,s) for k,s in shots for d in(0,1)})
col=np.tile([112.,100,92],(len(EM['pos']),1)); part=np.zeros(len(col),int); own603=[caina(local(eids[603],np.array([float(f)])))[0] for f in range(46)]
La=Lie
def off(k):                                                                # thrown by the leap: 12 m/s, 5 degrees up, DMC3's fall; ours for the film
    t=k-LEAP; w=min((t+1)/8,1); Lb=local(eids[204],np.array([float(10+min(t,20))])); X=min(t,16); x=.20*X+sum(.20*(1-1/14)**j for j in range(max(0,t-16))); y=max(0,.35*np.sin(np.pi*min(t/16,1)))
    u=w*min(1,max(0,(22-t)/8)); L={q:(La[q][0]*(1-u)+Lb[q][0]*u,slerp(La[q][1],Lb[q][1],np.array([u]))) for q in La}; v_,h=caina(L); return v_-[0,(h[1]-hip[1])*1.0,0]+[0,y,x]
for k in range(n):
    a=np.radians(face[k]); M_=ry(a).T
    for j in range(len(B[k])): v_,*r=B[k][j]; B[k][j]=(v_@M_+pos[k],*r)
    if k<LAND: v_=still
    elif k>=LEAP: v_=off(k)
    elif HOW=='writhe': v_=caina(writhing(k-LAND))[0]
    else: v_=own603[min(k-LAND,45)]
    B[k].append(((v_+BODY0)@M_+pos[k],EM['tri'],col,part))
    c=np.floor(pos[k][[0,2]]); V=[];T=[];C=[]
    for x in range(-14,15):
        for z in range(-14,15):
            X,Z=c[0]+x,c[1]+z; i=len(V); V+=[[X,-.004,Z],[X+1,-.004,Z],[X+1,-.004,Z+1],[X,-.004,Z+1]]; T+=[[i,i+2,i+1],[i,i+3,i+2]]; C+=[[168.,168,172] if (X+Z)%2 else [140.,140,146]]*4
    B[k].append((np.array(V),np.array(T),np.array(C),np.zeros(len(V),int)))
def cam(k,name):                                                           # the cameras turn with the way, slowly
    lo=max(0,k-14); y=np.mean(yaw[lo:k+15]); return {'game':(y+190,18),'side':(y-90,8),'near':(y+38,14)}[name]
if __name__=='__main__':
    S=480; im=[]
    for k,b in enumerate(B):
        o=Image.new('RGB',(S*3,S)); m=pos[k]*1.0
        for q,(v_,sp,md) in enumerate((('game',4.6,1.0),('side',4.2,1.05),('near',2.9,.85))):
            VIEW['x']=cam(k,v_); e=np.clip((k-LEAP)/12,0,1) if k>=LEAP else 0.; e=e*e*(3-2*e); h=P['Hip'][0][k]@ry(np.radians(face[k])).T if e else np.zeros(3)      # off the body the cameras go with him, the one from the side takes in both
            wide={'game':1.5,'side':2.1,'near':1.5}[v_]; far=.35 if v_=='side' else 1.; x=m+h*[far*e,0,far*e]; ps=[(a-[x[0],0,x[2]],t,c,g) for a,t,c,g in b]
            o.paste(Image.fromarray(draw(ps,'x',S,span=sp*(1+(wide-1)*e),mid=md+(max(h[1],1.)-1.)*e*(.4 if v_=='side' else .8)+(.6*e if v_=='side' else 0))[0]),(q*S,0))
        ImageDraw.Draw(o).text((8,S-18),'frame %d'%k,fill=(90,0,0)); im.append(o)
    pk=[LAND+2,LAND+28,PUSH+17,PUSH+40,SP+2,SP+8,SP+15,SP+21,LEAP-2,LEAP+4,LEAP+12,n-6]; w,h=int(S*3*.55),int(S*.55); s=Image.new('RGB',(w*2,h*6))
    for q,k in enumerate(pk): s.paste(im[k].resize((w,h)),((q%2)*w,(q//2)*h))
    len(sys.argv)>2 and s.save(sys.argv[2])
    f=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(S*3,S),'-r','60','-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','18','-movflags','+faststart',sys.argv[1]],stdin=subprocess.PIPE)
    for lab,rep in(('full speed',1),('full speed',1),('a third of the speed',3)):
        for o in im+[im[-1]]*(25//rep):
            x=o.copy(); ImageDraw.Draw(x).text((8,6),lab,fill=(120,0,0)); y=x.tobytes()
            for _ in range(rep): f.stdin.write(y)
    f.stdin.close(); f.wait()
