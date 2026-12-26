"""Fasst Modelle mit hunderten Einzelteilen je Material zu einem Netz zusammen. Lädt so vielfach schneller."""
import sys,json,os,shutil,zipfile,struct,zlib
import numpy as np
from pxr import Usd,UsdGeom,Sdf,Gf,Vt,UsdShade
W='/home/claude/wissen/Wissen/';HP='/home/claude/smartly-/Content/modelle-herkunft.json';H=json.load(open(HP))
def packe(T,B,f):
    with open(f,'wb') as o:
        C=b''
        for n in B:
            d=open(f'{T}/{n}','rb').read();k=n.encode();ab=o.tell();pad=(-(ab+30+len(k)+4))%64;ex=struct.pack('<HH',0x1986,pad)+b'\0'*pad;crc=zlib.crc32(d)
            o.write(struct.pack('<4sHHHHHIIIHH',b'PK\3\4',20,0,0,0,33,crc,len(d),len(d),len(k),len(ex))+k+ex+d)
            C+=struct.pack('<4sHHHHHHIIIHHHHHII',b'PK\1\2',20,20,0,0,0,33,crc,len(d),len(d),len(k),0,0,0,0,0,ab)+k
        ab=o.tell();o.write(C+struct.pack('<4sHHHHIIH',b'PK\5\6',0,0,len(B),len(B),len(C),ab,0))
