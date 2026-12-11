import sys, numpy as np
def load(path):
    V=[];F=[]
    for l in open(path):
        if l.startswith('v '): V.append([float(x) for x in l.split()[1:4]])
        elif l.startswith('f '): F.append([int(t.split('/')[0])-1 for t in l.split()[1:4]])
    return np.array(V),np.array(F)
def check(V,F):
    e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]])
    # arêtes orientées : une arête manifold apparaît une fois dans chaque sens
    key=e[:,0]*10_000_000+e[:,1]
    rkey=e[:,1]*10_000_000+e[:,0]
    s=set(key.tolist())
    boundary=sum(1 for k in rkey.tolist() if k not in s)
    und=np.sort(e,axis=1); u,c=np.unique(und[:,0]*10_000_000+und[:,1],return_counts=True)
    nonman=(c>2).sum()
    # sens incohérent : même arête orientée deux fois dans le même sens
    ku,kc=np.unique(key,return_counts=True)
    dup=(kc>1).sum()
    vol=np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])).sum()/6
    return boundary,nonman,dup,vol
for p in sys.argv[1:]:
    V,F=load(p); b,n,d,vol=check(V,F)
    print("%-28s tri %6d  bords ouverts %5d  non-manifold %4d  arêtes mal orientées %5d  volume %.3f"%(p.split('/')[-1],len(F),b,n,d,vol))
