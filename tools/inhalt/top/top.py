"""Baut die Top-Seiten (texte/*.txt aus /home/claude/top) und die geprüften Hinweise nach Content/top.json."""
import json,glob,os,re
C='/home/claude/smartly-/Content/';T='/home/claude/top/'
o={}
for f in sorted(glob.glob(T+'texte/*.txt'))+([T+'insider-rest.txt'] if os.path.exists(T+'insider-rest.txt') else []):
    for z in open(f):
        p=z.rstrip('\n').split('|')
        if len(p)<3: continue
        if 'insider-rest' in f and p[0] in fertig: continue
        e=o.setdefault(p[0],dict(abschnitte=[],quellen=[]))
        if p[1]=='@quelle': e['quellen'].append(dict(id=str(len(e['quellen'])),titel=p[2],url=p[3]))
        else: e['abschnitte'].append(dict(titel=p[1],text=p[2]))
    fertig=set(o)
json.dump(o,open(C+'top.json','w'),ensure_ascii=False,indent=0)
print(len(o),'Seiten',sum(len(e['abschnitte'])>=6 for e in o.values()),'ausführlich',sum(len(a['text'].split()) for e in o.values() for a in e['abschnitte']),'Wörter')
# Mythen
m=json.load(open(C+'mythen.json'));n=0
for b in json.load(open(T+'mythen-befund.json')):
    for x in m:
        if x['aussage']==b['aussage']:
            x.update({k:v for k,v in b['neu'].items() if k in x and k!='id'});n+=1;break
m=[x for x in m if 'Mpemba' not in json.dumps(x) and 'eißes Wasser' not in x['aussage']]
json.dump(m,open(C+'mythen.json','w'),ensure_ascii=False,indent=1);print('Mythen',n,len(m))
