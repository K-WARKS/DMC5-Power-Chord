"""Twosome Stomp: Twosome Time's upper body on the stomp's legs, bent as he is there, and the stomp's left arm.   usage: python3 tools/twosome_pose.py <pl0100_pc_moves.motlist.85> <out.png>   (needs what tools/dante.py needs)
  compose(S, T, ...): S local poses of the stomp, T of Twosome Time, both n frames -> local poses, and how far the left hand is off its place (m)"""
import sys
from dante import *
FINGERS=('Palm','F1','F2','F3','Thumb','WeaponHand','Hand')
SPINE=['Waist','Stomach','Chest','Neck','Neck_Middle','Head']
FIRE,SHOTS=2,(6,9,12)
def arc(u,v): u,v=unit(u),unit(v); return rm(unit(np.r_[np.cross(u,v),1+u@v]))
def part(A,B,w): return rm(slerp(quat(A),quat(B),np.array(float(w))))
def compose(S,T,bend=1.0,hip=.35,level=1.0,head=0.0,reach=.985,left=(0,0,0),turn=0.0,chest=.4,gaze=None,shots=()):
    """bend: 1 = leans as far as in the stomp, 0 = upright; hip: how much of the turn the hips take (the feet stay); level: 1 = the right gun stays level, 0 = it goes down with the body; head: 1 = he looks where the stomp looks;
    turn: degrees that the right arm goes further to the left (Twosome Time has four directions), chest: the part of that which the chest does; gaze: degrees to the left he looks at, level, as far as the neck goes (70 from the chest); shots: frames at which the right gun shoots, FIRE is the left one's. The left gun points at what it points at in the stomp"""
    WS,WT=world(BONES,S),world(BONES,T); n=len(S['root'][0]); P={k:(v[0].copy(),v[1].copy()) for k,v in S.items()}; off=[]
    lean=lambda W:(W['Neck'][0]-W['Hip'][0]).mean(0); B=part(np.eye(3),arc(lean(WT),lean({x:(v[0][:1],v[1][:1]) for x,v in WS.items()})),bend); yaw=lambda w:mat((0,0,0),(0,np.sin(np.radians(turn*w)/2),0,np.cos(np.radians(turn*w)/2)))[:3,:3].T
    ri=[x for x in NAMES if x.startswith('R_') and any(a in x for a in('Shoulder','UpperArm','Triceps','Forearm')+FINGERS)]
    J1=lambda x,k:rm(WS[x][1][k])@rm(WS[x][1][0]).T; at=lambda k:[FIRE+min(1.5 if i==len(shots)-1 else 2.,9)*(k-t) for i,t in enumerate(shots) if k>=t]; near=lambda k:int(round(min(at(k)[-1],n-1))) if at(k) else 0      # each shot of a burst begins anew, twice as fast as the stomp's
    J=lambda x,k:J1(x,k)@part(np.eye(3),J1(x,near(k)),.5)      # what the shot does to a joint of the stomp, from its first frame on
    aim=rm(WS['L_WeaponHand'][1][0])[:,0]; back=(WS['L_Hand'][0]-WS['L_Hand'][0][0])-(WS['L_Shoulder'][0]-WS['L_Shoulder'][0][0]); up=unit(np.array([0,1,0])-aim*aim[1])
    kick=[(back[k]@aim,back[k]@up,np.arcsin(np.clip(rm(WS['L_WeaponHand'][1][k])[:,0]@up,-1,1))) for k in range(n)]      # along the barrel, up, how far the muzzle climbs
    for k in range(n):
        gs={x:rm(WS[x][1][k]) for x in NAMES}; gt={x:rm(WT[x][1][k]) for x in NAMES}; want={}
        want['Hip']=J('Hip',k)@part(rm(WS['Hip'][1][0]),B@gt['Hip'],hip)
        for x,w in zip(SPINE,(.55,.85,1,1,1,1)): want[x]=J(x,k)@yaw(chest*(w if x in SPINE[:3] else .5))@part(rm(WS[x][1][0]),B@gt[x],w)
        want['Head']=part(want['Head'],gs['Head'],head); want['Neck_Middle']=part(want['Neck_Middle'],gs['Neck_Middle'],head/2)
        if gaze is not None:
            z=(J('Chest',k).T@want['Chest']@br('Chest').T)[:,2]; c=np.degrees(np.arctan2(z[0],z[2])); a=np.radians(c+np.clip((gaze-c+180)%360-180,-70,70)); f=np.array([np.sin(a),-.1,np.cos(a)]); f=unit(f); u=unit(np.array([0,1,0])-f*f[1])
            want['Head']=J('Head',k)@np.stack([np.cross(u,f),u,f],1)@br('Head'); want['Neck_Middle']=part(want['Neck_Middle'],want['Head']@br('Head').T@br('Neck_Middle'),.5)
        for x in('L_Shoulder','R_Shoulder'): want[x]=J('Chest',k)@yaw(chest if x[0]=='L' else (1+chest)/2)@B@gt[x]
        for x in('R_UpperArm','R_Forearm','R_Hand'): want[x]=yaw(1)@part(B@gt[x],gt[x],level)
        for x in('L_UpperArm','L_Forearm','L_Hand','L_Thigh','L_Shin','L_Foot','R_Thigh','R_Shin','R_Foot'): want[x]=gs[x]
        def run():
            G,X={},{}
            for j,x in enumerate(NAMES):
                pn=NAMES[PAR[j]] if PAR[j]>=0 else None; src=T if x in ri or x in SPINE else S; t=src[x][0][k]
                if x=='Hip': t=S[x][0][k]
                pr=G[pn] if pn else np.eye(3); G[x]=want[x] if x in want else pr@rm(src[x][1][k]); X[x]=(X[pn] if pn else 0)+pr@t; P[x][0][k]=t; P[x][1][k]=quat(pr.T@G[x])
            return X
        X=run()
        for a,b,c,goal in [(s+'Thigh',s+'Shin',s+'Foot',WS[s+'Foot'][0][k]) for s in('L_','R_')]+[('L_UpperArm','L_Forearm','L_Hand',WS['L_Hand'][0][k]+np.array(left))]:
            if c=='L_Hand':
                full=np.linalg.norm(X[b]-X[a])+np.linalg.norm(X[c]-X[b]); d=goal-X[a]; far=np.linalg.norm(d)
                if far>full*reach: goal=X[a]+d/far*full*reach                  # out of reach: the hand stays on the line to its place, the arm nearly straight
            u,v=ik(X[a],X[b],X[c],goal); want[a]=u@want[a]; want[b]=v@want[b]
        X=run(); muzzle=lambda p,g:(p,g[:,0]); p0,d0=muzzle(WS['L_WeaponHand'][0][k],rm(WS['L_WeaponHand'][1][k])); goal=p0+d0*(p0[1]-.35)/-d0[1]      # a hand's breadth over the ground: in the body
        for _ in range(3): g=want['L_Hand']@rm(S['L_Palm'][1][k])@rm(S['L_WeaponHand'][1][k]) if PAR[NAMES.index('L_WeaponHand')]==NAMES.index('L_Palm') else want['L_Hand']@rm(S['L_WeaponHand'][1][k]); want['L_Hand']=arc(g[:,0],goal-X['L_WeaponHand'])@want['L_Hand']; X=run()
        a,u_,p_=kick[near(k)]; g=yaw(1)@gt['R_WeaponHand']; d=-g[:,0]; w=unit(np.array([0,1,0])-d*d[1]); goal=X['R_Hand']+d*a+w*u_
        x1,x2=ik(X['R_UpperArm'],X['R_Forearm'],X['R_Hand'],goal); want['R_UpperArm']=x1@want['R_UpperArm']; want['R_Forearm']=x2@want['R_Forearm']; ax=np.cross(d,w); t=mat((0,0,0),(*(ax*np.sin(p_/2)),np.cos(p_/2)))[:3,:3].T; want['R_Hand']=t@want['R_Hand']; X=run()
        off.append(np.linalg.norm(X['L_Hand']-WS['L_Hand'][0][k]))
    return P,np.array(off)
