"""How far the script may turn the right arm of the Twosome Stomp up and down before gun, hand or forearm touches his head, and his left arm (UPS, DOWN in src/moves.lua).   usage: python3 tools/arm_limits.py <pl0100_pc_moves.motlist.85>   (needs what tools/dante.py needs)"""
import sys
from dante import *
from scipy.spatial import cKDTree
B=motlist(sys.argv[1])[2]; own=BODY['bi'][np.arange(len(BODY['bi'])),BODY['bw'].argmax(1)]; nm=np.array(BODY['names'])[own]
arm=np.array([x.startswith('R_') and any(a in x for a in('Forearm','Hand','Palm','Finger','Thumb','Index','F1','F2','F3')) for x in nm]); near=np.array([x.startswith('R_') and any(a in x for a in('Shoulder','UpperArm','Triceps')) for x in nm]); coat=np.array([x.startswith('Coat') for x in nm])
def turned(P,yaw,side,up):
    W=world(BONES,P); a,c,w=np.radians(side)/2,-np.radians(up)/2,np.radians(yaw+side); R_=rm([np.cos(w)*np.sin(c),0,-np.sin(w)*np.sin(c),np.cos(c)])@rm([0,np.sin(a),0,np.cos(a)])
    Q={k:(v[0].copy(),v[1].copy()) for k,v in P.items()}; Q['R_UpperArm'][1][0]=quat(rm(W['R_Shoulder'][1][0]).T@R_@rm(W['R_UpperArm'][1][0])); return Q
def gap(P):
    W=world(BONES,P); v=skin(BODY,W,0); A=mat(W['R_WeaponHand'][0][0],W['R_WeaponHand'][1][0]); g=(np.c_[GUN['R_']['pos'],np.ones(len(GUN['R_']['pos']))]@A)[:,:3]; L=mat(W['L_WeaponHand'][0][0],W['L_WeaponHand'][1][0]); l=(np.c_[GUN['L_']['pos'],np.ones(len(GUN['L_']['pos']))]@L)[:,:3]
    m=np.concatenate([v[arm],g]); left=np.array([x.startswith('L_') and any(a in x for a in('UpperArm','Forearm','Hand')) for x in nm])
    return [cKDTree(x).query(m)[0].min()*100 for x in(np.concatenate([skin(HEAD,W,0),skin(HAIR,W,0)[::4]]),np.concatenate([v[left],l]))]
if __name__=='__main__':
    U=range(-45,71,5)
    for k in range(8):
        P=local(B[10+k],np.array([4.])); t=np.array([np.min([gap(turned(P,45*k,s,u)) for s in(-22,0,22)],0) for u in U]); print('%3d'%(45*k),'cm to the head    ',' '.join('%d:%.0f'%(u,x) for u,x in zip(U,t[:,0]))); print('    cm to the left arm',' '.join('%d:%.0f'%(u,x) for u,x in zip(U,t[:,1])))
