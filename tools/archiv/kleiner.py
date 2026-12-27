"""Packt die Archivbilder von WebP nach AVIF um, etwa ein Drittel kleiner bei gleichem Eindruck: kleiner.py <Wissen> <neu>
Schritt 1 läuft je Paket und ist fortsetzbar, Schritt 2 schreibt Texte und Register mit den neuen Stellen."""
import io,json,os,pickle,sys,zlib
from multiprocessing import Pool
from PIL import Image
W,N=sys.argv[1]+'/',sys.argv[2]+'/'
reg=lambda:[z.rstrip('\n').split('\t') for z in open(W+'register.tsv',encoding='utf8')]
def orte():
    o={}
    T=open(W+'texte.bin','rb')
    for f in reg():
        T.seek(int(f[11]));a=json.loads(zlib.decompress(T.read(int(f[12])),-15))
        for b in a['b']: o.setdefault(b[0],set()).add((b[1],b[2]))
        if f[13]: o.setdefault(int(f[13]),set()).add((int(f[14]),int(f[15])))
    return o
def klein(d):
    try:
        im=Image.open(io.BytesIO(d));im=im.convert('RGBA' if im.mode in('RGBA','LA','P') else 'RGB')
        x=io.BytesIO();im.save(x,'AVIF',quality=47,speed=6,max_threads=1);x=x.getvalue()
        return x if len(x)<len(d)*.95 else d
    except Exception: return d
if __name__=='__main__':
    O=orte();print({k:len(v) for k,v in O.items()},flush=True)
    with Pool(2) as p:
        for n in sorted(O):
            if os.path.exists(N+f'karte-{n}.pkl'): continue
            f=open(W+f'bilder-{n}.bin','rb');l=sorted(O[n])
            def lies():
                for a,g in l: f.seek(a);yield f.read(g)
            k={};alt=0
            with open(N+f'bilder-{n}.bin','wb') as z:
                for (a,g),d in zip(l,p.imap(klein,lies(),chunksize=32)): k[(a,g)]=(z.tell(),len(d));z.write(d);alt+=g
                print(n,len(l),alt,z.tell(),flush=True)
            pickle.dump(k,open(N+f'karte-{n}.pkl','wb'))
    K={n:pickle.load(open(N+f'karte-{n}.pkl','rb')) for n in O}
    T=open(W+'texte.bin','rb');Z=open(N+'texte.bin','wb');aus=[]
    for f in reg():
        T.seek(int(f[11]));a=json.loads(zlib.decompress(T.read(int(f[12])),-15))
        for b in a['b']: b[1:3]=K[b[0]][(b[1],b[2])]
        if f[13]: f[14],f[15]=map(str,K[int(f[13])][(int(f[14]),int(f[15]))])
        c=zlib.compressobj(9,zlib.DEFLATED,-15,9);d=c.compress(json.dumps(a,ensure_ascii=False,separators=(',',':')).encode())+c.flush()
        f[11],f[12]=str(Z.tell()),str(len(d));Z.write(d);aus.append('\t'.join(f))
    Z.close();open(N+'register.tsv','w',encoding='utf8').write('\n'.join(aus));print('fertig',flush=True)
