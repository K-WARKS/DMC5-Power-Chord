"""Wild Stomp on DMC5's Dante over a lying Hell Caina: python3 dante_film.py <out.mp4> [stills.png]. The way the body flies is made up for the film."""
import sys,subprocess; from dante import *
EM=mesh(R+'character/enemy/em0000/em0000.mesh.1808282334'); eids=motlist(R+'animation/enemy/em0000/motlist/em0000_damage.motlist.85')[2]; EB=eids[601].bones
seq=[(0,0,0,10),(8,33,0,20)]; gaps=[16,16,12]+[9]*8; seq+= [(8,34,21,21+g-1) for g in gaps]+[(8,39,45,105)]
F=frames3(seq,6); n=len(F); t0=11; t1=t0+21; shots=[]; t=t1
for g in gaps: shots.append(t+3); t+=g
tk=t; hit=tk+17; print('frames',n,'shots',shots,'kick begins',tk,'hits',hit,'firing for %.2f s'%((tk-t1)/60))
own=BODY['bi'][np.arange(len(BODY['bi'])),BODY['bw'].argmax(1)]; boot=np.array([x in('R_Foot','R_Toe','R_Foot_twist') for x in BODY['names']])[own]
YAW=np.radians(-108); C,S_=np.cos(YAW),np.sin(YAW); RY=np.array([[C,0,S_],[0,1,0],[-S_,0,C]])
# where the sole stands
P,_=retarget(F[t1+5:t1+6]); W=world(BONES,P); sole=skin(BODY,W,0)[boot]; ctr=sole[sole[:,1]<sole[:,1].min()+.03].mean(0); print('sole',ctr)
def lying(i,f):
    W=world(EB,local(eids[i],np.array([float(f)]))); v=skin(EM,W,0); r=np.array([W['Hip'][0][0][0]*0,0,0]); return v,W
v0,W0=lying(601,0); ch=(W0['Chest'][0][0]+W0['Stomach'][0][0])/2; off=lambda v:(v-[ch[0],0,ch[2]])@RY.T+[ctr[0],0,ctr[2]]
u=off(v0); near=np.hypot(u[:,0]-ctr[0],u[:,2]-ctr[2])<.07; top=np.percentile(u[near,1],85); print('body surface',top,'sole',ctr[1]); LIFT=top-.015-ctr[1]
def feet(k,s,g):
    if s=='R_':
        w=np.clip((k-t0-8)/8,0,1)*np.clip((tk+8-k)/8,0,1); return g+[0,LIFT*w,0]
    return g
P,_=retarget(F,feet); shot={(x+d,'L_') for x in shots for d in(0,1)}; B=bodies(P,shot)
# the demon: reacts to each shot with its own motion for it, flies off with its own for that (its path: ours, for the film)
h601=W0['Hip'][0][0]; h603=world(EB,local(eids[603],np.array([0.])))['Hip'][0][0]; W603=[lying(603,f)[0]+[h601[0]-h603[0],0,h601[2]-h603[2]] for f in range(0,30)]; col=np.tile([112.,100,92],(len(EM['pos']),1)); part=np.zeros(len(col),int)
d=np.array([.35,0,1.]); d/=np.linalg.norm(d); y1=np.arctan2(-d[0],-d[2]); hip0=off(h601[None])[0]; La=local(eids[603],np.array([4.])); 
def flying(a):
    Lb=local(eids[204],np.array([float(10+a)])); w=np.array([min((a+1)/10,1)]); L={k_:(La[k_][0]*(1-w)+Lb[k_][0]*w,slerp(La[k_][1],Lb[k_][1],w)) for k_ in La}
    W=world(EB,L); v=skin(EM,W,0); h=W['Hip'][0][0]; dy=(y1-YAW+np.pi)%(2*np.pi)-np.pi; y=YAW+dy*w[0]; M_=np.array([[np.cos(y),0,np.sin(y)],[0,1,0],[-np.sin(y),0,np.cos(y)]]); t=a/60.
    return (v-h)@M_.T+[hip0[0],0,hip0[2]]+d*15*t+[0,hip0[1]+.6*min(t*7,1)+1.2*t-3*t*t,0]
from bisect import bisect_right
for k in range(n):
    if k<hit:
        j=bisect_right(shots,k)-1
        if j<0: v=u
        else:
            a=k-shots[j]; v=off(W603[min(a,29)]); 
            if j>0 and a<3:                        # out of the last reaction
                o=off(W603[min(shots[j]-shots[j-1]+a,29)]); v=o+(v-o)*(a+1)/4
            elif a<2 and j==0: v=u+(v-u)*(a+1)/3
    else:
        v=flying(k-hit)
    B[k].append((v,EM['tri'],col,part))
g=30; fl_=np.array([[-g,0,-g],[g,0,-g],[g,0,g],[-g,0,g]]); 
for b in B: b.append((fl_-[0,.004,0],np.array([[0,2,1],[0,3,2]]),np.tile([150.,150,155],(4,1)),np.zeros(4,int)))
VIEW['side']=(-90,6); VIEW['game']=(207,20); VIEW['near']=(42,12)
if __name__=='__main__':
    S=480; im=[]
    for k,b in enumerate(B):
        o=Image.new('RGB',(S*3,S))
        for q,(v,sp,md) in enumerate((('game',3.6,.9),('side',3.4,.95),('near',2.7,.85))): o.paste(Image.fromarray(draw(b,v,S,span=sp,mid=md)[0]),(q*S,0))
        im.append(o)
    pk=[t0+10,t1+4,shots[4],tk+8,hit,hit+5,hit+14,n-4]; s=Image.new('RGB',(S*3,S*len(pk)//2))
    s=Image.new('RGB',(int(S*3*.62)*2,int(S*.62)*4))
    for q,k in enumerate(pk): s.paste(im[k].resize((int(S*3*.62),int(S*.62))),((q%2)*int(S*3*.62),(q//2)*int(S*.62)))
    len(sys.argv)>2 and s.save(sys.argv[2])
    f=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','rgb24','-s','%dx%d'%(S*3,S),'-r','60','-i','-','-c:v','libx264','-pix_fmt','yuv420p','-crf','18','-movflags','+faststart',sys.argv[1]],stdin=subprocess.PIPE)
    from PIL import ImageDraw
    for lab,rep in(('full speed',1),('full speed',1),('a third of the speed',3)):
        for o in im+[im[-1]]*(25//rep):
            x=o.copy(); ImageDraw.Draw(x).text((8,6),lab,fill=(120,0,0)); y=x.tobytes()
            for _ in range(rep): f.stdin.write(y)
    f.stdin.close(); f.wait()
