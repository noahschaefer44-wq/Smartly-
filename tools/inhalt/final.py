import json,os,re,chess,glob
D=json.load(open('alles.json'));C='/home/claude/smartly-/Content/'
def w(p,o,ind=1): os.makedirs(os.path.dirname(C+p) or C,exist_ok=True);open(C+p,'w').write(json.dumps(o,ensure_ascii=False,indent=ind)+'\n')
WZ={'zinseszins':'zinseszins','immobilienrendite':'rendite','roulette':'roulette','gluecksspiel':'roulette','ziegenproblem':'ziegen','schneeball':'schneeball','opernpartie':'schach','schach-eroeffnungen':'schach','motor':'motor','europa':'europakarte'}
for b in D['B']:
    for k in b['kurse']:
        for t in k['themen']:
            if t['id'] in WZ:t['werkzeug']=WZ[t['id']]
w('themen.json',D['B']);w('spruenge.json',[dict(a=a,b=b,satz=s) for a,b,s in D['S']],None)
# Vertiefungen und vorhandene Debatten
os.makedirs('alt',exist_ok=True)
for f in glob.glob(C+'kurse/*.json'): os.replace(f,'alt/'+os.path.basename(f))
if os.path.isdir(C+'kurse'):os.rmdir(C+'kurse')
if os.path.exists(C+'kursplan.json'):os.remove(C+'kursplan.json')
for f in glob.glob('alt/*.json'):
    k=json.load(open(f));q={x['id']:x for x in k['quellen']};g=set()
    for l in k['lektionen']:
        for s in l['schritte']: g|=set(s.get('quellen',[]))
    w(f"vertiefung/{k['id']}.json",dict(id=k['id'],stand=k['stand'],lektionen=k['lektionen'],quellen=[q[i] for i in q if i in g]))
    d=k['debatte'];th={'motor':'verbrenner'}.get(k['id'],k['id'])
    w(f"debatten/{th}.json",dict(d,id=th,thema=th,quellen=[q[i] for i in d['quellen']]))
for blk in open('debatten.txt').read().split('\n@'):
    z=blk.lstrip('@').strip().split('\n');i,th,fr,wo=z[0].split('|')
    d=dict(id=i,thema=th,frage=fr,stand='2026-12-25',worum=wo,pro=[],contra=[],fakten=[],quellen=[])
    for x in z[1:]:
        if x[0] in '+-':
            p,t,s,k=x[1:].split('|');l,e,o=(d['pro'],'p','c') if x[0]=='+' else (d['contra'],'c','p')
            l.append(dict(id=f'{e}{len(l)+1}',punkt=p,text=t,stichworte=s.split(','),konter=o+k))
        elif x[0]=='*':d['fakten'].append(x[1:])
        else:
            t,u=x[1:].split('|');d['quellen'].append(dict(id=f'q{len(d["quellen"])+1}',titel=t,url=u))
    w(f'debatten/{i}.json',d)
# Lieder
A=json.load(open('apple.json'))
L=[]
for z in open('lieder.txt'):
    th,t,wo=z.rstrip('\n').split('|');von,a=A[t];x=dict(thema=th,titel=t,von=von,worum=wo)
    if a:x['apple']=a
    L.append(x)
w('lieder.json',L)
# Partien, mit python-chess geprueft
P=[('opernpartie','opernpartie','Morphy gegen zwei Adlige, Paris 1858','e4 e5 Nf3 d6 d4 Bg4 dxe5 Bxf3 Qxf3 dxe5 Bc4 Nf6 Qb3 Qe7 Nc3 c6 Bg5 b5 Nxb5 cxb5 Bxb5+ Nbd7 O-O-O Rd8 Rxd7 Rxd7 Rd1 Qe6 Bxd7+ Nxd7 Qb8+ Nxb8 Rd8#',
 {4:'Weiß greift sofort das Zentrum an.',10:'Drohung: Matt auf f7.',12:'Doppelangriff auf f7 und b7.',18:'Morphy opfert einen Springer. Fast alle seine Figuren sind schon im Spiel.',22:'Lange Rochade: König sicher und der Turm greift sofort an.',24:'Noch ein Opfer.',30:'Das Damenopfer. Schwarz muss schlagen.',32:'Matt im 17. Zug, mit den letzten zwei Figuren.'}),
 ('italienisch','schach-eroeffnungen','Italienische Partie','e4 e5 Nf3 Nc6 Bc4 Bc5',{4:'Der Läufer zielt auf f7, den schwächsten Punkt neben dem König.'}),
 ('spanisch','schach-eroeffnungen','Spanische Partie','e4 e5 Nf3 Nc6 Bb5 a6',{4:'Der Läufer greift den Springer an, der den Bauern e5 deckt.'}),
 ('sizilianisch','schach-eroeffnungen','Sizilianische Verteidigung','e4 c5 Nf3 d6 d4 cxd4 Nxd4 Nf6 Nc3',{1:'Schwarz spiegelt nicht, sondern kämpft von der Seite um das Zentrum.'}),
 ('damengambit','schach-eroeffnungen','Damengambit','d4 d5 c4 e6 Nc3 Nf6',{2:'Weiß bietet einen Bauern an, um das Zentrum zu bekommen.',3:'Schwarz lehnt ab und deckt lieber.'}),
 ('schaefermatt','schach-regeln','Schäfermatt','e4 e5 Bc4 Nc6 Qh5 Nf6 Qxf7#',{4:'Dame und Läufer zielen beide auf f7.',5:'Der Fehler: Der Springer deckt f7 nicht.',6:'Matt nach vier Zügen.'})]
