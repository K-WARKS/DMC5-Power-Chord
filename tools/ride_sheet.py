"""Free Ride's stance on every demon that lies flat enough to think of, as pictures, and how the body rises under him: python3 tools/ride_sheet.py <out.png>
Dante in the pose of the ride (DMC3 0-11, frame 200). The body lies along his way, head ahead; it may shift by up to 40 cm along itself to where both boots find it level. hump: the highest point within 25 cm of its middle between and round his boots
python3 tools/ride_sheet.py <out.png> <name>/<601 or 501>:<shift>[:<rise of all of him>] ...   the same for places of one's own: the shift along the body in metres (more = he stands nearer to its feet)"""
import sys,os; from dante import *
from PIL import ImageDraw
A=KIT+'/sh/outem/natives/x64/animation/enemy/'
def path(e): return next(p for p in (r+f'character/enemy/em{e}/em{e}.mesh.1808282334' for r in (KIT+'/sh/outemm/natives/x64/',R)) if os.path.exists(p))
L=[('Hell Caina','0000','0000_damage','0000'),('Antenora','0001','0001_damage','0001'),('Judecca','0002','0002_damage2','0002'),('Empusa','0100','0100_damage','0100'),('Red Empusa','0102','0100_damage','0100'),('Scudo','0600','0600_damage','0600'),('Proto Angelo','0601','0600_damage','0600'),('Nobody','0500','0500_damage','0500'),('Riot','0200','0200_damage','0200'),('Chaos','0201','0200_damage','0200'),('Fury','0202','0202_damage','0202'),('Baphomet','0300','0300_damage','0300')]
F=frames3([(0,11,200,200)],0); P0,_=retarget(F); own=BODY['bi'][np.arange(len(BODY['bi'])),BODY['bw'].argmax(1)]; W=world(BONES,P0); v0=skin(BODY,W,0); SP={}
for s in('R_','L_'):
    q=v0[np.array([x in(s+'Foot',s+'Toe',s+'Foot_twist') for x in BODY['names']])[own]]; m=q[:,1].min(); SP[s]=(q[q[:,1]<m+.03].mean(0)*[1,0,1],m)
OWN={}
for x in sys.argv[2:]: k,*v=x.split(':'); OWN.setdefault(k,[]).append([float(y) for y in v])
S=330 if not OWN else 480; cells=[]; VIEW['side']=(-90,5); VIEW['near']=(38,14)
def picture(label,w,r,l,up):                                                # all of him goes up by this, his knees do the rest
    PP,_=retarget(F,lambda k,s,g:g+[0,(r if s=='R_' else l)-.015-SP[s][1]-up,0]); DB=[(x[0]+[0,up,0],*x[1:]) for x in bodies(PP)[0]]
    fl=(np.array([[-4,0,-4],[4,0,-4],[4,0,4],[-4,0,4]])-[0,.004,0],np.array([[0,2,1],[0,3,2]]),np.tile([150.,150,155],(4,1)),np.zeros(4,int)); im=Image.new('RGB',(S*2,S))
    for q,vw in enumerate(('side','near')): im.paste(Image.fromarray(draw(DB+[(w,me['tri'],np.tile([112.,100,92],(len(w),1)),np.zeros(len(w),int)),fl],vw,S,span=3.2,mid=.85)[0]),(q*S,0))
    ImageDraw.Draw(im).text((6,4),label,fill=(130,0,0)); cells.append(im)
for nm,e,f,m in L:
    me=mesh(path(e)); ids_=motlist(A+f'em{m}/motlist/em{f}.motlist.85')[2]
    for i in (601,501):
        if not ids_.get(i): continue
        W=world(ids_[i].bones or ids_[[k for k in ids_ if ids_[k]][0]].bones,local(ids_[i],np.zeros(1))); v=skin(me,W,0); n=lambda *a: next(W[x][0][0] for x in a if x in W)
        c,h=n('Chest','Chest1','Chest2'),n('Hip','Waist','Stomach2'); a=np.arctan2((c-h)[0],(c-h)[2]); C,s_=np.cos(-a),np.sin(-a); u=(v-[h[0],0,h[2]])@np.array([[C,0,s_],[0,1,0],[-s_,0,C]]).T+[0,0,.25]
        def top(w,p): d=np.hypot(w[:,0]-p[0],w[:,2]-p[2])<.08; return np.percentile(w[d,1],90) if d.any() else 0.
        print('%s/%d  hip %.2f chest %.2f neck %.2f head %.2f along it, his boots at %.2f and %.2f'%((nm,i)+tuple(((W[q][0][0]-[h[0],0,h[2]])@np.array([[C,0,s_],[0,1,0],[-s_,0,C]]).T)[2]+.25 for q in('Hip','Chest' if 'Chest' in W else 'Chest1','Neck','Head'))+(SP['L_'][0][2],SP['R_'][0][2]))) if OWN and '%s/%d'%(nm,i) in OWN else None
        for sh,*rise in OWN.get('%s/%d'%(nm,i),[]):
            w=u+[0,0,sh]; r,l=top(w,SP['R_'][0]),top(w,SP['L_'][0]); up=rise[0] if rise else max(0,min(r,l)-.27); print('   shift %+.2f right %.2f left %.2f, all of him %.2f up'%(sh,r,l,up)); picture('%s %d %+.2f'%(nm,i,sh),w,r,l,up)
        if OWN: continue
        best=None
        for sh in np.arange(-.4,.41,.05):
            w=u+[0,0,sh]; r,l=top(w,SP['R_'][0]),top(w,SP['L_'][0]); k=(abs(w[:,0]+.06)<.25)&(w[:,2]>SP['L_'][0][2]-.2)&(w[:,2]<SP['R_'][0][2]+.2); hump=np.percentile(w[k,1],99) if k.any() else 9; cost=abs(r-l)+hump-min(r,l)+.15*abs(sh)
            if min(r,l)>.05 and (best is None or cost<best[0]): best=(cost,sh,r,l,hump)
        if not best: print(nm,i,'nowhere'); continue
        _,sh,r,l,hump=best; w=u+[0,0,sh]; print('%-13s %s  under right %.2f  left %.2f  hump %.2f  shift %+.2f  long %.1f wide %.1f'%(nm,'back ' if i==601 else 'front',r,l,hump,sh,np.ptp(w[:,2]),np.ptp(w[:,0])))
        picture(nm+(' on its back' if i==601 else ' on its front'),w,r,l,max(0,min(r,l)-.27))
N=3; rows=(len(cells)+N-1)//N; o=Image.new('RGB',(S*2*N,S*rows),(225,)*3)
for k,im in enumerate(cells): o.paste(im,((k%N)*S*2,(k//N)*S))
o.save(sys.argv[1]); print(o.size)
