"""Letzter Schritt vor dem Hochladen: packt das Archiv neu, damit die IPA klein bleibt.
Texte: Blöcke aus rund 700 kB, gemeinsam mit xz gepackt. Spalte 12/13 im Register sind Anfang und Länge des Blocks, Spalte 17 der Platz darin.
Bilder: Paket 0 liegt in der IPA und hat die Vorschaubilder der bekanntesten Seiten. Alles andere kommt in Teilen unter 88 MB nach, Bekanntes zuerst.
Aufruf: packen.py Wissen neu"""
import json,lzma,os,sys,zlib
from multiprocessing import Pool
W,N=sys.argv[1]+'/',sys.argv[2]+'/';os.makedirs(N,exist_ok=True)
VORN,TEIL=135_000_000,88_000_000
def packe(d): return lzma.compress(d,format=lzma.FORMAT_XZ,check=lzma.CHECK_CRC32,filters=[{'id':lzma.FILTER_LZMA2,'preset':6,'dict_size':1<<20}])
if __name__=='__main__':
    R=[z.split('\t') for z in open(W+'register.tsv',encoding='utf8').read().split('\n') if z]
    T=open(W+'texte.bin','rb')
    def art(f): T.seek(int(f[11]));return json.loads(zlib.decompress(T.read(int(f[12])),-15))
    folge=sorted(range(len(R)),key=lambda i:-int(R[i][9] or 0))
    # Welche Bilder gehören zu welcher Seite
    B=[[tuple(b[:3]) for b in art(f)['b']] for f in R];kopf=[(tuple(map(int,f[13:16])) if f[13] else None) for f in R]
    ort={};ein={}
    aus=open(N+'bilder-0.bin','wb');nr=0
    def lies(k):
        f=ein.get(k[0]) or ein.setdefault(k[0],open(W+f'bilder-{k[0]}.bin','rb'));f.seek(k[1]);return f.read(k[2])
    def lege(k): ort[k]=(nr,aus.tell(),k[2]);aus.write(lies(k))
    vorn=0
    for i in folge:
        k=kopf[i]
        if k and k not in ort:
            if aus.tell()+k[2]>VORN: break
            lege(k);vorn+=1
    print('Vorschaubilder in der IPA',vorn,flush=True)
    nr=1;aus.close();aus=open(N+'bilder-1.bin','wb')
    for i in folge:
        for k in ([kopf[i]] if kopf[i] else [])+B[i]:
            if k in ort: continue
            if aus.tell()+k[2]>TEIL: nr+=1;aus.close();aus=open(N+f'bilder-{nr}.bin','wb')
            lege(k)
    aus.close();print('Pakete',nr+1,flush=True)
    def bloecke():
        l=[];g=0
        for i,f in enumerate(R):
            a=art(f)
            for b in a['b']: b[:3]=ort[tuple(b[:3])]
            if kopf[i]: f[13:16]=map(str,ort[kopf[i]])
            d=json.dumps(a,ensure_ascii=False,separators=(',',':')).encode();assert b'\n' not in d
            if g+len(d)>700_000 and l: yield l;l=[];g=0
            l.append((i,d));g+=len(d)
        if l: yield l
    wer=[]
    def daten():
        for l in bloecke(): wer.append([i for i,_ in l]);yield b'\n'.join(d for _,d in l)
    with Pool(2) as p,open(N+'texte.bin','wb') as z:
        for n,x in enumerate(p.imap(packe,daten(),chunksize=2)):
            for platz,i in enumerate(wer[n]): R[i][11:13]=[str(z.tell()),str(len(x))];R[i][16:]=[str(platz)]
            z.write(x)
        print('Texte',z.tell(),flush=True)
    open(N+'register.tsv','w',encoding='utf8').write('\n'.join('\t'.join(f) for f in R))
    b=json.load(open(W+'beiwerk.json'));b['pakete']=nr+1;json.dump(b,open(N+'beiwerk.json','w'),ensure_ascii=False,separators=(',',':'))
    print('fertig',flush=True)