# K's picks: he looks at the one he shoots; to the left not Twosome Time's arm behind the back, but "behind, left" turned on. Motion of Twosome Time, turn, chest, degrees to the left, name; every 45 degrees from ahead to the left
DIRS=((5000,0,.4,0,'ahead'),(5000,45,.4,45,'ahead, left'),(5020,-90,.2,90,'to the left'),(5020,-45,.4,135,'behind, left'),(5020,0,.4,180,'behind'),(5010,-45,.4,-135,'behind, right'),(5010,0,.4,-90,'to the right'),(5010,45,.4,-45,'ahead, right'))
# Capcom's beat (300/5000 to 5030, speed 1.5): the left gun at 3 of 30, the right one at 8, 13 and 18, so 2, 5.3, 8.7 and 12 of 20
def twosome(S,shots=SHOTS):
    """the eight motions, S: the stomp's shot from its second frame on"""
    n=len(S['root'][0]); return [compose(S,local(ids[i],np.full(n,4.)),turn=t,chest=c,gaze=g,shots=shots) for i,t,c,g,_ in DIRS]
if __name__=='__main__':
    from PIL import ImageDraw
    pc=motlist(sys.argv[1])[2]; at=np.arange(1.,26); S0=local(pc[2],at)
    EM=mesh(R+'character/enemy/em0000/em0000.mesh.1808282334'); e=motlist(R+'animation/enemy/em0000/motlist/em0000_damage.motlist.85')[2][601]; W=world(e.bones,local(e,np.zeros(1))); v=skin(EM,W,0)
    c=(W['Chest'][0][0]+W['Stomach'][0][0])/2; h=W['Hip'][0][0]; a=np.arctan2((c-h)[2],(c-h)[0]); C,s=np.cos(a),np.sin(a); v=(v-[c[0],0,c[2]])@np.array([[C,0,s],[0,1,0],[-s,0,C]]).T+[-.102,0,.347]
    g=30; ground=[(v,EM['tri'],np.tile([112.,100,92],(len(v),1)),np.zeros(len(v),int)),(np.array([[-g,-.004,-g],[g,-.004,-g],[g,-.004,g],[-g,-.004,g]],float),np.array([[0,2,1],[0,3,2]]),np.tile([150.,150,155],(4,1)),np.zeros(4,int))]
    S=330; VIEW['game']=(207,20); VIEW['three']=(32,12); im=Image.new('RGB',(S*8,S*2))
    for q,((P,o),D) in enumerate(zip(twosome(S0),DIRS)):
        W=world(BONES,P); print(D[-1],'left hand off by',o.round(2),'right barrel',[tuple(np.round(-rm(x)[:,0],2)) for x in W['R_WeaponHand'][1][[0,6,7,9,12]]])
        b=bodies(P,{(6,'R_')})[6]+ground
        for r,vw in enumerate(('three','game')): im.paste(Image.fromarray(draw(b,vw,S,span=2.6,mid=.95)[0]),(q*S,r*S))
        ImageDraw.Draw(im).text((q*S+8,6),D[-1],fill=(255,255,255))
    im.save(sys.argv[2])
