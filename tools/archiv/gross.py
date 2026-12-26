"""Holt für die wichtigsten Seiten ein schärferes Titelbild von Wikimedia, langsam und eins nach dem anderen."""
import pickle,json,hashlib,urllib.parse,urllib.request,time,os,sys,io
from PIL import Image
UA='SmartlyLernapp/0.1 (private Lern-App ohne Veroeffentlichung; https://github.com/noahschaefer44-wq/Smartly-)'
_,top,eig=pickle.load(open('plan.pkl','rb'));M={}
for i in range(8):
    for m in pickle.load(open(f'teil/m{i}.pkl','rb')): M[m['t']]=m
os.makedirs('gross',exist_ok=True)
e=[t for _,t in eig];rest=sorted(set(top)-set(e));L=list(dict.fromkeys(e+rest))
warte=2.0;ok=weg=0;t0=time.time()
for t in L:
    m=M.get(t)
    if not m or not m['bi']: continue
    n=m['bi'][0][5].replace(' ','_');z='gross/'+hashlib.md5(n.encode()).hexdigest()
    if os.path.exists(z) or os.path.exists(z+'.x'): continue
    svg=n.endswith('.svg.png');n0=n[:-4] if svg else n;h=hashlib.md5(n0.encode()).hexdigest();q=urllib.parse.quote(n0)
    ext='.png' if svg else ('.jpg' if n0.lower().endswith(('.tif','.tiff')) else '')
    vor='lossy-page1-' if ext=='.jpg' else ''
    for wo in('commons','de'):
        u=f'https://upload.wikimedia.org/wikipedia/{wo}/thumb/{h[0]}/{h[:2]}/{q}/{vor}960px-{q}{ext}';fertig=False
        for v in range(6):
            time.sleep(warte)
            try:
                d=urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':UA}),timeout=30).read()
                Image.open(io.BytesIO(d));open(z,'wb').write(d);ok+=1;fertig=True;warte=max(1.5,warte*0.98);break
            except urllib.error.HTTPError as x:
                if x.code==429:
                    s=int(x.headers.get('retry-after') or 10);warte=min(12,warte*1.25);time.sleep(max(s,5));continue
                break
            except Exception as x: time.sleep(5)
        if fertig: break
    if not fertig: weg+=1; open(z+'.x','w').close()
    if (ok+weg)%50==0: print(ok,weg,round(warte,1),round(time.time()-t0),flush=True)
print('ENDE',ok,weg,flush=True)
