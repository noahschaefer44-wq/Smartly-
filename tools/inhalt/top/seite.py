"""python3 seite.py "VW Golf I" [--ab N]  -> ganzer Wikipedia-Artikel als Text (lokal, Stand Dez. 2026), 14000 Zeichen je Aufruf
python3 seite.py --suche golf          -> Titel im Verzeichnis, die das Wort enthalten
python3 seite.py --bereich waffen [N]  -> bekannteste Titel je Rubrik eines Bereichs"""
import sys,json,re
W='/home/claude/wissen/Wissen/'
def reg():
    return [l.rstrip('\n').split('\t') for l in open(W+'register.tsv')]
a=sys.argv[1:]
if not a: print(__doc__);sys.exit()
if a[0]=='--suche':
    print('\n'.join([r[0]+'  ('+r[1]+')' for r in reg() if a[1].lower() in r[0].lower()][:80]));sys.exit()
if a[0]=='--bereich':
    R=json.load(open(W+'beiwerk.json'))['rubriken'];n=int(a[2]) if len(a)>2 else 25;d={}
    for r in reg():
        q=R[int(r[2])]
        if q['bereich']==a[1]: d.setdefault(q['titel'],[]).append(r[0])
    if not d: print('Bereiche:',sorted({q['bereich'] for q in R}))
    for k,v in d.items(): print('##',k,len(v),':','; '.join(v[:n]))
    sys.exit()
from libzim.reader import Archive
from lxml import html as H
z=Archive('/home/claude/wissen/de.zim');t=a[0].replace(' ','_')
if not z.has_entry_by_path(t): print('Kein Artikel. Mit --suche nachsehen.');sys.exit(1)
e=z.get_entry_by_path(t)
if e.is_redirect: e=e.get_redirect_entry()
x=H.fromstring(bytes(e.get_item().content).decode())
for b in x.xpath('//style|//script|//sup[contains(@class,"reference")]|//div[contains(@class,"navbox")]|//ol[contains(@class,"references")]'): b.drop_tree()
o=[]
for b in x.iter('h1','h2','h3','h4','p','li','tr','figcaption'):
    s=re.sub(r'\s+',' ',b.text_content()).strip()
    if s: o.append(('\n# ' if b.tag[0]=='h' else '')+s)
s='\n'.join(o);ab=int(a[2]) if len(a)>2 and a[1]=='--ab' else 0
print(s[ab:ab+14000]);print(f'\n[{ab}–{min(len(s),ab+14000)} von {len(s)} Zeichen]')
