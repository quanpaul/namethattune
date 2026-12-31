import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
exec(open(W+'ev.py').read().split("\nif __name__=='__main__'")[0])
exec(open(W+'feat.py').read())
import numpy as np,warnings,sys
warnings.filterwarnings('ignore')
from multiprocessing import Pool
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.model_selection import GroupKFold
def variants(k,dur,tol=2):
    if not os.path.exists(fn(k)): return []
    v=[f for f in json.load(open(fn(k)))['found'] if dur and f['dur'] and abs(f['dur']-dur)<=tol]
    seen=set();o=[]
    for f in sorted(v,key=lambda f:abs(f['dur']-dur)):
        p=parse(f['lrc']); sig=tuple(round(t) for t,_ in p[:12])
        if len(p)>=8 and sig not in seen: seen.add(sig); o.append(p)
    return o[:3]
def job(i):
    t=J[i]; out=[]
    for p in variants(t['key'],t['dur']):
        X,P=feats(p,t['dur'],t['title'])
        if X: out.append((X,P))
    return i,out
def label(t,p):
    if t.get('blocks') and not any(a<=p and p+2<=b for a,b in t['blocks']): return None
    return inside(t,p)
J=[];sk=set()
for t in S:
    if t['src'] in('mcgill','harmonix') and (t['src'],t['key']) not in sk: sk.add((t['src'],t['key'])); J.append(t)
def params(): return HistGradientBoostingClassifier(max_iter=160,learning_rate=.06,max_leaf_nodes=15,min_samples_leaf=40,l2_regularization=2,random_state=0)
if __name__=='__main__':
    with Pool() as pool: V=dict(pool.map(job,range(len(J)),chunksize=20))
    use=[i for i in V if V[i]]; print('truth songs',len(J),'with timed lyrics of the same length',len(use),collections.Counter(J[i]['src'] for i in use),flush=True)
    X=[];Y=[];Gp=[];w=[]
    for i in use:
        for vi,(x,p) in enumerate(V[i]):
            for a,b in zip(x,p):
                y=label(J[i],b)
                if y is None: continue
                X.append(a);Y.append(y);Gp.append(J[i]['key']);w.append(1/len(V[i])/len(x))
    X=np.array(X);Y=np.array(Y);w=np.array(w)*len(w)/sum(w); print(X.shape,'share of lines in a chorus %.2f'%Y.mean())
    keys=sorted(set(Gp)); random.Random(3).shuffle(keys); fold={k:n%6 for n,k in enumerate(keys)}; F=np.array([fold[g] for g in Gp])
    ms=[params().fit(X[F!=f],Y[F!=f],sample_weight=w[F!=f]) for f in range(6)]
    res=[]
    for i in use:
        m=ms[fold.get(J[i]['key'],0)]; pr=[m.predict_proba(np.array(x))[:,1] for x,_ in V[i]]
        j=int(np.argmax(pr[0])); c=V[i][0][1][j]
        sup=[float(max([q for q,pp in zip(pr[v],V[i][v][1]) if abs(pp-c)<=3] or [0])) for v in range(1,len(pr))]
        s=np.sort(pr[0])[::-1]
        res.append(dict(i=i,at=c,p=float(s[0]),top3=float(s[:3].mean()),top6=float(s[:6].mean()),sup=sup,ok=label(J[i],c),src=J[i]['src'],year=None))
    pickle.dump((res,V),open(DD+'res.pkl','wb'))
    R=[r for r in res if r['ok'] is not None]; print('answered',len(R),'right %.1f%%'%(100*np.mean([r['ok'] for r in R])),{s:'%.0f%%'%(100*np.mean([r['ok'] for r in R if r['src']==s])) for s in('mcgill','harmonix')})
    R.sort(key=lambda r:-r['top3'])
    for q in (.2,.4,.5,.6,.7,.8,.9): k=R[:int(q*len(R))]; print('surest %d%%: %.1f%% right  (score>=%.2f)'%(q*100,100*np.mean([r['ok'] for r in k]),k[-1]['top3']))
