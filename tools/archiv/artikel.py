"""Macht aus einem Wikipedia-Artikel im ZIM ruhige Bausteine für die App."""
import re,urllib.parse
from lxml import html as H
WEG=re.compile(r'^(Weblinks|Einzelnachweise|Literatur|Anmerkungen|Fußnoten|Belege|Quellen|Siehe auch|Nachweise|Literatur und Quellen|Quellen und Literatur|Einzelbelege|Diskografie|Filmografie|Filmografie \(Auswahl\)|Weiterführende Literatur|Bildergalerie|Galerie|Commons|Referenzen|Schriften|Schriften \(Auswahl\)|Veröffentlichungen|Synchronisation|Medien|Trivia und Quellen)$')
KL=re.compile(r'(^|\s)(navbox|NavFrame|toc|reference|references|mw-editsection|noprint|metadata|hauptartikel|sisterproject|Vorlage_|vorlage|error|mw-empty-elt|navigation-not-searchable|normdaten|listenhinweis|coordinates|audio|mw-ref)',re.I)
GR={'alpha':'α','beta':'β','gamma':'γ','delta':'δ','Delta':'Δ','epsilon':'ε','varepsilon':'ε','lambda':'λ','mu':'μ','nu':'ν','pi':'π','rho':'ρ','sigma':'σ','Sigma':'Σ','tau':'τ','phi':'φ','varphi':'φ','psi':'ψ','Psi':'Ψ','omega':'ω','Omega':'Ω','theta':'θ','eta':'η','cdot':'·','times':'×','pm':'±','leq':'≤','le':'≤','geq':'≥','ge':'≥','neq':'≠','ne':'≠','approx':'≈','infty':'∞','partial':'∂','nabla':'∇','hbar':'ħ','rightarrow':'→','to':'→','Rightarrow':'⇒','sum':'∑','int':'∫','prod':'∏','in':'∈','ldots':'…','dots':'…','cdots':'⋯','circ':'°','quad':' ','sqrt':'√','equiv':'≡','sim':'~','propto':'∝','forall':'∀','exists':'∃','land':'∧','lor':'∨','neg':'¬','subset':'⊂','cup':'∪','cap':'∩','mathbb':'','ell':'ℓ'}
HO=str.maketrans('0123456789+-=()n','⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻⁼⁽⁾ⁿ');TI=str.maketrans('0123456789+-=()','₀₁₂₃₄₅₆₇₈₉₊₋₌₍₎')
def tex(s):
    s=re.sub(r'^\{\\displaystyle(.*)\}$',r'\1',s.strip(),flags=re.S)
    for _ in range(3): s=re.sub(r'\\[dt]?frac\s*\{([^{}]*)\}\s*\{([^{}]*)\}',r'(\1)/(\2)',s)
    s=re.sub(r'\((\w{1,4})\)/',r'\1/',s);s=re.sub(r'/\((\w{1,4})\)',r'/\1',s)
    s=re.sub(r'\\(mathrm|text|operatorname|mathbf|vec|hat|bar|dot|left|right|overline|mathcal|textstyle|rm|bf|,|;|!|:|big|Big)\b?','',s)
    s=re.sub(r'\\([A-Za-z]+)',lambda m:GR.get(m[1],m[1]),s)
    s=re.sub(r'\^\{([0-9+\-n]+)\}|\^([0-9n])',lambda m:(m[1] or m[2]).translate(HO),s);s=re.sub(r'_\{([0-9+\-]+)\}|_([0-9])',lambda m:(m[1] or m[2]).translate(TI),s)
    return re.sub(r'\s+',' ',s.replace('{','').replace('}','').replace('\\',' ').replace('&','')).strip()
def sauber(s):
    s=s.replace('\xad','').replace('\u200b','').replace('\u2060','').replace('\xa0',' ')
    s=re.sub(r'\s+',' ',s);s=re.sub(r' ([,.;:!?)])',r'\1',s);s=re.sub(r'\( ?([;,] ?)*','(',s);return re.sub(r'\(\s*\)','',s).replace('  ',' ').strip()
