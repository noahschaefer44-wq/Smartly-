import pickle,json,re,zlib,collections,os,sys,math,hashlib,io,time
from PIL import Image
AUS='/home/claude/wissen/Wissen';os.makedirs(AUS,exist_ok=True)
seiten,top,eig=pickle.load(open('plan.pkl','rb'));sp,geo=pickle.load(open('sp.pkl','rb'));page,_=pickle.load(open('page.pkl','rb'))
from auswahl import R
M=[]
for i in range(18):
    for m in pickle.load(open(f'teil/m{i}.pkl','rb')): m['shard']=i;M.append(m)
D={}
for m in M: D[m['t']]=m
M=[m for m in D.values() if m['t'] in seiten]
print(len(M))
if os.path.exists('kats.pkl'): kats=pickle.load(open('kats.pkl','rb'))
else:
    drin=pickle.load(open('graph.pkl','rb'))[1];pids={m['pid'] for m in M};kats=collections.defaultdict(list)
    for k,l in drin.items():
        for p in l:
            if p in pids: kats[p].append(k)
    kats=dict(kats);pickle.dump(kats,open('kats.pkl','wb'));del drin
neuwahl={page[i][0]:(b,r) for b,r,_,c in pickle.load(open('wahl.pkl','rb')) for i in c}
for m in M:
    if m['t'] in neuwahl: m['b'],m['r']=neuwahl[m['t']]
def unten2(p):
    q=p[:1200]
    for _ in range(3): q=re.sub(r'\s*\([^()]*\)','',q)
    q=re.sub(r'\s*\[[^\]]*\]','',q);q=re.sub(r'\s+',' ',q);q=re.split(r'(?<=[a-zäöüß]{3})[.!?] (?=[A-ZÄÖÜ])',q)[0]
    m=re.search(r'\b(ist|war|sind|waren|bezeichnet(?: man)?|heißt|nennt man|bilden|bildet|versteht man)\b\s+(?:(?:heute|auch|man|ursprünglich|eigentlich|seit \d+|unter anderem|in der [A-ZÄÖÜ]\w+|im engeren Sinne|allgemein)\s+)*(?:(ein(?:e[rnms]?)?|der|die|das|den|dem)\s+)?',q)
    if not m: return ''
    r=q[m.end():];art=m[2] or ''
    prae=re.match(r'(von|vom|durch|im|in|aus|mit|für|nach|auf|an|am|bei|zum|zur|zwischen|seit|als|unter|über)\b',r)
    beste=''
    for e in re.finditer(r'(?=[,;:]|\s(?:der|die|das|des|und|oder|welche[rs]?|mit|von|vom|für|zur|zum|aus|wurde|wird|bei|durch|im|in|zwischen|sowie|als|auf|an|am|nach|über|gegen|unter|ist|war|dass|um|zu)\s|$)',r):
        t=r[:e.start()].strip()
        if len(t)>96: break
        w=t.split(' ')[-1] if t else ''
        if len(t)<4 or not re.match(r'[A-ZÄÖÜ0-9]',w): continue
        if prae and not re.search(r'[a-zäöüß]+(e|er|es|en)\s+[A-ZÄÖÜ][\w-]+$',t[len(prae[0]):]): continue
        beste=t
        nach=r[e.start():]
        if len(t)>38 or re.match(r', (?:(?:bei|in|mit|für|aus|von|auf|zu|durch|an|über|unter|nach|um) )?(der|die|das|den|dem|deren|dessen|welche\w*|wo|wobei|somit|bestehend|mehr|wie|also|genauer|insbesondere)\b| und [a-zäöü]|, [a-zäöü]+t\b',nach): break
    t=beste.strip(' ,;.')
    if not t: return ''
    if art in('der','die','das'): t=art+' '+t
    elif art in('einer','eines','eine') and re.match(r'(der|des) ',t): t=art+' '+t
    return t[0].upper()+t[1:]
