import sys,pickle,re,json,zlib,collections,multiprocessing as mp,struct,time,os
from artikel import zerlege
MAG=re.compile(r'(Kritik|Kontrovers|Vorwürf|Skandal|Mängel|Probleme|Nachteil|Umstritten|Streit|Rezeption|Debatte)')
SEL=re.compile(r'(kurios|ironischerweise|überraschend|entgegen der|irrtümlich|tatsächlich|angeblich|Spitzname|Name (leitet|geht)|benannt nach|weltweit (erste|einzige|größte)|bis heute|einzige[rsn]? |ursprünglich|als erste[rs]? |nie |zufällig|geheim|versehentlich|Rekord|heimlich|Legende)')
def satz(bl):
    """Ein Satz aus der Mitte des Artikels, der etwas Ungewöhnliches sagt."""
    best=(0,'')
    n=0
    for b in bl:
        if b[0]!='p':continue
        n+=1
        if n<3: continue
        for s in re.split(r'(?<=[a-zäöüß)“]{2}[.!?])\s+(?=[A-ZÄÖÜ„])',b[1]):
            if 70<len(s)<260 and re.match(r'[A-ZÄÖÜ„]',s) and s[-1] in '.!“':
                p=len(SEL.findall(s))*3-(2 if re.match(r'(Er|Sie|Es|Dies|Diese|Dieser|Dadurch|Dabei|Damit|Auch|Allerdings|Jedoch|Seine|Ihre|Ihr|Sein|Hier|Dort|So|Daher|Dennoch|Beide)\b',s) else 0)
                if p>best[0]: best=(p,s)
    return best[1]
def unten(titel,bl):
    p=next((b[1] for b in bl if b[0]=='p'),'')
    q=re.sub(r'\([^()]*(\([^()]*\)[^()]*)*\)','',p[:900]);q=re.sub(r'\s+',' ',q)
    m=re.search(r'\b(?:ist|war|sind|waren|bezeichnet|versteht man|heißt|nennt man|gilt als|bezeichnen)\s+(?:(?:heute|auch|man|in der [A-ZÄÖÜ]\w+|seit \d+|ursprünglich|eigentlich)\s+)*(?:(?:ein(?:e[rnms]?)?(?! der)(?! des)|der|die|das|den|dem)\s+)?(.{8,}?)(?=[,.;:]|\s(?:der|die|das|und|welche|mit|von|für|zur|zum|aus|wurde|bei|durch|im|in|zwischen|sowie|als|auf)\s|$)',q)
    if not m: return ''
    s=m[1].strip()
    # ein Stück weiter, solange es kurz bleibt
    rest=q[m.end():];m2=re.match(r'\s(?:der|des|von|aus|im|in|für|und|bei|zur|zum|mit|auf|als)\s.{3,40}?(?=[,.;:]|\s(?:der|die|das|und|welche|mit|von|für|wurde|bei|durch|im|in|sowie|als|auf)\s|$)',rest)
    if m2 and len(s)+len(m2[0])<62: s+=m2[0]
    s=s.strip()
    if re.search(r'\b(gilt|nicht|sehr|vor allem|neben|meist)\b',s) or len(s)<6: return ''
    return (s[0].upper()+s[1:])[:80]
def jahr(p,steck,auto):
    if auto:
        for a,b in steck:
            if re.search(r'Produktionszeit|Bauzeit|Produktionsjahre|Baujahr|Bauzeitraum',a):
                m=re.search(r'\b(1[89]\d\d|20[0-2]\d)\b',b)
                if m: return int(m[1])
    x=p[:1500]
    m=re.search(r'\*\s*(?:um |vor |zwischen |\d{1,2}\. \w+ |\w+ )?(?:\d{1,2}\. (?:\w+ )?)?(\d{1,4})( v\. Chr)?',x[:400])
    if m and int(m[1])>31: return -int(m[1]) if m[2] else int(m[1])
    m=re.search(r'\b(\d{1,4}) v\. Chr',x)
    n=re.search(r'(?<![\d.,])(1[0-9]\d\d|20[0-2]\d)(?![\d.,]*\d)(?!\s*(?:m|km|kg|mm|Meter|Kilometer|Mio|Einwohner|Menschen|°|Soldaten|Personen|t|PS|kW)\b)',x)
    if n and (not m or n.start()<m.start()): return int(n[1])
    if m: return -int(m[1])
    return None
def ende(p):
    m=re.search(r'[†]\s*(?:um |nach )?(?:\d{1,2}\. \w+ |\w+ )?(\d{3,4})',p[:500]);return int(m[1]) if m else None
