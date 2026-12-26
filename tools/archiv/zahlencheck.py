import json,glob,re
from libzim.reader import Archive
from artikel import zerlege
from lxml import html as H
a=Archive('de.zim');C='/home/claude/smartly-/Content/kataloge/'
IDS='doping drogen mann frau denkfehler experimente beeinflussung seele unfaelle ueberleben-k rekorde-k bairisch schwaebisch familien latein saetze slang dienstgrade verwendungen bw-handbuch spiele-k'.split()
ohne=[];
for i in IDS:
    k=json.load(open(C+i+'.json'))
    for g in k['gruppen']:
        for e in g['eintraege']:
            t=e['wiki'].replace(' ','_');t=t[0].upper()+t[1:]
            if not a.has_entry_by_path(t): ohne.append((i,e['titel'],e['wiki']));continue
            d=H.fromstring(bytes(a.get_entry_by_path(t).get_item().content).decode()).text_content().replace('\xa0',' ')
            zd=set(re.findall(r'\d+',re.sub(r'(?<=\d)[. ](?=\d{3})','',d)))
            x=' '.join([e['titel'],e['unten'],e['text'],e['profi'],*(p['text'] for p in e.get('abschnitte',[])),*e.get('pro',[]),*e.get('contra',[])])
            xs=re.sub(r'(?<=\d)\.(?=\d{3})','',x);f=[]
            for m in re.finditer(r'\d+(?:,\d+)?',xs):
                z=m[0].split(',')[0]
                if len(m[0])>=2 and z not in zd: f.append(xs[max(0,m.start()-28):m.end()+16])
            if f: print(f"{i}/{e['titel']} [{e['wiki']}]:",' | '.join(f))
print('OHNE',ohne)