# --- Steckbrief ergänzen und Werte neu lesen
from ziehen import werte
roh=[open(f'teil/t{i}.bin','rb') for i in range(18)]
for m in M:
    f=roh[m['shard']];f.seek(m['pos']);an=re.search(rb'\["p","((?:[^"\\\\]|\\\\.)*)"\]',f.read(min(m['n'],9000)))
    if an: m['unten']=unten2(json.loads(b'"'+an[1]+b'"'))
    m['steck']=[x for x in m['steck'] if x[0] not in('Flagge','Wappen','Logo','Karte')]
    if len(m['steck'])<9 and m['b'] in('waffen','bundeswehr','technik','natur','autos','rekorde'):
        f=roh[m['shard']];f.seek(m['pos']);bl=json.loads(f.read(m['n']))
        for x in bl:
            if x[0]=='t' and len(x[1])>4:
                z=[r for r in x[1] if len(r)>=2 and r[0] and r[1] and len(r[0])<44]
                if len(z)>=5 and re.search(r'Länge|Gewicht|Masse|Spannweite|geschwindigkeit',' '.join(r[0] for r in z)):
                    da={a for a,_ in m['steck']};m['steck']+=[[r[0].rstrip(':'),(r[1] if re.search(r'\d',r[1]) or len(r)<3 else r[2])[:200]] for r in z if r[0].rstrip(':') not in da][:16];break
    m['w']=werte(m['steck'])
# --- Marken
MEHR=['Alfa Romeo','Aston Martin','Rolls-Royce','Land Rover','Mercedes-Benz','Mercedes-AMG','Austin-Healey','De Dion-Bouton','Great Wall','General Motors','Range Rover','Dr. Ing.','Hispano-Suiza','Panhard & Levassor','Lynk & Co','Li Auto','Delaunay-Belleville','Isotta Fraschini','Armstrong Siddeley','American Motors','AMC','GAC','FSO','De Tomaso','Lorraine-Dietrich','Pierce-Arrow','Le Zèbre','Gordon-Keeble','Bitter','Iran Khodro','Facel Vega','Talbot-Lago','NSU','DAF','Škoda','DS Automobiles','DS']
GL={'Volkswagen':'VW','Mercedes':'Mercedes-Benz','Mercedes-AMG':'Mercedes-Benz','Mercedes-Maybach':'Mercedes-Benz','Range':'Land Rover','Range Rover':'Land Rover','Skoda':'Škoda','DS Automobiles':'DS','MINI':'Mini','SEAT':'Seat','smart':'Smart','Benz':'Benz','Daimler':'Daimler','GAZ':'GAZ','GAS':'GAZ','Porsche':'Porsche','Renault-Samsung':'Renault','Corvette':'Chevrolet','Ram':'RAM'}
def marke(m):
    t=m['titel']
    for x in MEHR:
        if t.startswith(x+' ') or t==x: return GL.get(x,x)
    w=t.split(' ')[0].strip('„“,')
    if w in GL: return GL[w]
    for k in kats.get(m['pid'],()):
        z=re.match(r'^(.+?)-(Automobil|Pkw)$',k.replace('_',' '))
        if z and w!=z[1].split(' ')[0]:
            n=GL.get(z[1],z[1])
            if not re.search(r'Militär|Elektro|Hybrid|Kleinst|Klein|Konzept|Sport',n): return n
    return w
for m in M: m['marke']=marke(m) if m['b']=='autos' and m['r']=='Pkw' else None
mz=collections.Counter(m['marke'] for m in M if m['marke'])
gr={b for b,n in mz.items() if n>=3}
# eigene Texte in passende Rubriken
ordnung=[];anz=collections.Counter()
for m in M:
    if m['marke']: m['rub']=('autos',m['marke'] if m['marke'] in gr else 'Kleine Marken',m['marke'] in gr)
    else: m['rub']=(m['b'],m['r'],False)
    anz[m['rub']]+=1
reihen=[(b,r,False) for b,r,*_ in R if r!='Pkw']
fest=[x for x in reihen if x in anz]
fest+=[x for x in anz if x not in fest and not x[2]]
bek=collections.Counter()
for m in M:
    if m['marke']: bek[m['rub']]+=sp.get(m['pid'],0)
