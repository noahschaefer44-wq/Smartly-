import pickle,multiprocessing as mp,ziehen
if __name__=='__main__':
    sei,top,_=pickle.load(open('plan.pkl','rb'));da=set()
    for i in range(10): da|={m['t'] for m in pickle.load(open(f'teil/m{i}.pkl','rb'))}
    s=sorted(t for t in sei if t not in da);print(len(s),flush=True)
    with mp.Pool(8) as P: P.map(ziehen.arbeit,[(10+i,s[i*len(s)//8:(i+1)*len(s)//8]) for i in range(8)],1)