Z=r'(\d{1,3}(?:[. ]\d{3})+|\d+)(?:,(\d+))?'
def zahl(m): return float(m[1].replace('.','').replace(' ','')+'.'+(m[2] or '0'))
MASS=[('laenge',r'^(Gesamtl|L)änge( über alles| \(m|$| \()|^Länge',r'(mm|cm|m)\b'),('breite',r'^(Breite|Gesamtbreite|Größte Breite)',r'(mm|cm|m)\b'),('hoehe',r'^(Höhe|Gesamthöhe)',r'(mm|cm|m)\b'),
 ('gewicht',r'(gewicht|Gewicht|Masse|masse|Verdrängung)',r'(kg|t|g)\b'),('kw',r'^(Motoren|Leistung|Motorleistung|Motor)',r'(kW)\b'),('spannweite',r'^(Flügels|S)pannweite',r'(m)\b'),
 ('einwohner',r'^Einwohner(zahl)?',r'(Mio|Millionen|Milliarden)?'),('flaeche',r'^(Fläche|Staatsfläche)',r'(km²)'),('mitarbeiter',r'^Mitarbeiterzahl',r'()'),('kmh',r'([Gg]eschwindigkeit|Marschfahrt)',r'(km/h)')]
def werte(steck):
    r={}
    for n,a,e in MASS:
        for k,v in steck:
            if n in r or not re.search(a,k): continue
            if n=='gewicht' and re.search('Zuladung|[Zz]ulässig|Abflug|Nutzlast|Leistung|Start',k): continue
            alle=[]
            einh=(re.search(r'\((mm|cm|m|kg|t|km²|km/h)\)',k) or [None,None])[1]
            for m in re.finditer(Z+r'(?:\s*[–-]\s*'+Z+r')?\s*(?:\((?:\d+\.|[^)]{0,12})\)\s*)?'+e,v):
                x=zahl(m);
                if m[3] and n in('kw','kmh'): x=float(m[3].replace('.','').replace(' ','')+'.'+(m[4] or '0'))
                alle.append((x,m[5] or einh))
            if not alle and einh:
                m=re.search(Z,v)
                if m: alle=[(zahl(m),einh)]
            if not alle: continue
            x,u=(max(alle) if n in('kw','kmh') else alle[0])
            f={'mm':.001,'cm':.01,'g':.001,'t':1000,'Mio':1e6,'Millionen':1e6,'Milliarden':1e9}.get(u,1)
            r[n]=round(x*f,4)
    return r
def arbeit(arg):
    nr,liste=arg
    from libzim.reader import Archive
    a=Archive('de.zim');seiten,top,_=pickle.load(open('plan.pkl','rb'))
    T=open(f'teil/t{nr}.bin','wb');I=open(f'teil/i{nr}.bin','wb');erg=[];auf={};wo={}
    def ziel(x):
        if x not in auf:
            try: auf[x]=a.get_entry_by_path(x).get_item().path if a.has_entry_by_path(x) else None
            except Exception: auf[x]=None
        return auf[x]
    for t in liste:
        try:
            pid,b,r,eigen=seiten[t];li=[]
            d=zerlege(bytes(a.get_entry_by_path(t).get_item().content).decode(),16 if t in top else 5,li)
            if not d or not any(x[0]=='p' for x in d['bl']): continue
            bi=[];ab={}
            for n,(pf,name,cap,w,h) in enumerate(d['bilder']):
                if pf not in wo:
                    if not a.has_entry_by_path(pf): continue
                    x=bytes(a.get_entry_by_path(pf).get_item().content);wo[pf]=(I.tell(),len(x));I.write(x)
                ab[n]=len(bi);bi.append([nr,*wo[pf],w,h,name,cap])
            bl=[([x[0],ab[x[1]]] if x[0]=='b' else x) for x in d['bl'] if x[0]!='b' or x[1] in ab]
            p=next(x[1] for x in bl if x[0]=='p')
            rel=collections.Counter(z for z in map(ziel,li) if z and z!=t and z in seiten)
            meta=dict(t=t,titel=d['titel'],unten=unten(d['titel'],bl),b=b,r=r,pid=pid,j=jahr(' '.join(x[1] for x in bl if x[0]=='p')[:1500],d['steck'],b=='autos'),e=ende(p),w=werte(d['steck']),steck=d['steck'],rel=list(rel),bi=bi,krit=sum(1 for x in bl if x[0]=='h' and MAG.search(x[2])),k=satz(bl),pos=T.tell())
            z=json.dumps(bl,ensure_ascii=False,separators=(',',':')).encode();T.write(z);meta['n']=len(z);erg.append(meta)
        except Exception as x: print('FEHLER',t,repr(x)[:200],flush=True)
        if len(erg)%2000==0: print(nr,len(erg),time.strftime('%T'),flush=True)
    pickle.dump(erg,open(f'teil/m{nr}.pkl','wb'));print(nr,'fertig',len(erg),flush=True)
if __name__=='__main__':
    os.makedirs('teil',exist_ok=True);s=sorted(pickle.load(open('plan.pkl','rb'))[0])
    if len(sys.argv)>1:
        s=s[::int(sys.argv[1])]
    with mp.Pool(8) as P: P.map(arbeit,[(i,s[i*len(s)//8:(i+1)*len(s)//8]) for i in range(8)],1)
