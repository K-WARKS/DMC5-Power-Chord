"""How far Dante's arms can turn out of the poses of his own Twosome Time (SECTORS, UPS in src/twosome_time.lua): centimetres to head / other arm / body, and a picture.   usage: python3 tools/twosome_time_poses.py <pl0100_pc_moves.motlist.85> <out.png>"""
import sys
from arm_limits import *
from PIL import ImageDraw
def arm(P,h,side,up):
    W=world(BONES,P); g=rm(W[h+'WeaponHand'][1][0])[:,0]*(1 if h=='L_' else -1); w0=np.arctan2(g[0],g[2]); a=np.radians(side)/2; c=-np.radians(up)/2; w=w0+2*a
    R_=rm([np.cos(w)*np.sin(c),0,-np.sin(w)*np.sin(c),np.cos(c)])@rm([0,np.sin(a),0,np.cos(a)]); Q={k:(v[0].copy(),v[1].copy()) for k,v in P.items()}
    Q[h+'UpperArm'][1][0]=quat(rm(W[h+'Shoulder'][1][0]).T@R_@rm(W[h+'UpperArm'][1][0])); return Q
own_=nm
def clear(P,h):
    o='R_' if h=='L_' else 'L_'; W=world(BONES,P); v=skin(BODY,W,0); mv=np.array([x.startswith(h) and any(a in x for a in('Forearm','Hand','Palm','F1','F2','F3','Thumb')) for x in own_]); g=(np.c_[GUN[h]['pos'],np.ones(len(GUN[h]['pos']))]@mat(W[h+'WeaponHand'][0][0],W[h+'WeaponHand'][1][0]))[:,:3]; m=np.concatenate([v[mv],g])
    head=np.concatenate([skin(HEAD,W,0),skin(HAIR,W,0)[::4]]); oa=v[np.array([x.startswith(o) and any(a in x for a in('UpperArm','Forearm','Hand')) for x in own_])]; to=v[np.array([x in('Chest','Stomach','Waist','Hip') for x in own_])]
    return [cKDTree(x).query(m)[0].min()*100 for x in(head,oa,to)]
if __name__=='__main__':
    VIEW['three']=(32,12); S=230; rows=[(0,0),(45,0),(-45,0),(0,40),(30,30),(-30,30),(0,-30)]; poses=[(5000,'R_'),(5010,'R_'),(5020,'R_'),(5030,'R_'),(5040,'L_'),(5050,'L_'),(5060,'L_'),(5070,'L_'),(5000,'L_'),(5040,'R_')]
    im=Image.new('RGB',(S*len(poses),S*len(rows)))
    for q,(i,h) in enumerate(poses):
        P=local(ids[i],np.array([1.])); W=world(BONES,P); g=rm(W[h+'WeaponHand'][1][0])[:,0]*(1 if h=='L_' else -1)
        print(i,ids[i].name,h,'yaw %.0f pitch %.0f'%(np.degrees(np.arctan2(g[0],g[2])),np.degrees(np.arcsin(g[1]))))
        for ax,vals in (('side',[(s,0) for s in range(-60,61,15)]),('up',[(0,u) for u in range(-45,76,15)])):
            t=[clear(arm(P,h,*x),h) for x in vals]; print('   ',ax,' '.join('%d:%.0f/%.0f/%.0f'%(x[0] or x[1],*y) for x,y in zip(vals,t)))
        for r,(s,u) in enumerate(rows): im.paste(Image.fromarray(draw(bodies(arm(P,h,s,u),{(0,h)})[0],'three',S,span=2.6,mid=1.1)[0]),(q*S,r*S)); ImageDraw.Draw(im).text((q*S+4,r*S+3),'%d %s side %d up %d'%(i,h,s,u),fill=(120,0,0))
    im.save(sys.argv[2])
