"""Zieht Geburtstage und Ereignisse mit festem Datum aus dem Verzeichnis: jahrestage.py <Wissen> > Content/jahrestage.json"""
import json,re,sys,zlib
W=sys.argv[1]+'/';M=['Januar','Februar','März','April','Mai','Juni','Juli','August','September','Oktober','November','Dezember']
b=json.load(open(W+'beiwerk.json'));R={r['id']:(r['bereich'],r['titel']) for r in b['rubriken']}
EREIGNIS={'krimi','katastrophen','geschichte','politik'};EXTRA={'Raumfahrt','Rekorde der Natur','Menschliche Rekorde','Technische Rekorde','Erfindungen und Maschinen','Hoaxes und Fälschungen','Einsätze und Geschichte'}
D=r'(\d{1,2})\. ('+'|'.join(M)+r') (\d{4})\b'
T=open(W+'texte.bin','rb');aus={}
for z in open(W+'register.tsv',encoding='utf8'):
    f=z.rstrip('\n').split('\t');be,ru=R[int(f[2])];rang=int(f[9]);p=f[5]=='1'
    if not p and be not in EREIGNIS and ru not in EXTRA: continue
    if p and rang<650: continue
    T.seek(int(f[11]));a=json.loads(zlib.decompress(T.read(int(f[12])),-15))
    x=next((b[-1] for b in a['x'] if b[0]=='p'),'').replace('\xa0',' ')
    if p:
        m=re.search(r'\*[^†;)]{0,40}?'+D,x[:400])
        if m and f[1]: aus.setdefault((int(m[2] and M.index(m[2])+1),int(m[1])),[]).append((rang,dict(titel=f[0],jahr=int(m[3]),satz=f[1],art='geboren')))
        continue
    # Nur wenn der erste Satz selbst das Datum nennt, gehört es sicher zum Ereignis
    saetze=[re.sub(r'\s*\([^()]*\)','',y).strip() for y in re.split(r'(?<=[a-zäöüß)“\d]{2}[.!?])\s+(?=[A-ZÄÖÜ„])',x)[:3]]
    satz,m=next(((y,q) for y in saetze if 40<len(y)<380 and (q:=re.search(r'(?:\b[Aa]m|\bvom|\bden|tag, dem|tag, den) (?:\w+tag, (?:dem |den )?)?'+D,y))),(None,None))
    if not m or int(m[3])>2024 or re.search(r'geboren|Stand|abgerufen',satz): continue
    m=[(m[1],m[2],m[3])]
    aus.setdefault((M.index(m[0][1])+1,int(m[0][0])),[]).append((rang+(400 if be in EREIGNIS else 200),dict(titel=f[0],jahr=int(m[0][2]),satz=satz.strip())))
r={}
for (mo,t),l in sorted(aus.items()):
    l.sort(key=lambda x:-x[0]);e=[x for _,x in l if 'art' not in x][:4];g=[x for _,x in l if 'art' in x][:4]
    r[f'{mo:02}-{t:02}']=e+g
namen={z.split('\t')[0] for z in open(W+'register.tsv',encoding='utf8')};import os
for z in open(os.path.dirname(os.path.abspath(__file__))+'/jahrestage-hand.txt',encoding='utf8'):
    k,j,t,x=z.rstrip('\n').split('|')
    if t not in namen or not j.isdigit(): print('ohne Seite:',t,file=sys.stderr);continue
    r[k]=[dict(titel=t,jahr=int(j),satz=x)]+[e for e in r.get(k,[]) if e['titel']!=t]
r=dict(sorted(r.items()))
json.dump(r,sys.stdout,ensure_ascii=False,indent=0);print(len(r),'Tage',sum(map(len,r.values())),'Einträge, wenigste:',min(map(len,r.values())),file=sys.stderr)
