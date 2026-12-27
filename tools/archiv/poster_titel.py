"""Schreibt die Wikipedia-Titel aller Filme, Serien und Spiele aus Archiv und Katalogen: poster_titel.py <Wissen-Ordner> > poster_titel.json"""
import json,re,sys,zlib
W=sys.argv[1]; b=json.load(open(W+'/beiwerk.json')); art={}
for r in b['rubriken']:
    a={('kunst','Filme'):'film',('kunst','Serien'):'serie',('videospiele','Spiele'):'spiel',('videospiele','Reihen und Figuren'):'spiel'}.get((r['bereich'],r['titel']))
    if a: art[r['id']]=a
T=open(W+'/texte.bin','rb'); aus={}
for z in open(W+'/register.tsv',encoding='utf8'):
    f=z.rstrip('\n').split('\t')
    a=art.get(int(f[2]))
    if not a and f[5]=='0' and re.search(r'(film|filmreihe)\b',f[1],re.I) and not re.search(r'Wasserfilm|gleichnamig|Figur',f[1]) and f[0] not in('Musikvideo','Santilli-Film'): a='film'
    if not a: continue
    T.seek(int(f[11])); x=json.loads(zlib.decompress(T.read(int(f[12])),-15))
    aus[x['t']]=dict(art=a,bild=bool(f[13]),titel=f[0],jahr=f[3],kopf=f[13:16])
for n,a in(('filme','film'),('serien','serie')):
    for g in json.load(open(f'Content/kataloge/{n}.json'))['gruppen']:
        for e in g['eintraege']: aus.setdefault(e['wiki'],dict(art=a,bild=False,titel=e['titel'],jahr=e['unten'][:4]))['katalog']=True
json.dump(aus,sys.stdout,ensure_ascii=False)
