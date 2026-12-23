"""Twosome Stomp, still pictures: the stomp of the private build with Twosome Time's right arm (300/5000, 5010, 5020, 5030) laid over it.   usage: python3 tools/twosome_pose.py <pl0100_pc_moves.motlist.85> <out.png>   (needs what tools/dante.py needs)"""
import sys
from dante import *
from PIL import ImageDraw
pc=motlist(sys.argv[1])[2]
fr=np.array([5.]); S0=local(pc[2],fr); W0=world(BONES,S0)
print('joints stomp',len(S0),'same names',set(S0)==set(NAMES))
ARM=[n for n in NAMES if n.startswith('R_') and any(x in n for x in('UpperArm','Forearm','Hand','Palm','F1','F2','F3','Thumb','WeaponHand'))]
out=[('now',S0)]; ang=lambda A,B:np.degrees(np.arccos(np.clip((np.trace(A.T@B)-1)/2,-1,1)))
for i,nm in ((5000,'ahead'),(5010,'to the right'),(5020,'behind'),(5030,'to the left, across')):
    T=local(ids[i],np.array([4.])); WT=world(BONES,T); P={k:(v[0].copy(),v[1].copy()) for k,v in S0.items()}
    root=rm(WT['root'][1][0]); G={n:rm(W0[n][1][0]) for n in NAMES}
    for n in NAMES:
        if n not in ARM: continue
        pn=NAMES[PAR[NAMES.index(n)]]
        if n=='R_UpperArm':
            G[n]=rm(W0['root'][1][0])@root.T@rm(WT[n][1][0]); rel=G[pn].T@G[n]; org=rm(T[n][1][0]); print(nm,'upper arm: turned against the shoulder %.0f degrees otherwise than in Twosome Time; chests differ by %.0f'%(ang(rel,org),ang(rm(W0['Chest'][1][0]),rm(WT['Chest'][1][0]))))
        else: rel=rm(T[n][1][0]); G[n]=G[pn]@rel
        P[n]=(P[n][0],np.repeat(quat(G[pn].T@G[n])[None],1,0))
    W=world(BONES,P); d=W['R_WeaponHand']; print('   barrel (-x of R_WeaponHand)',np.round(-rm(d[1][0])[:,0],2),'hand',np.round(d[0][0],2)); out.append((nm,P))
S=430; VIEW['game']=(207,20); VIEW['three']=(42,12)
im=Image.new('RGB',(S*5,S*2),(225,225,225))
for q,(nm,P) in enumerate(out):
    b=bodies(P,{(0,'L_')} if q==0 else {(0,'L_'),(0,'R_')})[0]
    for r,(v,sp) in enumerate((('three',2.7),('game',2.9))): im.paste(Image.fromarray(draw(b,v,S,span=sp,mid=.95)[0]),(q*S,r*S))
    ImageDraw.Draw(im).text((q*S+8,6),nm,fill=(120,0,0))
im.save(sys.argv[2])