DE=str.maketrans({'N':'S','B':'L','R':'T','Q':'D'})
O=[]
for i,th,t,s,h in P:
    b=chess.Board();Z=[]
    for n,x in enumerate(s.split()):
        m=b.parse_san(x);z=dict(von=chess.square_name(m.from_square),nach=chess.square_name(m.to_square),name=x if x[0]=='O' else x.translate(DE))
        if n in h:z['hinweis']=h[n]
        Z.append(z);b.push(m)
    print(i,b.board_fen(),b.is_checkmate());O.append(dict(id=i,thema=th,titel=t,zuege=Z))
w('partien.json',O,None)
# Seiten
P=lambda *l:[dict(titel=a,text=b,**({'thema':c[0]} if c else {})) for a,b,*c in l]
Q=lambda *l:[dict(id=f'q{n+1}',titel=a,url=b) for n,(a,b) in enumerate(l)]
wi='https://de.wikipedia.org/wiki/'
w('seiten/a-klasse.json',dict(id='a-klasse',stand='2026-12-25',modelle=['W177','W176'],
 steckbrief=P(('Hersteller','Mercedes-Benz, Deutschland'),('Gebaut seit','Oktober 1997'),('Generationen','4'),('Fahrzeugklasse','Kompaktklasse, wie der VW Golf'),('Karosserie heute','Schrägheck und Limousine'),('Werke','Zuerst Rastatt, zeitweise Finnland, laut Plan ab dem zweiten Quartal 2026 nur noch Kecskemét in Ungarn')),
 zeitstrahl=P(('1997 bis 2004','W168: kurz und hoch, mit Sandwichboden, ab 2001 auch lang. Facelift 2001 mit besserem Innenraum.'),('2004 bis 2012','W169: erstmals auch als Dreitürer.'),('2012 bis 2018','W176: flach und sportlich auf neuer Plattform, ohne Sandwichboden. Facelift 2015 mit LED statt Xenon.'),('Seit 2018','W177: Sprachsteuerung „Hey Mercedes“, auch als Limousine. Facelift Oktober 2022 mit 48-Volt-Netz und ohne Schaltgetriebe.'),('2028','Ein Nachfolger ist angekündigt.')),
 aufbau=P(('Länge, Breite, Höhe','4,42 × 1,80 × 1,42 bis 1,44 m'),('Radstand','2,73 m'),('Kofferraum','bis 370 Liter'),('Luftwiderstand','cw ab 0,25'),('Benziner','1,3 bis 2,0 Liter, 109 bis 421 PS'),('Diesel','1,5 bis 2,0 Liter, 95 bis 190 PS'),('A 250 e','Plug-in-Hybrid mit 218 PS zusammen'),('Hinterachse','Verbundlenker bei schwächeren Motoren, Vierlenker bei stärkeren und bei Allrad')),
 varianten=P(('AMG A 35','306 PS'),('AMG A 45 S','421 PS'),('A 45 AMG (W176)','360 PS, nach dem Facelift 381 PS'),('A 38 AMG','Zwei Motoren, zusammen 250 PS, nur vier Stück','haekkinen')),
 gut=['Fährt sicher und agil','Sehr gutes LED-Licht gegen Aufpreis','Zuverlässig: 93,6 Prozent bestehen die erste HU ohne Mängel'],
 schlecht=['Bedienung braucht Eingewöhnung und lenkt ab','Vieles kostet extra','Hoher Preis','Beim W168: Rost an den Türkanten, gebrochene Federn, defekte Kupplungen'],
 unbekannt=P(('Zwei Motoren','Der A 38 AMG hatte vorne und hinten je einen Motor. Zwei der vier Autos gingen an Häkkinen und Coulthard.'),('Der Trick mit dem Boden','Beim ersten Modell rutscht der Motor bei einem Frontalunfall unter die Fahrgastzelle statt in sie hinein.'),('Der leere Boden','Der Raum war für Batterien gedacht. Weil er leer blieb, lag der Schwerpunkt höher, was beim Elchtest mit schadete.'),('Heimlicher Verwandter','Der Infiniti Q30 steht auf derselben Technik wie der W176.')),
 geschichte=dict(titel='Der Elchtest',text='Am 21. Oktober 1997, drei Tage nach der Vorstellung, kippt die A-Klasse bei einem schwedischen Ausweichtest um. Mercedes stoppt den Verkauf und rüstet alle Autos mit ESP und neuem Fahrwerk nach.',thema='elchtest'),
 verwandt=P(('CLA','Gleiche Plattform, Form eines flachen Coupés. Seit 2013.','cla'),('GLA','Gleiche Plattform als kleiner SUV. Seit 2013.'),('B-Klasse','Gleiche Technik, höher und geräumiger.'),('GLB','Gleiche Plattform, kantiger SUV. Seit 2019.')),
 fragen=[dict(frage='Wie heißt die Baureihe von 2012 bis 2018?',antworten=['W176','W168','W123'],erklaerung='W168, W169, W176, W177: Das sind die vier Generationen.'),dict(frage='Wofür war der Sandwichboden der ersten A-Klasse gedacht?',antworten=['Batterien','Gepäck','Klimaanlage'],erklaerung='Er blieb leer, dadurch lag der Schwerpunkt höher.'),dict(frage='Wie viele Motoren hatte der A 38 AMG?',antworten=['Zwei','Einen','Vier'],erklaerung='Einer vorne, einer hinten, zusammen 250 PS.'),dict(frage='Was bekam die A-Klasse nach dem Elchtest serienmäßig?',antworten=['ESP','ABS','Airbags'],erklaerung='ESP bremst einzelne Räder und hält das Auto in der Spur.')],
 quellen=Q(('Wikipedia: A-Klasse',wi+'Mercedes-Benz_A-Klasse'),('Wikipedia: W168',wi+'Mercedes-Benz_Baureihe_168'),('Wikipedia: W176',wi+'Mercedes-Benz_Baureihe_176'),('Wikipedia: W177',wi+'Mercedes-Benz_Baureihe_177'),('ADAC: Stärken und Schwächen','https://www.adac.de/rund-ums-fahrzeug/autokatalog/marken-modelle/mercedes/a-klasse/177/288039'),('firmenauto: TÜV-Report 2025','https://www.firmenauto.de/fahrzeuge/pkw/mercedes-a-klasse-w177-gebrauchtwagen-kompaktmodell-tuv-diesel-benzin/'),('auto motor und sport: Nachfolger 2028','https://www.auto-motor-und-sport.de/neuheiten/neue-mercedes-a-klasse-fuenftes-mma-modell-ab-2028/'),('auto motor und sport: Umzug nach Ungarn','https://www.auto-motor-und-sport.de/verkehr/die-a-klasse-kommt-nicht-mehr-aus-deutschland-neuer-produktionsstandort/'))))
w('seiten/w123.json',dict(id='w123',stand='2026-12-25',modelle=['W123'],aufbau=P(('Länge','4,725 m'),('Breite','1,786 m'),('Höhe','1,438 m'),('Radstand','2,795 m')),quellen=[]))
ode='Freude, schöner Götterfunken,\nTochter aus Elysium,\nWir betreten feuertrunken,\nHimmlische, dein Heiligtum!\nDeine Zauber binden wieder,\nWas die Mode streng geteilt;\nAlle Menschen werden Brüder,\nWo dein sanfter Flügel weilt.'
w('seiten/ode-an-die-freude.json',dict(id='ode-an-die-freude',stand='2026-12-25',original=dict(titel='Friedrich Schiller, erste Strophe',text=ode),quellen=[]))
faust='Habe nun, ach! Philosophie,\nJuristerei und Medizin,\nUnd leider auch Theologie\nDurchaus studiert, mit heißem Bemühn.\nDa steh ich nun, ich armer Tor!\nUnd bin so klug als wie zuvor.'
w('seiten/faust.json',dict(id='faust',stand='2026-12-25',original=dict(titel='Der Anfang von Fausts Monolog',text=faust),quellen=[]))
