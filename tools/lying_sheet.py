"""The stomp on every demon that can lie, as pictures: Dante in the pose of the shot, the boot over the middle between chest and stomach.   usage: python3 tools/lying_sheet.py <pl0100_pc_moves.motlist.85> <out.png>
Needs what tools/dante.py needs, and the kit's outem.tar and outemm.tar unpacked in $KIT/sh."""
import sys,os
from dante import *
from PIL import ImageDraw
pc=motlist(sys.argv[1])[2]
S0=local(pc[2],np.array([5.])); DB=bodies(S0,{(0,'L_')})[0]; SOLE=np.array([-.102,0,.347])
A=KIT+'/sh/outem/natives/x64/animation/enemy/'
def path(e):
    for r in (KIT+'/sh/outemm/natives/x64/',R):
        p=r+f'character/enemy/em{e}/em{e}.mesh.1808282334'
        if os.path.exists(p): return p
L=[('Hell Caina','0000','0000_damage','0000'),('Antenora','0001','0001_damage','0001'),('Judecca','0002','0002_damage2','0002'),('Empusa','0100','0100_damage','0100'),('Scudo','0600','0600_damage','0600'),('Proto Angelo','0601','0600_damage','0600'),('Nobody','0500','0500_damage','0500'),('Riot','0200','0200_damage','0200'),('Chaos','0201','0200_damage','0200'),('Fury','0202','0202_damage','0202'),('Baphomet','0300','0300_damage','0300'),('Lusachia','0301','0301_damage','0301'),('Pyrobat','0800','0800_damage','0800'),('Hellbat','0801','0800_damage','0800')]
S=300; cells=[]
VIEW['side']=(-90,4)
for nm,e,f,m in L:
    me=mesh(path(e)); ids_=motlist(A+f'em{m}/motlist/em{f}.motlist.85')[2]; have=[i for i in (601,501) if ids_.get(i)]
    print(nm,'has',have,'all',[i for i in sorted(ids_) if ids_[i] and i>=200][:30])
    any_=[i for i in ids_ if ids_[i]][0]
    for i in have:
        W=world(ids_[any_].bones,local(ids_[i],np.zeros(1))); v=skin(me,W,0); n=lambda *a: next(W[x][0][0] for x in a if x in W)
        c,s,h=n('Chest','Chest1','Chest2'),n('Stomach','Stomach2','Waist','Hip'),n('Hip','Waist','Stomach2'); p=(c+s)/2
        # Dante looks along +z, the body lies across his way: turn it so that its axis is x
        a=np.arctan2((c-h)[2],(c-h)[0]); C,s_=np.cos(a),np.sin(a); Ry=np.array([[C,0,s_],[0,1,0],[-s_,0,C]]); u=(v-[p[0],0,p[2]])@Ry.T+[SOLE[0],0,SOLE[2]]
        col=np.tile([112.,100,92],(len(u),1)); bone=(u,me['tri'],col,np.zeros(len(u),int))
        fl=(np.array([[-4,0,-4],[4,0,-4],[4,0,4],[-4,0,4]])-[0,.004,0],np.array([[0,2,1],[0,3,2]]),np.tile([150.,150,155],(4,1)),np.zeros(4,int))
        im=Image.new('RGB',(S*2,S))
        for q,vw in enumerate(('front','side')): im.paste(Image.fromarray(draw(DB+[bone,fl],vw,S,span=2.9,mid=.9)[0]),(q*S,0))
        ImageDraw.Draw(im).text((6,4),nm+(' face up' if i==601 else ' face down'),fill=(130,0,0)); cells.append(im)
N=4; rows=(len(cells)+N-1)//N; o=Image.new('RGB',(S*2*N,S*rows),(225,)*3)
for k,im in enumerate(cells): o.paste(im,((k%N)*S*2,(k//N)*S))
o.save(sys.argv[2]); print(o.size)
