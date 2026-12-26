"""Die bekanntesten Seiten, die über die Kategorien durchgerutscht sind, mit Zuordnung nach Stichworten."""
from graph import *
sei=pickle.load(open('plan.pkl','rb'))[0]
l=[(sp.get(p,0),p,t) for p,(t,n) in page.items() if t not in sei and n>4000 and sp.get(p,0)>=(58 if p not in geo else 105) and not re.search(r'^(Liste|Nekrolog|\d|Portal|Wikipedia|Wikimedia)|Begriffsklärung|^.$|sprachige_Wikipedia|^(Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonntag|Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember|Eins|Zwei|Drei|Vier|Fünf|Sechs|Sieben|Acht|Neun|Zehn)$',t)]
l.sort(reverse=True);pid={p for _,p,_ in l};kat_=collections.defaultdict(list)
for k,ps in drin.items():
    for p in ps:
        if p in pid: kat_[p].append(k)
PERS=[('spiele','Sportler',r'(Fußball|Tennis|Handball|Basketball|Eishockey|Schwimmer|Ski|Golf|Baseball|Hockey|Volleyball|Cricket|Rugby|Radsport)[\w-]*(spieler|fahrer|rennfahrer|springer|nationalspieler)|Schwimmer|Radsportler|Olympiasieger|Boxer|Leichtath|Sprinter|Wrestler|Rennfahrer|Turner|Sportler|Kampfsportler|NBA-Spieler|Schachspieler|Judoka|trainer'),
('politik','Politiker der Welt',r'Präsident_\(|Premierminister|Regierungschef|Staatspräsident|Ministerpräsident|Politiker|Staatsoberhaupt|Revolutionär|Generalsekretär|Außenminister|First_Lady|Diplomat|Minister_'),
('geschichte','Kaiser, Könige, Päpste',r'^König|Kaiser|Königin|Sultan|Monarch|Herrscher|Prinz|Kalif|Zar|Schah|Großfürst|Herzog|Khan|Emir|Mogul|Dynastie|Pharao'),
('kunst','Schauspieler und Regisseure',r'schauspieler|regisseur|Filmproduzent|Komiker|Model$|Oscar|Fernsehmoderator|Kinderdarsteller'),
('kunst','Bands und Musiker',r'sänger|Rapper|Musiker|Gitarrist|Popmus|Rock|Jazz|Schlagzeuger|DJ|Musikproduzent|Songwriter'),
('kunst','Klassische Musik',r'Komponist|Dirigent|Pianist|Opern|Geiger|Organist'),
('kunst','Maler und Bildhauer',r'Maler|Bildhauer|Architekt|Grafiker|Zeichner|Fotograf|Designer|Künstler'),
('technik','Forscher und Erfinder',r'Physiker|Chemiker|Mathemat|Astronom|Erfinder|Biologe|Informatiker|Ingenieur|Naturforscher|Geologe|Botaniker|Zoologe|Mediziner|Nobelpreisträger_für_(Phy|Che)|Universalgelehrter|Geograph|Paläont|Bakteriologe'),
('natur','Raumfahrt',r'Raumfahrer'),('kultur','Philosophen',r'Philosoph'),('psychologie','Große Psychologen',r'Psycholog|Psychiater|Psychoanalytiker'),
('kultur','Heilige und Religionsstifter',r'Heiliger|Theologe|Prophet|Religionsstifter|Mystiker|Dalai|Bischof|Orden$'),
('kunst','Schriftsteller',r'Autor|Literatur|Lyrik|Schriftsteller|Dramatiker|Dichter|Journalist|Übersetzer'),
('geld','Unternehmer und Investoren',r'Unternehmer|Manager|Ökonom|Investor|Bankier'),('geschichte','Militärs und Feldherren',r'Militärperson|General|Marschall|Admiral|Feldherr'),('geschichte','Entdecker',r'Entdecker|Seefahrer|forscher|Pilot|Bergsteiger'),
('krimi','Terror und Attentate',r'Terror|Mörder|Attentäter|Verbrecher'),('geschichte','Persönlichkeiten',r'.')]
SACH=[('kunst','Filme',r'Filmtitel|Film$|Filmreihe|_Film$'),('kunst','Serien',r'Fernsehserie|Manga|Anime'),('videospiele','Reihen und Figuren',r'Computerspiel'),('kunst','Lieder und Alben',r'^Album|^Lied|Nummer-eins|Nationalhymne'),('kunst','Bücher und Dramen',r'Literarisches_Werk|Literarische_Figur|Roman|Epos|Märchen|Comicfigur|Buch$'),
('spiele','Vereine und Turniere',r'Fußballverein|Fußball-|Olympische|nationalmannschaft|Sportveranstaltung|Weltmeisterschaft|Sportwettbewerb'),('spiele','Sportarten',r'Sportart|sport$'),('spiele','Brett- und Kartenspiele',r'Spiel$|spiel$|Spielzeug'),
('natur','Weltall',r'Sternbild|Astronom|Planet|Mond|Asteroid|Komet|Kosmolog|Galaxie|Stern$|Sonnensystem|Weltraum'),('natur','Raumfahrt',r'Raumfahrt|Raumsonde|Satellit|Rakete'),
('natur','Dinosaurier und Urzeit',r'saurier|Paläont|Geologisches|Fossil|Erdzeit|Stratigraph'),
('genuss','Gewürze, Obst, Zutaten',r'gemüse|Gemüse|Obst|Gewürz|Zutat|Lebensmittel|Getreide|Nuss|Speisepilz|Milchprodukt|Süßware|frucht'),('genuss','Gerichte der Welt',r'Speise$|Speise_|Küche_|_Küche|Gebäck|Backware|Brot'),('genuss','Kaffee, Tee, Erfrischung',r'Getränk'),
('natur','Pflanzen und Pilze',r'gewächse|Pflanz|Baum$|Blume|Pilz|Botanik|Alge|blütler|Nutzpflanze|Holzart|Kraut'),
('natur','Tiere',r'vögel|Vogel|tiere$|Tiere|tier$|Säuge|Insekt|käfer|Falter|fische$|Fisch|Schlange|Haustier|Rasse|rasse|Zoolog|Affen|Primat|Amphib|Reptil|Krebs(tier|e$)|Spinnen|Muscheln|Schneck|Finken|artige$|verwandte$|Nager|Käuze|Enten|Hirsche|Rinder|Ameisen|Bienen|linge$|Paarhufer|Raubtiere'),
('koerper','Krankheiten',r'Krankheit|krankheit|Erkrankung|Infektion|Virus|Syndrom|Symptom|Verletzung|Tumor'),('koerper','Arzneien und Gifte',r'Arzneistoff|Arznei|Gift|Droge'),
('koerper','Organe und Anatomie',r'Anatom|Organ$|Körper|Nerven|Blut|Muskul|Knochen|Haut|Gehirn|Zahn|Sinnes|Physiolog|Drüse|Verdauung'),('koerper','Medizin',r'Medizin|medizin|Therap|Chirurg|Impf|Gesundheit|Pharma|Pflege|Diagnos|Hygiene'),
('koerper','Sexualität',r'Sexual|Geschlecht'),('natur','Evolution, Zellen, Gene',r'biologie|Biologie|Genet|Zell|Evolution|Ökolog|Biochem|Protein|Enzym|Bakter|Mikrob|Virol|Taxonomie|Eukary'),
('psychologie','Gefühle',r'Emotion|Psycholog|Verhalten|Schlaf|Denken'),
('technik','Computer und Internet',r'Informatik|Software|Computer|Internet|Programmier|Betriebssystem|Datei|Website|Netzwerk|World_Wide|Hardware|Kryptolog|Online|Digital|Linux|Browser|Unicode|Zeichen'),
('technik','Mathe',r'Mathemat|Geometrie|Zahl|Algebra|Statistik|Stochastik|Analysis|Vieleck|Polyeder|Trigon|Logik|Kurve|Zahlen'),
('technik','Chemie',r'Chem|chem|verbindung|säure|oxid|Element|Mineral|Metall|Werkstoff|Kunststoff|Legierung|Stoffgruppe|Salz|Schmuckstein|Gestein|Brennstoff|Treibstoff|gas$'),
('technik','Physik',r'Physik|physik|Optik|Mechanik|Elektr|Quanten|Energie|Magnet|Akustik|Licht|Wärme|SI-|Maßeinheit|Messgröße|Farbe'),
('ueberleben','Karte, Kompass, Wetter',r'Wetter|Meteorolog|Klima|Wind|Niederschlag|Navigation|Kartograf|Wolke'),
('natur','Meere, Inseln, Flüsse',r'Meer|Ozean|Hydrolog|Gewässer|Küste|Limnolog'),('natur','Vulkane, Berge, Erde',r'Geolog|Geomorph|Geograph|Boden|Landschaft|Erdbeben|Vulkan|Gebirge|Wald|Biotop'),
('kultur','Götter und Mythen',r'Mytholog|Gottheit|Sage|Fabel'),('kultur','Bibel und heilige Schriften',r'Bibel|Testament|Koran|Schrift_\('),('kultur','Feste, Bräuche, Umgang',r'Fest$|Festtag|Feiertag|^Brauch|brauch$|Gedenktag|Aktionstag|Welttag|Weihnacht|Ritual|Hochzeit|Bestattung'),
('kultur','Religionen und Konfessionen',r'Religi|Islam|Christ|Buddh|Hindu|Jud|Kirche|Theolog|Kloster|Glaube|Gebet|Gott|Liturg|Papst'),('kultur','Philosophische Ideen',r'Philosoph|Ethik|Erkenntnis|Metaphysik'),
('kultur','Kleidung und Mode',r'Kleid|Schuhw|Mode$|Textil|Schmuck$|Frisur'),
('sprache','Sprachen der Welt',r'Einzelsprache|_Sprache$'),('sprache','Sprachfamilien und Schriften',r'Alphabet|Buchstabe|Schriftzeichen|Schrift$|Sprachgruppe'),('sprache','Grammatik und Wandel',r'Sprach|Grammat|Wort|Linguist|Phon|Rhetor|Schreib|Semiotik|Textsorte'),
('waffen','Schwerter, Klingen, Rüstung',r'Waffe|Schwert'),('waffen','Kriegsschiffe und U-Boote',r'Schiff'),('bundeswehr','Ausbildung, Dienst und Recht',r'Militär|Wehr'),
('geschichte','Kriege',r'Krieg|krieg'),('geschichte','Reiche und Epochen',r'Reich|Dynastie|Epoche|Antike|Zeitalter|Jahrhundert|zeit$|Mittelalter|Kolonial|Kultur_\(|Hochkultur|Geschichte|Archäolog|Historisch|Revolution'),
('politik','Ideologien und Staatsformen',r'Politik|politisch|Ideolog|Staats|Herrschaft|Demokrat|Regierung|Verwaltung|Soziale_Bewegung|Partei|Parlament|Menschenrecht'),('europa','Internationale Organisationen',r'Organisation|Vereinte_Nationen|Union'),
('deutschland','Alltagsrecht und Grundrechte',r'Recht|recht|Gesetz|Straf|Vertrag'),
('geld','Unternehmen',r'Unternehmen|Hersteller|Fluggesell|Marke|Bank$'),('geld','Volkswirtschaft und Handel',r'Wirtschaft|wirtschaft|Handel|Geld|Währung|Finanz|Beruf|Arbeit|Steuer|Industrie|Landwirt'),
('kunst','Klassische Musik',r'Musik|musik|instrument|Instrument|Tanz|Oper'),('kunst','Stile und Epochen',r'Kunst|Stil|Malerei|Theater|Literatur|Film|Foto|Medien|Design|Architektur'),('kunst','Bauwerke',r'Bauwerk|Bauform|bau$|Bau$|Gebäude|Schloss|Tempel|Museum|Turm|Brücke|Weltkultur|Raum'),
('autos','Technik im Auto',r'Automobil|Kraftfahrzeug|Fahrrad|Fahrzeug'),('technik','Erfindungen und Maschinen',r'Technik|technik|Maschine|Gerät|gerät|Werkzeug|Eisenbahn|Verkehr|Luftfahrt|Flugzeug|Möbel|Behälter|Messer|Uhr|Papier|Fertigung|Verfahren|Schreibware|Haushalt'),
('europa','Metropolen',r'Hauptstadt|Millionenstadt|^Ort_|Stadt|Metropol|Gemeinde'),('europa','Völker und Regionen',r'Region|Provinz|Land|Staat|Ethnie|Volk|Insel|Kontinent|Gebiet|Bundesstaat|Verwaltungseinheit|Fluss|See|Berg'),
('netz','Plattformen und Netzkultur',r'Netzkultur|Medien|Wiki|Jugend|Subkultur'),('technik','Zeit und Maße',r'Zeit|Kalender|Tag|Monat|Jahr'),
('psychologie','Gruppen und Einfluss',r'Sozi|Gesellschaft|Familie|Bildung|Pädagog|Schul|Kommunikation|Ethnolog|Anthropolog'),('kultur','Grundwissen',r'.')]
aus=collections.defaultdict(list)
for s,p,t in l:
    k=kat_.get(p,[]);pers=any(re.match(r'^(Mann|Frau|Intersexuell|Geboren|Gestorben)',x) for x in k)
    if any('Begriffsklärung' in x for x in k): continue
    q=[x for x in k if not re.match(r'^(Geboren|Gestorben|Mann$|Frau$|Wikipedia)|Namensgeber|_als_Thema|Träger|träger_(des|der)|Orden|Ehren|^Mitglied|Absolvent|Hochschullehrer|Wikimedia|Oberstadt|Person_\(|Namensgeberin|Korporiert|Briefmark',x)]
    L=PERS if pers else SACH;z=collections.Counter()
    for i,(b,r,m) in enumerate(L[:-1]):
        n=sum(1 for x in q if re.search(m,x))
        if n: z[i]=n*(1 if pers else 1)+ (0.9-i/200)
    i=z.most_common(1)[0][0] if z else len(L)-1
    aus[L[i][:2]].append(p)
if __name__=='__main__':
    print(sum(map(len,aus.values())))
    for k,v in sorted(aus.items(),key=lambda x:-len(x[1])): print(k,len(v),[page[p][0] for p in v[:9]])
    pickle.dump(dict(aus),open('bekannt.pkl','wb'))