mk=sorted([x for x in anz if x[2]],key=lambda x:-bek[x])
rub=[x for x in mk]+fest
rubnr={x:i for i,x in enumerate(rub)}
# --- Länder
ne=json.load(open('ne50.json'));A2={};NAMEN={}
for f in ne['features']:
    p=f['properties'];A2[p['ISO_A2_EH']]=p['ADM0_A3'];NAMEN[p['NAME_DE']]=p['ADM0_A3']
NAMEN.update({'Vereinigte Staaten':'USA','Vereinigtes Königreich':'GBR','England':'GBR','Schottland':'GBR','Deutsches Kaiserreich':'DEU','Weimarer Republik':'DEU','DDR':'DEU','Volksrepublik China':'CHN','China':'CHN','Tschechien':'CZE','Tschechoslowakei':'CZE','Sowjetunion':'RUS','Russisches Kaiserreich':'RUS','Bundeswehr':'DEU','Wehrmacht':'DEU','Türkei':'TUR','Osmanisches Reich':'TUR','Südkorea':'KOR','Nordkorea':'PRK','Bayern':'DEU','Österreich-Ungarn':'AUT','Bosnien und Herzegowina':'BIH','Nordmazedonien':'MKD'})
DEM=[(r'^(Deutscher|Deutsche|DDR-Bürger)$','DEU'),(r'^US-Amerikaner$','USA'),(r'^Franzose$','FRA'),(r'^Brite$|^Engländer$|^Schotte$','GBR'),(r'^Italiener$','ITA'),(r'^Österreicher$','AUT'),(r'^Schweizer$','CHE'),(r'^Russe$|^Sowjetbürger$','RUS'),(r'^Spanier$','ESP'),(r'^Pole$','POL'),(r'^Japaner$','JPN'),(r'^Chinese$','CHN'),(r'^Schwede$','SWE'),(r'^Niederländer$','NLD'),(r'^Belgier$','BEL'),(r'^Däne$','DNK'),(r'^Norweger$','NOR'),(r'^Ire$','IRL'),(r'^Kanadier$','CAN'),(r'^Brasilianer$','BRA'),(r'^Argentinier$','ARG'),(r'^Türke$','TUR'),(r'^Inder$','IND'),(r'^Tscheche$|^Tschechoslowake$','CZE'),(r'^Ungar$','HUN'),(r'^Grieche$','GRC'),(r'^Ukrainer$','UKR'),(r'^Australier$','AUS'),(r'^Mexikaner$','MEX'),(r'^Iraner$','IRN'),(r'^Israeli$','ISR'),(r'^Südafrikaner$','ZAF'),(r'^Finne$','FIN'),(r'^Portugiese$','PRT'),(r'^Römer$','ITA'),(r'^Kolumbianer$','COL'),(r'^Kubaner$','CUB'),(r'^Koreaner$|^Südkoreaner$','KOR')]
MARK={**dict.fromkeys('Mercedes-Benz BMW VW Audi Porsche Opel Smart NSU DKW Borgward Maybach Wartburg Trabant Auto Horch Wanderer Goliath Lloyd Hansa Adler Glas Goggomobil Stoewer Benz Brennabor'.split(),'DEU'),**dict.fromkeys('Ford Chevrolet Dodge Chrysler Cadillac Buick Pontiac Tesla Jeep GMC Lincoln Plymouth Oldsmobile Mercury Hudson Packard Studebaker Nash AMC RAM Hummer DeSoto Kaiser Willys Saturn Lucid Rivian Fisker Auburn Cord Duesenberg'.split(),'USA'),**dict.fromkeys('Toyota Honda Nissan Mazda Subaru Mitsubishi Suzuki Lexus Daihatsu Isuzu Infiniti Datsun Acura'.split(),'JPN'),**dict.fromkeys('Renault Peugeot Citroën DS Bugatti Simca Alpine Panhard Talbot Matra Ligier Delage Delahaye Hotchkiss Salmson Venturi Aixam'.split(),'FRA'),**dict.fromkeys('Fiat Ferrari Lamborghini Maserati Lancia Abarth Autobianchi Pagani Innocenti Iso'.split(),'ITA'),'Alfa Romeo':'ITA','De Tomaso':'ITA',**dict.fromkeys('Bentley Jaguar Lotus MG Mini Rover Triumph McLaren Vauxhall Morgan Austin Morris Hillman Humber Sunbeam Daimler TVR Riley Wolseley Standard Jensen Caterham Reliant Singer Lagonda Alvis AC'.split(),'GBR'),**dict.fromkeys(['Aston Martin','Rolls-Royce','Land Rover','Austin-Healey'],'GBR'),**dict.fromkeys('Volvo Saab Koenigsegg'.split(),'SWE'),'Seat':'ESP','Cupra':'ESP','Škoda':'CZE','Tatra':'CZE','Praga':'CZE','Dacia':'ROU',**dict.fromkeys('Hyundai Kia Genesis SsangYong Daewoo'.split(),'KOR'),**dict.fromkeys('Lada GAZ Moskwitsch Wolga UAZ ZIL SIL'.split(),'RUS'),**dict.fromkeys('BYD Geely Chery Changan Nio XPeng Haval Hongqi Roewe Zeekr Baojun Wuling JAC FAW Dongfeng BAIC Brilliance Xiaomi Xpeng Aiways Leapmotor Trumpchi Lifan Haima Zotye'.split(),'CHN'),'Tata':'IND','Maruti':'IND','Mahindra':'IND','Holden':'AUS','DAF':'NLD','Proton':'MYS','FSO':'POL','Zastava':'SRB','Rimac':'HRV','VinFast':'VNM','Togg':'TUR'}
OK=set(A2.values())
def land(m):
    if m['marke']: return MARK.get(m['marke'])
    g=geo.get(m['pid'])
    if g and g[2] in A2: return A2[g[2]]
    c=[k.replace('_',' ') for k in kats.get(m['pid'],())]
    for k in c:
        for r,l in DEM:
            if re.search(r,k): return l
    z=collections.Counter()
    for k in c:
        for x in re.findall(r'\(([^()]+)\)$|\bin (?:der |den |dem )?([A-ZÄÖÜ][\w -]+)$',k):
            n=x[0] or x[1]
            if n in NAMEN: z[NAMEN[n]]+=1
    return z.most_common(1)[0][0] if z else None
