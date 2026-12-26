"""python3 pruef.py texte/NAME.txt -> formale Fehler und Zahlen, die nicht im Wikipedia-Artikel stehen"""
import sys,re,collections
from libzim.reader import Archive
from lxml import html as H
z=Archive('/home/claude/wissen/de.zim');R={l.split('\t')[0] for l in open('/home/claude/wissen/Wissen/register.tsv')}
S=collections.OrderedDict();Q=collections.Counter();f=0
def F(*a):
    global f;f+=1;print('FEHLER',*a)
for n,l in enumerate(open(sys.argv[1]),1):
    l=l.rstrip('\n')
    if not l: continue
    p=l.split('|')
    if len(p)==4 and p[1]=='@quelle':
        Q[p[0]]+=1
        if not p[3].startswith('https://'): F(n,'Adresse')
        continue
    if len(p)!=3: F(n,'braucht genau 3 Felder:',l[:60]);continue
    t,u,x=p;S.setdefault(t,[]).append((u,x))
    if t not in R: F(n,'Titel nicht im Verzeichnis:',t)
    w=len(x.split())
    if not 22<=w<=110: F(n,t,u,f'{w} Wörter, erlaubt 22 bis 110')
    if re.search(r'—|–\s|\*\*|\bnicht nur\b.*\bsondern auch\b|!|\bSie\b haben|https?:',x): print('STIL',n,t,u)
for t,a in S.items():
    if t not in R: continue
    if len(a)<6: F(t,'nur',len(a),'Abschnitte')
    if not Q[t]: F(t,'keine @quelle')
    e=z.get_entry_by_path(t.replace(' ','_'));e=e.get_redirect_entry() if e.is_redirect else e
    d=re.sub(r'(?<=\d)[. \xa0\u202f](?=\d{3})','',H.fromstring(bytes(e.get_item().content).decode()).text_content());zd=set(re.findall(r'\d+',d))
    for u,x in a:
        x=re.sub(r'(?<=\d)\.(?=\d{3})','',x)
        for m in re.finditer(r'\d+(,\d+)?',x):
            if len(m[0])>1 and m[0].split(',')[0] not in zd: print('ZAHL nicht im Artikel',t,'/',u,':',x[max(0,m.start()-35):m.end()+20])
print(len(S),'Seiten,',sum(map(len,S.values())),'Abschnitte,',f,'Fehler')
