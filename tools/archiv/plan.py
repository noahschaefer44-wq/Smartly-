# Liste aller Seiten: Auswahl plus alles, wozu Smartly eigene Texte hat
from graph import *
import json,glob
from libzim.reader import Archive
a=Archive('de.zim')
wahl=pickle.load(open('wahl.pkl','rb'))
TOP=dict(autos=140,waffen=60,bundeswehr=40,geschichte=60,politik=40,krimi=50,katastrophen=30,koerper=60,psychologie=30,technik=60,natur=50,geld=30,spiele=30,videospiele=30,kunst=70,kultur=40,netz=20,genuss=30,deutschland=30,europa=60,mythen=25,sprache=25,ueberleben=20,rekorde=20)
AL={'Guernica (Bild)':'Guernica (Gemälde)','Mietrecht (Deutschland)':'Mietvertrag (Deutschland)','Fallanalyse (Kriminalistik)':'Operative Fallanalyse','Englischer Langbogen':'Langbogen','Winchester-Repetiergewehr':'Winchester (Gewehr)','Bismarck (Schiff, 1939)':'Bismarck (Schiff, 1940)','Cyber- und Informationsraum (Bundeswehr)':'Cyber- und Informationsraum','Kommando Spezialkräfte Marine':'Kommando Spezialkräfte der Marine','Sieben (1995)':'Sieben (Film)','Gladiator (2000)':'Gladiator (Film)','Akira (Film)':'Akira (Manga)','Abnahme (Werkvertragsrecht)':'Abnahme','Heaven’s Gate (Neue religiöse Bewegung)':'Heaven’s Gate (Neue Religiöse Bewegung)','Utopia (britische Fernsehserie)':'Utopia (Fernsehserie, 2013)','Mindhunter (Fernsehserie)':'Mindhunter','Selektive Androgenrezeptor-Modulatoren':'Selektiver Androgenrezeptor-Modulator','Framing (Kommunikationswissenschaft)':'Framing-Effekt','Dead-Internet-Theorie':'Dead Internet Theory','Physische Attraktivität':'Attraktivität','6-7 (Meme)':'6-7','Parasite (2019)':'Parasite (Film)','Get Out (Film)':'Get Out','Whiplash (Film)':'Whiplash','M4 (Karabiner)':'M4 (Gewehr)','Thompson-Maschinenpistole':'Thompson Submachine Gun'}
def pfad(t):
    t=AL.get(t,t)
    t=t.replace(' ','_')
    for x in (t,t[:1].upper()+t[1:]):
        if a.has_entry_by_path(x):
            return a.get_entry_by_path(x).get_item().path
ids={t:i for i,(t,_) in page.items()}
seiten={};proB=collections.defaultdict(list)
for b,r,m,c in wahl:
    for p in c:
        t=page[p][0]
        if a.has_entry_by_path(t): seiten[t]=[p,b,r,False];proB[b].append(p)
top=set()
for b,l in proB.items():
    l.sort(key=lambda p:-(sp.get(p,0)+min(page[p][1],60000)/1500))
    for p in l[:TOP[b]]: top.add(page[p][0])
C='/home/claude/smartly-/Content/'
eig=[]
def eigen(art,w,b,r):
    if w.startswith('en:'): return
    t=pfad(w)
    if not t: fehl.append((art,w));return
    eig.append((art,t));top.add(t)
    if t not in seiten and t in ids: seiten[t]=[ids[t],b,r,True]
fehl=[]
RB={'natur':'Natur, Körper, Weltall'}
for b in json.load(open(C+'themen.json')):
    for k in b['kurse']:
        for t in k['themen']: eigen('t:'+t['id'],t['wiki'],b['id'],'Aus den Kursen')
for f in sorted(glob.glob(C+'kataloge/*')):
    k=json.load(open(f))
    for g in k['gruppen']:
        for e in g['eintraege']: eigen(f"k:{k['id']}/{e['id']}",e['wiki'],k['bereich'],'Aus den Kursen')
print(len(seiten),'top',len(top),'eigene',len(eig),'ohne Artikel',len(fehl),fehl[:60])
pickle.dump((seiten,top,eig),open('plan.pkl','wb'))