OHNEJAHR={'europa','deutschland','koerper','psychologie','sprache','ueberleben','genuss','rekorde','natur'}
def rg(m):
    n=page[m['pid']][1];s=sp.get(m['pid'],0)
    return int(min(s,160)*8+min(n,90000)/90000*500)+(150 if m['t'] in top else 0)
for m in M:
    m['rang']=rg(m);m['land']=land(m)
    if m['land'] not in OK: m['land']=None
    g=geo.get(m['pid']);m['ort']=(g[0],g[1]) if g else None
    c=kats.get(m['pid'],());m['pers']=any(re.match(r'^(Mann|Frau|Geboren_\d|Gestorben_\d)',k) for k in c)
    if m['pers']:
        a=[int(x) for k in c for x in re.findall(r'^Geboren_(\d{3,4})$',k)];z=[int(x) for k in c for x in re.findall(r'^Gestorben_(\d{3,4})$',k)]
        if a: m['j']=a[0]
        m['e']=z[0] if z else m['e']
    else:
        m['e']=None
        if m['b'] in OHNEJAHR and not (m['b']=='natur' and m['r']=='Raumfahrt'): m['j']=None
    if m['j'] is not None and not m['pers'] and not m['marke']:
        # Jahreszahl aus den Kategorien ist verlässlicher als die erste Zahl im Text
        ys=[int(x) for k in c for x in re.findall(r'^(?!Geboren|Gestorben|Wikipedia).*?[_ (](\d{4})\)?$',k) if 900<int(x)<=2026]
        f=roh[m['shard']];f.seek(m['pos']);an=f.read(min(m['n'],1400)).decode('utf8','ignore')
        if ys: m['j']=min(ys,key=lambda y:(an.find(str(y)) if str(y) in an else 9999,y))
        elif str(abs(m['j'])) not in an[:420]: m['j']=None
    if m['j'] is not None and not -3500<m['j']<=2026: m['j']=None
    m['unten']=m['unten'].replace('\t',' ')
    if m['marke'] or m['r'] in('Rennwagen',):
        bz=next((b for a,b in m['steck'] if re.search(r'Produktionszeit|Bauzeit|Produktionsjahre|Baujahr|Verwendung',a)),'')
        kl=next((b for a,b in m['steck'] if a in('Klasse','Klasse/Segment')),'').split(',')[0]
        q=' · '.join(x for x in (re.sub(r'\s+',' ',bz)[:24],kl[:28]) if x)
        if q: m['unten']=q
