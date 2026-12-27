"""Schreibt die Wikipedia-Titel aller Filme, Serien und Spiele aus Archiv und Katalogen: poster_titel.py <Wissen-Ordner> > poster_titel.json"""
import json,sys,zlib
W=sys.argv[1]; b=json.load(open(W+'/beiwerk.json')); art={}
for r in b['rubriken']:
    a={('kunst','Filme'):'film',('kunst','Serien'):'serie',('videospiele','Spiele'):'spiel',('videospiele','Reihen und Figuren'):'spiel'}.get((r['bereich'],r['titel']))
    if a: art[r['id']]=a
T=open(W+'/texte.bin','rb'); aus={}
for z in open(W+'/register.tsv',encoding='utf8'):
    f=z.rstrip('\n').split('\t')
    if int(f[2]) not in art: continue
    T.seek(int(f[11])); a=json.loads(zlib.decompress(T.read(int(f[12])),-15))
    aus[a['t']]=dict(art=art[int(f[2])],bild=bool(f[13]),titel=f[0],jahr=f[3],kopf=f[13:16])
for n,a in(('filme','film'),('serien','serie')):
    for g in json.load(open(f'Content/kataloge/{n}.json'))['gruppen']:
        for e in g['eintraege']: aus.setdefault(e['wiki'],dict(art=a,bild=False,titel=e['titel'],jahr=e['unten'][:4]))['katalog']=True
json.dump(aus,sys.stdout,ensure_ascii=False)