def text(e): return sauber(e.text_content())
def vorbereiten(wurzel):
    for x in list(wurzel.iter('style','script','link','meta')): weg(x)
    for x in list(wurzel.iter('sup')):
        c=x.get('class') or ''
        if 'reference' in c or 'mw-ref' in c or re.fullmatch(r'\s*\[.*\]\s*',x.text_content() or '',re.S): weg(x)
        else:
            t=(x.text_content() or '').strip()
            if re.fullmatch(r'[0-9+\-=()n−]{1,5}',t): ersetze(x,t.replace('−','-').translate(HO))
    for x in list(wurzel.iter('sub')):
        t=(x.text_content() or '').strip()
        if re.fullmatch(r'[0-9+\-=()]{1,5}',t): ersetze(x,t.translate(TI))
    for x in list(wurzel.xpath('.//*[contains(@class,"mwe-math-element")]')):
        im=x.xpath('.//img[@alt]|.//math[@alttext]')
        ersetze(x,' '+tex(im[0].get('alt') or im[0].get('alttext') or '')+' ' if im else '')
    for x in list(wurzel.iter('math')): ersetze(x,tex(x.get('alttext') or ''))
    for x in list(wurzel.iter('br')): x.tail='\n'+(x.tail or '')
    for x in list(wurzel.xpath('.//*[@class]')):
        if x.tag in('table','tr','td','th','tbody','section','figure'):
            if KL.search(x.get('class')) and x.tag=='table' and 'infobox' not in x.get('class'): weg(x)
        elif KL.search(x.get('class')): weg(x)
    for x in list(wurzel.xpath('.//*[contains(translate(@style," ",""),"display:none")]')): weg(x)
def weg(x):
    p=x.getparent()
    if p is not None: ersetze(x,'')
def ersetze(x,t):
    p=x.getparent()
    if p is None:return
    t=t+(x.tail or '');v=x.getprevious()
    if v is not None: v.tail=(v.tail or '')+t
    else: p.text=(p.text or '')+t
    p.remove(x)
def bildname(src): return urllib.parse.unquote(urllib.parse.unquote(src.rsplit('/',1)[-1]))
SCHLECHT=re.compile(r'(Flag_of|Flagge|Wappen|Icon|icon|Symbol_|Nuvola|Crystal|Commons-logo|Disambig|Qsicon|Loudspeaker|Gnome|Pictogram|Stern_\d|_Stern|blank|Signature|Unterschrift|Increase|Decrease|Steady|Crashtest|Smiley)')
def bild(im):
    try: w,h=int(im.get('width') or 0),int(im.get('height') or 0)
    except ValueError: return None
    s=im.get('src') or ''
    if w<110 or h<70 or w/h>4 or SCHLECHT.search(s): return None
    return urllib.parse.unquote(s[2:] if s.startswith('./') else s),bildname(s),w,h