M.sort(key=lambda m:(rubnr[m['rub']],-m['rang'],m['titel']))
nr={m['t']:i for i,m in enumerate(M)}
relm={m['t']:set(m['rel']) for m in M};ein=collections.Counter(t for m in M for t in m['rel'])
# --- Schreiben
GP={}
def gross(m):
    if not m['bi']: return None
    n=m['bi'][0][5].replace(' ','_');z='gross/'+hashlib.md5(n.encode()).hexdigest()
    return z if os.path.exists(z) else None
gb=open(f'{AUS}/bilder-18.bin','wb');ng=0
T=open(f'{AUS}/texte.bin','wb');reg=[]
for i,m in enumerate(M):
    f=roh[m['shard']];f.seek(m['pos']);x=f.read(m['n']).decode()
    bi=[list(b[:3])+list(b[3:7]) for b in m['bi']];gz=gross(m);klein=bi[0][:3] if bi else None
    if gz:
        im=Image.open(gz);im=im.convert('RGBA' if im.mode in('RGBA','P','LA') else 'RGB');im.thumbnail((960,1100));o=io.BytesIO();im.save(o,'WEBP',quality=74,method=4);d=o.getvalue()
        bi[0][0:5]=[18,gb.tell(),len(d),im.width,im.height];gb.write(d);ng+=1
    rel=[nr[t] for t in m['rel'] if t in nr and nr[t]!=i]
    # Nahe Verweise zuerst: gleiche Rubrik, gegenseitig verlinkt, nicht von überall verlinkt
    rel=sorted(dict.fromkeys(rel),key=lambda j:-((3 if M[j]['rub']==m['rub'] else 1.6 if M[j]['rub'][0]==m['rub'][0] else 0)+(2.6 if m['t'] in relm[M[j]['t']] else 0)+7/math.log2(4+ein[M[j]['t']])+M[j]['rang']/1500))[:14]
    kopf=json.dumps(dict(t=m['t'].replace('_',' '),s=m['steck'],b=bi,v=rel,k=m['k'],w=m['w']),ensure_ascii=False,separators=(',',':'))
    c=zlib.compressobj(9,zlib.DEFLATED,-15,9);d=c.compress((kopf[:-1]+',"x":'+x+'}').encode())+c.flush()
    s=lambda v:'' if v is None else str(v)
    reg.append('\t'.join([m['titel'].replace('\t',' '),m['unten'],str(rubnr[m['rub']]),s(m['j']),s(m['e']),'1' if m['pers'] else '0',m['land'] or '',s(m['ort'] and round(m['ort'][0]*1000)),s(m['ort'] and round(m['ort'][1]*1000)),str(m['rang']),'1' if gz else '0',str(T.tell()),str(len(d)),*(map(str,klein) if klein else('','',''))]))
    T.write(d)
T.close();gb.close();open(f'{AUS}/register.tsv','w').write('\n'.join(reg))
for i in range(18):
    z=f'{AUS}/bilder-{i}.bin'
    if os.path.lexists(z): os.remove(z)
    os.link(f'teil/i{i}.bin',z)
