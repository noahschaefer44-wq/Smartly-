"""Baut die neuen Kataloge, Mythen und Bereiche in Content ein. Kann beliebig oft laufen."""
import json,re,glob,unicodedata,os,sys
C='/home/claude/smartly-/Content/';N='/home/claude/inhalt/neu/'
def slug(t):
    t=t.lower().replace('ä','ae').replace('ö','oe').replace('ü','ue').replace('ß','ss');t=unicodedata.normalize('NFKD',t).encode('ascii','ignore').decode()
    return re.sub(r'[^a-z0-9]+','-',t).strip('-')[:40].strip('-')
fertig=set()
for f in sorted(glob.glob(N+'*.txt')):
    if os.path.basename(f) in('mythen.txt','aussprache.txt','insider.txt'): continue
    k=None
    def weg():
        if k: json.dump(k,open(C+f"kataloge/{k['id']}.json",'w'),ensure_ascii=False,indent=1);fertig.add(k['id'])
    for nr,z in enumerate(open(f),1):
        z=z.rstrip('\n')
        if not z: continue
        if z[0]=='@': weg();i,b,t,s=z[1:].split('|');k=dict(id=i,bereich=b,titel=t,slimely=s,gruppen=[]);ids=set()
        elif z[0]=='#': k['gruppen'].append(dict(titel=z[1:],eintraege=[]))
        elif z[0]=='~': a,b=z[1:].split('|');e.setdefault('abschnitte',[]).append(dict(titel=a,text=b))
        elif z[:2]=='+ ': e.setdefault('pro',[]).append(z[2:])
        elif z[:2]=='- ': e.setdefault('contra',[]).append(z[2:])
        else:
            t=z.split('|')
            assert len(t)==5,(f,nr,len(t),z[:60])
            i=slug(t[0]);assert i not in ids,(f,i);ids.add(i)
            e=dict(id=i,titel=t[0],unten=t[1],text=t[2],profi=t[3],wiki=t[4]);k['gruppen'][-1]['eintraege'].append(e)
    weg()
m=[]
for i,z in enumerate(open(N+'mythen.txt')):
    a,b,s,x=z.rstrip('\n').split('|');m.append(dict(id=slug(s),aussage=s,wahr=a=='W',erklaerung=x,bereich=b))
json.dump(m,open(C+'mythen.json','w'),ensure_ascii=False,indent=1)
json.dump(dict(z.strip().split('=') for z in open(N+'aussprache.txt') if '=' in z),open(C+'aussprache.json','w'),ensure_ascii=False,indent=0)
x={}
for z in open(N+'insider.txt'):
    a,b,c=z.rstrip('\n').split('|');x.setdefault(a,[]).append(dict(titel=b,text=c))
json.dump(x,open(C+'insider.json','w'),ensure_ascii=False,indent=1)
# Bereiche
B=json.load(open(C+'themen.json'));I={b['id']:b for b in B}
def neu(i,t,s):
    if i not in I: I[i]=dict(id=i,titel=t,slimely=s,kurse=[])
    I[i]['titel']=t;I[i]['slimely']=s
neu('koerper','Körper und Training','koerper');neu('bundeswehr','Bundeswehr','s02');neu('geschichte','Geschichte und Menschen','geschichte');neu('katastrophen','Unfälle und Katastrophen','s02');neu('psychologie','Psychologie','ki');neu('ueberleben','Überleben und Notfall','natur');neu('sprache','Sprachen und Dialekte','reden');neu('videospiele','Videospiele','s03');neu('rekorde','Rekorde und Extreme','weltall');neu('netz','Memes und Netzkultur','menschen')
I['natur']['titel']='Natur und Weltall';I['deutschland']['slimely']='s04'
def zieh(kurs,nach):
    for b in I.values():
        for k in list(b['kurse']):
            if k['id']==kurs and b['id']!=nach: b['kurse'].remove(k);I[nach]['kurse'].append(k)
zieh('koerper','koerper');zieh('denken-falsch','psychologie')
O=['autos','waffen','bundeswehr','geschichte','politik','krimi','katastrophen','koerper','psychologie','technik','natur','geld','spiele','videospiele','kunst','kultur','sprache','genuss','netz','mythen','ueberleben','deutschland','europa','rekorde']
assert set(O)==set(I),set(O)^set(I)
json.dump([I[o] for o in O],open(C+'themen.json','w'),ensure_ascii=False,indent=1)
U=dict(stoffe='koerper',muskeln='koerper',bundeswehr='bundeswehr',menschen='geschichte',philosophen='kultur',memes='netz',netz='netz')
for i,b in U.items():
    k=json.load(open(C+f'kataloge/{i}.json'));k['bereich']=b
    if i=='stoffe': k['titel']='Supplements und Medikamente';k['gruppen']=[g for g in k['gruppen'] if g['titel'] not in('Doping','Drogen')]
    if i=='bundeswehr': k['gruppen']=[g for g in k['gruppen'] if g['titel']!='Dienstgrade']
    json.dump(k,open(C+f'kataloge/{i}.json','w'),ensure_ascii=False,indent=1)
n=[len(g['eintraege']) for i in fertig for g in json.load(open(C+f'kataloge/{i}.json'))['gruppen']]
print(len(fertig),'neue Kataloge',sum(n),'Einträge',len(m),'Mythen')