def zerlege(h,maxbild=5,links=None):
    d=H.fromstring(h);w=d.xpath('//div[contains(@class,"mw-parser-output")]')
    if not w:return None
    w=w[0];titel=text(d.xpath('//h1')[0]);vorbereiten(w)
    steck=[];bilder=[];gesehen=set();bl=[];rel={}
    def nimm(im,unter='',box=False):
        b=bild(im)
        if not b or b[1] in gesehen: return None
        gesehen.add(b[1])
        if len(bilder)>=maxbild: return None
        bilder.append([b[0],b[1],unter[:260],b[2],b[3]]);return len(bilder)-1
    # Steckbrief
    boxen=[t for t in w.iter('table') if re.search(r'infobox|taxobox',t.get('class') or '',re.I)]
    if not boxen:
        boxen=[t for t in w.iter('table') if re.search(r'float-?right',(t.get('class') or '')+(t.get('style') or '').replace(' ','').replace('float:right','float-right'))][:1]
    for t in boxen[:1]:
        for im in t.iter('img'):
            z=im.getparent()
            while z is not None and z.tag not in('td','th','div'): z=z.getparent()
            nimm(im,re.sub(r'^Bild(?=[A-ZÄÖÜ])','',text(z)[:140]) if z is not None and z.tag!='table' else '',True)
            if len(bilder)>=2:break
        for r in t.iter('tr'):
            c=[x for x in r if x.tag in('td','th')]
            if len(c)==2 and (c[1].get('colspan') or '1')=='1':
                a=text(c[0]).rstrip(':');b=[sauber(z) for z in c[1].text_content().split('\n')];b=', '.join(x for x in b if x);b=re.sub(r': ?, ?',': ',b)
                if a and b and len(a)<48 and not re.search(r'\bimg\b|Website|^Logo|ISIN|Koordinaten|Kfz-Kennz|Webpräsenz|OSM|DNB|IMDb',a): steck.append([a,b[:220]])
    for t in boxen: weg(t)
    aus=False;stufe=9
    def liste(e): 
        r=[]
        for li in e:
            if li.tag=='li':
                x=text(li)
                if x: r.append(x[:500])
        return r
    def geh(e):
        nonlocal aus,stufe
        for k in list(e):
            if not isinstance(k.tag,str): continue
            t=k.tag;c=k.get('class') or ''
            if t in('h2','h3','h4','h5'):
                x=text(k);n=int(t[1])
                if n<=stufe or not aus: aus=bool(WEG.match(x));stufe=n if aus else 9
                if not aus and x: bl.append(['h',min(n,3)-1,x])
                continue
            if aus and t!='section' and 'mw-heading' not in c: continue
            if t=='p':
                x=text(k)
                if len(x)>2: bl.append(['p',x])
            elif t in('ul','ol','dl'):
                if 'gallery' in c:
                    for im in k.iter('img'):
                        li=im
                        while li is not None and li.tag!='li': li=li.getparent()
                        i=nimm(im,text(li) if li is not None else '')
                        if i is not None: bl.append(['b',i])
                    continue
                if t=='dl':
                    for x in k.iterchildren('dt','dd'):
                        y=text(x)
                        if y: bl.append(['p',y])
                else:
                    r=liste(k)
                    if r: bl.append(['l',r[:60]])
            elif t=='figure' or 'thumb' in c.split():
                cap=k.xpath('.//figcaption|.//*[contains(@class,"thumbcaption")]');cap=text(cap[0]) if cap else ''
                for im in list(k.iter('img'))[:3]:
                    i=nimm(im,cap)
                    if i is not None: bl.append(['b',i])
            elif t=='blockquote':
                x=text(k)
                if x: bl.append(['z',x])
            elif t=='table':
                zeilen=[]
                for r in k.iter('tr'):
                    z=[text(x)[:160] for x in r if x.tag in('td','th')]
                    if any(z): zeilen.append(z)
                if len(zeilen)>1 and max(map(len,zeilen))<=7 and 1<max(map(len,zeilen)) and sum(len(x) for z in zeilen for x in z)<9000: bl.append(['t',zeilen[:40]])
            elif t in('section','div','center','span','small','i','b'): geh(k)
    geh(w)
    if links is not None:
        for a in w.iter('a'):
            x=a.get('href') or ''
            if x and not x.startswith(('http','#','./_','mailto')): links.append(urllib.parse.unquote(x.split('#')[0]))
    # leere Überschriften fallen weg
    aufg=[]
    for i,b in enumerate(bl):
        if b[0]=='h':
            n=next((x for x in bl[i+1:] if x[0]!='h' or x[1]<=b[1]),None)
            if n is None or n[0]=='h': continue
        aufg.append(b)
    return dict(titel=titel,steck=steck[:26],bilder=bilder,bl=aufg)
if __name__=='__main__':
    import sys,json
    from libzim.reader import Archive
    a=Archive('de.zim')
    for t in sys.argv[1:]:
        r=zerlege(bytes(a.get_entry_by_path(t).get_item().content).decode(),6)
        print(json.dumps(r,ensure_ascii=False)[:3500]);print()