# --- Ranglisten
def liste(i,b,t,e,k,flt,lo,hi,um=1,ab=True,n=50):
    l=[(m,m['w'][k]*um) for m in M if k in m['w'] and flt(m) and lo<=m['w'][k]*um<=hi]
    l.sort(key=lambda x:-x[1] if ab else x[1]);l=l[:n]
    if len(l)<8: print('zu kurz',t,len(l));return None
    print(t,[(m['titel'],round(v,2)) for m,v in l[:6]]);return dict(id=i,bereich=b,titel=t,einheit=e,plaetze=[dict(nr=nr[m['t']],wert=round(v,3)) for m,v in l])
A=lambda m:m['marke'] in gr and not re.search('Militär|Panzer|Transporter|NV|NT4|Camionetta|Pionier|fahrzeug|HMV|Casspir|Terräng|GFF|BrightDrop',m['titel']+m['unten']);RU=lambda *r:(lambda m:m['r'] in r)
RL=[liste('auto-stark','autos','Stärkste Autos','PS','kw',A,300,2100,1.35962),liste('auto-lang','autos','Längste Autos','m','laenge',A,4,7),liste('auto-kurz','autos','Kürzeste Autos','m','laenge',A,1.6,3.2,1,False),liste('auto-schwer','autos','Schwerste Autos','kg','gewicht',A,1500,4300),liste('auto-leicht','autos','Leichteste Autos','kg','gewicht',A,150,700,1,False),liste('auto-flach','autos','Flachste Autos','m','hoehe',A,.8,1.3,1,False),
 liste('panzer','waffen','Schwerste Panzer','kg','gewicht',RU('Panzer'),20000,200000),liste('schiffe','waffen','Längste Kriegsschiffe','m','laenge',RU('Kriegsschiffe und U-Boote'),100,400),liste('jets','waffen','Schnellste Kampfflugzeuge','km/h','kmh',RU('Kampfflugzeuge'),1000,4000),liste('gewehre','waffen','Schwerste Gewehre','kg','gewicht',RU('Gewehre'),3,30),
 liste('staaten-ew','europa','Einwohner','','einwohner',RU('Staaten der Welt'),1000,2e9,1,True,80),liste('staaten-fl','europa','Größte Staaten','km²','flaeche',RU('Staaten der Welt'),0,2e7,1,True,80),liste('staaten-klein','europa','Kleinste Staaten','km²','flaeche',RU('Staaten der Welt'),0,2e7,1,False),liste('metropolen','europa','Größte Städte','','einwohner',RU('Metropolen'),1e5,3.5e7),
 liste('firmen','geld','Größte Arbeitgeber','','mitarbeiter',RU('Unternehmen'),1000,3e6),liste('berge','natur','Höchste Berge','m','hoehe',RU('Vulkane, Berge, Erde'),1000,8900),liste('hochhaus','rekorde','Höchste Bauwerke','m','hoehe',RU('Hochhäuser und Riesenbauten'),100,900),liste('hubi','waffen','Schnellste Hubschrauber','km/h','kmh',RU('Hubschrauber'),150,500)]
bei=dict(stand='Dezember 2026',pakete=19,rubriken=[dict(id=i,bereich=b,titel=t,marke=k,anzahl=anz[(b,t,k)]) for i,(b,t,k) in enumerate(rub)],ranglisten=[x for x in RL if x],eigene={a:nr[t] for a,t in eig if t in nr})
json.dump(bei,open(f'{AUS}/beiwerk.json','w'),ensure_ascii=False,separators=(',',':'))
print('Seiten',len(M),'Marken',len(mk),mk[:40],'große Bilder',ng,'mit Bild',sum(1 for m in M if m['bi']),'Jahr',sum(1 for m in M if m['j'] is not None),'Land',sum(1 for m in M if m['land']),'Ort',sum(1 for m in M if m['ort']))
