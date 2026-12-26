import gzip,re,pickle,sys,os,collections
# Zeichenketten in MySQL-Dumps
S=rb"'((?:[^'\\]|\\.)*)'"
def zeilen(name,muster):
    r=re.compile(muster)
    with gzip.open(name+'.sql.gz','rb') as f:
        for z in f:
            if z[:1]==b'(' or z.startswith(b'INSERT INTO'):
                yield from r.findall(z)
def ent(b):
    return re.sub(rb'\\(.)',rb'\1',b).decode('utf8','replace') if b'\\' in b else b.decode('utf8','replace')
