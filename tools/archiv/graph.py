import pickle,re,collections
page,kat=pickle.load(open('page.pkl','rb'));sp,geo=pickle.load(open('sp.pkl','rb'));unter,drin=pickle.load(open('graph.pkl','rb'))
def baum(wurzel,tiefe=9,nicht=None):
    """alle Seiten unter den Kategorien, breit gesucht"""
    n=re.compile(nicht) if nicht else None
    ges={w:0 for w in wurzel};s=list(wurzel);erg={}
    for k in s:
        for p in drin.get(k,()): erg.setdefault(p,k)
        if ges[k]<tiefe:
            for u in unter.get(k,()):
                if u not in ges and not(n and n.search(u)): ges[u]=ges[k]+1;s.append(u)
    return erg,ges
def rang(p): return sp.get(p,0)*1.0+min(page[p][1],120000)/2500
