import json,re,os,zipfile,shutil,io,sys,struct,zlib
from pxr import Usd,UsdShade,UsdGeom,Sdf
from PIL import Image
import numpy as np
A=json.load(open('auswahl.json'));O={}
WEG={'06':['Object_34','Object_16'],'22':['Object_30','Object_21'],'14':['Plane'],'29':['lights_position_front_and_back_glows_Material_005_0','lights_brakes_glows_Material_005_0','lights_position_back_glows_Material_005_0','lights_reverse_glows_Material_005_0'],'45':['Object_0']}
for a in A:
    i=a['id']
    if i=='04': continue
    T='/tmp/usd/'+i;shutil.rmtree('/tmp/usd',ignore_errors=True);os.makedirs(T);z=zipfile.ZipFile(f'roh/{i}.usdz');N=z.namelist();z.extractall(T)
    s=Usd.Stage.Open(f'{T}/{N[0]}');D={};X=UsdGeom.XformCache()
    for p in s.Traverse():
        if not p.IsA(UsdGeom.Mesh): continue
        if p.GetName() in WEG.get(i,[]): p.SetActive(False);continue
        if int(i)>30: continue
        m=UsdGeom.Mesh(p);P=np.array(m.GetPointsAttr().Get() or []);I=np.array(m.GetFaceVertexIndicesAttr().Get() or []);c=np.array(m.GetFaceVertexCountsAttr().Get() or [])
        if len(P)==0 or not (c==3).all(): continue
        M=np.array(X.GetLocalToWorldTransform(p))[:3,:3];P=P@M;t=P[I].reshape(-1,3,3);f=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1).sum()
        R=p.GetRelationship('material:binding').GetTargets();n=R[0].name if R else '?';d='tex'
        if R:
            for q in Usd.PrimRange(s.GetPrimAtPath(R[0])):
                if q.IsA(UsdShade.Shader) and UsdShade.Shader(q).GetIdAttr().Get()=='UsdPreviewSurface':
                    h=UsdShade.Shader(q);x=h.GetInput('diffuseColor');o=h.GetInput('opacity')
                    d='tex' if x and x.HasConnectedSource() else 'glas' if o and (o.HasConnectedSource() or (o.Get() or 1)<.95) else [round(v,2) for v in (x.Get() if x and x.Get() else (0,0,0))]
        e=D.setdefault(n,[0,d,[]]);e[0]+=f;e[2].append(p.GetName())
    lack=[];w=''
    if D:
        g=sum(e[0] for e in D.values());K=sorted(D.items(),key=lambda k:-k[1][0])
        G=[k for k in K if i not in ('03','06','07','11','14','18','22','24') and 'lack' not in k[0].lower().replace('_paint','')[:99].replace('black','lack') and re.search(r'car_?paint|paint|lack|carros|coloured',k[0],re.I) and not re.search('trim|calip|plastic|interior',k[0],re.I) and k[1][1]!='glas' and k[1][0]/g>.06]
        if not G and i not in ('03','06','07','11','14','18','22','24'): G=[k for k in K if isinstance(k[1][1],list) and k[1][0]/g>.1 and (max(k[1][1])-min(k[1][1])>.25)][:1]
        for k in G[:1]: lack+=k[1][2]
        w=[(k[0][:22],round(k[1][0]/g*100),k[1][1]) for k in (G or K[:3])]
    s.GetRootLayer().Save()
    B=[]
    for n in N:
        q=f'{T}/{n}'
        if re.search(r'\.(png|jpe?g)$',n,re.I):
            im=Image.open(q)
            if max(im.size)>1024: im.thumbnail((1024,1024),Image.LANCZOS)
            im.save(q,**({'quality':85} if n.lower().endswith('g') and 'jp' in n.lower()[-4:] else {}))
        B.append(n)
    f=f'fertig/m{i}.usdz'
    with open(f,'wb') as o:
        C=b''
        for n in B:
            d=open(f'{T}/{n}','rb').read();k=n.encode();ab=o.tell();pad=(-(ab+30+len(k)+4))%64;ex=struct.pack('<HH',0x1986,pad)+b'\0'*pad;crc=zlib.crc32(d)
            o.write(struct.pack('<4sHHHHHIIIHH',b'PK\3\4',20,0,0,0,33,crc,len(d),len(d),len(k),len(ex))+k+ex+d)
            C+=struct.pack('<4sHHHHHHIIIHHHHHII',b'PK\1\2',20,20,0,0,0,33,crc,len(d),len(d),len(k),0,0,0,0,0,ab)+k
        ab=o.tell();o.write(C+struct.pack('<4sHHHHIIH',b'PK\5\6',0,0,len(B),len(B),len(C),ab,0))
    assert Usd.Stage.Open(f)
    O['m'+i]=dict(titel=a['name'],seite=a['titel'],urheber=a['urheber'],lizenz=a['lizenz'],quelle='https://sketchfab.com/3d-models/'+a['uid'],lack=lack if int(i)<31 else [])
    print(i,a['titel'],round(os.path.getsize(f)/1e6,1),len(lack),w,flush=True)
json.dump(O,open('herkunft.json','w'),ensure_ascii=False,indent=1)
