import sys, numpy as np
from PIL import Image, ImageDraw
def load(path):
    V=[];F=[];G=[];g=-1
    for ln in open(path):
        if ln.startswith('v '): V.append([float(x) for x in ln.split()[1:4]])
        elif ln.startswith('o ') or ln.startswith('g '): g+=1
        elif ln.startswith('f '):
            ix=[int(t.split('/')[0])-1 for t in ln.split()[1:]]
            for k in range(1,len(ix)-1): F.append([ix[0],ix[k],ix[k+1]]); G.append(g)
    return np.array(V),np.array(F),np.array(G)
def render(V,F,G,yaw,size=(520,700),pitch=0.0):
    cy,sy=np.cos(yaw),np.sin(yaw)
    R=np.array([[cy,0,-sy],[0,1,0],[sy,0,cy]])
    P=V@R.T
    c=(V.max(0)+V.min(0))/2; P=(V-c)@R.T
    s=min(size[0]/ (np.ptp(V[:,0])*1.25+1), size[1]/(np.ptp(V[:,1])*1.1))
    X=size[0]/2+P[:,0]*s; Y=size[1]/2-P[:,1]*s
    tri=P[F]; n=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]); n/= (np.linalg.norm(n,axis=1,keepdims=True)+1e-9)
    z=tri[:,:,2].mean(1); order=np.argsort(z)
    L=np.array([0.3,0.5,0.8]); L/=np.linalg.norm(L)
    im=Image.new('RGB',size,(228,226,220)); d=ImageDraw.Draw(im)
    cols=[(150,150,160),(160,150,150),(150,160,150),(160,160,140),(140,160,160)]
    for i in order:
        a,b,cc=F[i]; lam=n[i]@L; front=n[i][2]>0
        sh=0.35+0.65*abs(lam) if front else 0.25+0.2*abs(lam)
        col=tuple(int(v*sh) for v in cols[G[i]%5])
        d.polygon([(X[a],Y[a]),(X[b],Y[b]),(X[cc],Y[cc])],fill=col)
    return im
if __name__=='__main__':
    V,F,G=load(sys.argv[1]); print(V.min(0),V.max(0),len(F))
    ims=[render(V,F,G,np.radians(a)) for a in (0,45,90,180)]
    W=sum(i.size[0] for i in ims); out=Image.new('RGB',(W,ims[0].size[1]))
    x=0
    for i in ims: out.paste(i,(x,0)); x+=i.size[0]
    out.save(sys.argv[2])
