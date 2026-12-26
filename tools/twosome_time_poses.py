"""How far Dante's arms can lean out of the poses of his own Twosome Time (LEAN in src/twosome_time.lua): centimetres to head / other arm / body by degrees, and a picture of what the script makes of twelve directions, from behind and from above.   usage: python3 tools/twosome_time_poses.py <pl0100_pc_moves.motlist.85> <out.png> [pl0100_ebo_ivo.motlist.85 with ours in it: tools/build_front_arm.py]"""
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
LEAN={'R_':{0:(-45,25),90:(-10,0),180:(-40,0),-90:(-30,50)},'L_':{0:(-20,45),90:(-45,30),180:(-45,0),-90:(-5,40)}}; MOTION={'R_':{0:5000,90:5030,180:5020,-90:5010},'L_':{0:5040,90:5070,180:5060,-90:5050}}      # as in src/twosome_time.lua
def pick(h,way):
    t=[]
    for pose,(a,b) in LEAN[h].items(): off=(way-pose+180)%360-180; lean=min(max(off,a),b); t.append((3*abs(off-lean)+abs(lean),pose,lean,off-lean))
    return min(t)[1:]
if __name__=='__main__':
    if len(sys.argv)>3: ids=motlist(sys.argv[3])[2]
    for h in('R_','L_'):
        for pose,i in MOTION[h].items():
            P=local(ids[i],np.array([1.])); print(h,pose,ids[i].name); print('    side',' '.join('%d:%.0f/%.0f/%.0f'%(x,*clear(arm(P,h,x,0),h)) for x in range(-45,46,15))); print('    up  ',' '.join('%d:%.0f/%.0f/%.0f'%(x,*clear(arm(P,h,0,x),h)) for x in range(-30,31,10)))
    VIEW['back']=(180,18); VIEW['top']=(180,72); S=230; ways=[0,30,60,90,120,150,180,-150,-120,-90,-60,-30]; im=Image.new('RGB',(S*len(ways),S*4))
    for r,h in enumerate(('R_','L_')):
        for q,w in enumerate(ways):
            pose,lean,off=pick(h,w); P=arm(local(ids[MOTION[h][pose]],np.array([1.])),h,lean,0)
            for v,vw in enumerate(('back','top')): im.paste(Image.fromarray(draw(bodies(P,{(0,h)})[0],vw,S,span=2.0,mid=1.3)[0]),(q*S,(2*r+v)*S))
            ImageDraw.Draw(im).text((q*S+4,2*r*S+3),'%s gun, demon at %d (left +)'%({'R_':'right','L_':'left'}[h],w),fill=(120,0,0)); ImageDraw.Draw(im).text((q*S+4,2*r*S+15),'pose %d, lean %d, bullet %d'%(pose,lean,off),fill=(90,90,90))
    im.save(sys.argv[2])