for m in sys.argv[1:]:
    T='/tmp/v/'+m;shutil.rmtree(T,ignore_errors=True);os.makedirs(T);z=zipfile.ZipFile(W+m+'.usdz');B=z.namelist();z.extractall(T)
    s=Usd.Stage.Open(f'{T}/{B[0]}');X=UsdGeom.XformCache();G={};M=[p for p in s.Traverse() if p.IsA(UsdGeom.Mesh)];arten=set()
    for p in M:
        g=UsdGeom.Mesh(p);t=p.GetRelationship('material:binding').GetTargets();k=str(t[0]) if t else ''
        P=np.array(g.GetPointsAttr().Get() or [],dtype=float).reshape(-1,3)
        if not len(P): continue
        I=np.array(g.GetFaceVertexIndicesAttr().Get());c=np.array(g.GetFaceVertexCountsAttr().Get());assert (c==3).all()
        A=np.array(X.GetLocalToWorldTransform(p));Q=P@A[:3,:3]+A[3,:3]
        N=g.GetNormalsAttr().Get();N=np.array(N,dtype=float) if N else np.zeros((0,3));ni=g.GetNormalsInterpolation()
        a=UsdGeom.PrimvarsAPI(p);pv=next((v for v in a.GetPrimvarsWithValues() if v.GetTypeName()in(Sdf.ValueTypeNames.TexCoord2fArray,Sdf.ValueTypeNames.Float2Array)),None)
        S=np.array(pv.ComputeFlattened(),dtype=float) if pv else np.zeros((0,2));si=pv.GetInterpolation() if pv else '-'
        arten.add((ni if len(N) else '-',si,pv.GetPrimvarName() if pv else '-',g.GetOrientationAttr().Get(),bool(g.GetDoubleSidedAttr().Get())))
        flip=np.linalg.det(A[:3,:3])<0
        def ecken(V,i,b): return V[I] if i=='vertex' and len(V)==len(P) else V if len(V)==len(I) else np.zeros((len(I),b))
        E=np.hstack([Q[I],ecken(N@np.linalg.inv(A[:3,:3]).T if len(N) else N,ni,3),ecken(S,si,2)])
        if flip: E=E.reshape(-1,3,8)[:,::-1].reshape(-1,8)
        G.setdefault(k,[[],p.GetName(),pv is not None,bool(g.GetDoubleSidedAttr().Get()),pv.GetPrimvarName() if pv else 'st']);G[k][0].append(E);G[k][1]=G[k][1]
        G[k].append(p.GetName())
    lack=set(H[m].get('lack') or []);neu=[]
    for p in M: s.GetPrimAtPath(p.GetPath()).SetActive(False)
    # Weltkoordinaten: unter einen neuen Knoten ohne Verschiebung
    for n,(k,g) in enumerate(G.items()):
        E=np.vstack(g[0]);l=np.linalg.norm(E[:,3:6],axis=1,keepdims=True);E[:,3:6]/=np.where(l>0,l,1)
        U,inv=np.unique(np.round(E,5),axis=0,return_inverse=True);inv=inv.reshape(-1)
        q=UsdGeom.Mesh.Define(s,f'/netz/teil{n}');q.CreatePointsAttr(Vt.Vec3fArray.FromNumpy(U[:,:3].astype('f4')));q.CreateFaceVertexIndicesAttr(Vt.IntArray.FromNumpy(inv.astype('i4')));q.CreateFaceVertexCountsAttr(Vt.IntArray.FromNumpy(np.full(len(inv)//3,3,'i4')))
        q.CreateNormalsAttr(Vt.Vec3fArray.FromNumpy(U[:,3:6].astype('f4')));q.SetNormalsInterpolation('vertex');q.CreateSubdivisionSchemeAttr('none');q.CreateDoubleSidedAttr(g[3])
        if g[2]: UsdGeom.PrimvarsAPI(q).CreatePrimvar(g[4],Sdf.ValueTypeNames.TexCoord2fArray,'vertex').Set(Vt.Vec2fArray.FromNumpy(U[:,6:8].astype('f4')))
        if k: UsdShade.MaterialBindingAPI.Apply(q.GetPrim()).Bind(UsdShade.Material(s.GetPrimAtPath(k)))
        if lack&set(g[5:]): neu.append(f'teil{n}')
    w=s.GetDefaultPrim()
    # Der Hauptknoten muss alles enthalten
    r=s.Flatten();r2=Usd.Stage.CreateNew(f'{T}/neu.usdc');up=UsdGeom.GetStageUpAxis(s);mp=UsdGeom.GetStageMetersPerUnit(s)
    UsdGeom.SetStageUpAxis(r2,up);UsdGeom.SetStageMetersPerUnit(r2,mp);x=UsdGeom.Xform.Define(r2,'/wurzel');r2.SetDefaultPrim(x.GetPrim())
    ml={};L=r2.GetRootLayer()
    pm=Sdf.CreatePrimInLayer(L,'/wurzel/mat');pm.specifier=Sdf.SpecifierDef;pm.typeName='Scope'
    for j,k in enumerate(G):
        if k: ml[k]=f'/wurzel/mat/m{j}';Sdf.CopySpec(r,k,L,ml[k])
    for n,k in enumerate(G):
        Sdf.CopySpec(r,f'/netz/teil{n}',L,f'/wurzel/teil{n}')
        if k: UsdShade.MaterialBindingAPI(r2.GetPrimAtPath(f'/wurzel/teil{n}')).Bind(UsdShade.Material(r2.GetPrimAtPath(ml[k])))
    # Texturpfade relativ lassen
    for p in r2.Traverse():
        for a in p.GetAttributes():
            v=a.Get()
            if isinstance(v,Sdf.AssetPath) and v.path:
                pf=v.path.replace(T+'/','');pf=pf[2:] if pf.startswith('./') else pf;a.Set(Sdf.AssetPath(pf));assert os.path.exists(T+'/'+pf),pf
    r2.GetRootLayer().Save();f=W+m+'.usdz';vor=os.path.getsize(f)
    packe(T,['neu.usdc']+B[1:],f);t=Usd.Stage.Open(f);c=UsdGeom.BBoxCache(0,['default','render'])
    H[m]['lack']=neu;print(m,len(M),'->',len(G),round(vor/1e6,1),round(os.path.getsize(f)/1e6,1),neu,arten,[round(v,1) for v in c.ComputeWorldBound(t.GetPseudoRoot()).ComputeAlignedRange().GetSize()])
json.dump(H,open(HP,'w'),ensure_ascii=False,indent=1)
