import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
exec(open(W+'train.py').read().split("\nif __name__=='__main__'")[0])
from sklearn.linear_model import LogisticRegression
def choose(pr,P):
    """Pick the moment whose surroundings also look like chorus, not a lone spike."""
    P=np.array(P); sm=np.array([np.average(pr[(P>=p-3)&(P<=p+7)],weights=1/(1+abs(P[(P>=p-3)&(P<=p+7)]-p)/3)) for p in P])
    j=int(np.argmax(sm)); return j,sm
def summary(prs,Vi,dur):
    """What we know about one song's pick, for judging how far to trust it."""
    P=Vi[0][1]; j,sm=choose(prs[0],P); c=P[j]; s=np.sort(prs[0])[::-1]
    agree=[]
    for v in range(1,len(prs)):
        q=[a for a,p in zip(prs[v],Vi[v][1]) if abs(p-c)<=3]; agree.append(max(q) if q else 0)
    x=np.array(Vi[0][0][j]); after=[a for a,p in zip(prs[0],P) if c<p<=c+6]; before=[a for a,p in zip(prs[0],P) if c-6<=p<c]
    f=[prs[0][j],sm[j],s[:3].mean(),s[:6].mean(),len(prs),np.mean(agree) if agree else .7,min(agree) if agree else .7,np.mean(after) if after else .5,np.mean(before) if before else .5,x[0],x[1],x[3],x[4],x[22],x[24],x[14],np.mean(prs[0]>.7),x[17]]
    return c,f
def features(K):
    with Pool() as pool: return dict(pool.map(job,K,chunksize=20))
if __name__=='__main__':
    V=features(range(len(J))); use=[i for i in V if V[i]]; print('truth songs',len(J),'with lyrics of the same length',len(use),collections.Counter(J[i]['src'] for i in use),flush=True)
    X=[];Y=[];Gp=[];w=[]
    for i in use:
        for x,p in V[i]:
            for a,b in zip(x,p):
                y=label(J[i],b)
                if y is None: continue
                X.append(a);Y.append(y);Gp.append(J[i]['key']);w.append(1/len(V[i])/len(x))
    X=np.array(X);Y=np.array(Y);w=np.array(w)*len(w)/sum(w)
    keys=sorted(set(Gp)); allr=[]
    for seed in (3,):
        random.Random(seed).shuffle(keys); fold={k:n%8 for n,k in enumerate(keys)}; F=np.array([fold[g] for g in Gp])
        ms=[params().fit(X[F!=f],Y[F!=f],sample_weight=w[F!=f]) for f in range(8)]
        R=[]
        for i in use:
            f=fold.get(J[i]['key'],0); prs=[ms[f].predict_proba(np.array(x))[:,1] for x,_ in V[i]]
            c,ff=summary(prs,V[i],J[i]['dur']); ok=label(J[i],c)
            if ok is not None: R.append((i,f,c,ff,ok))
        print('answered',len(R),'right %.1f%%'%(100*np.mean([r[4] for r in R])),{s:'%.0f%% of %d'%(100*np.mean([r[4] for r in R if J[r[0]]['src']==s]),sum(J[r[0]]['src']==s for r in R)) for s in('mcgill','harmonix')})
        A=np.array([r[3] for r in R]); B_=np.array([r[4] for r in R]); Fo=np.array([r[1] for r in R]); conf=np.zeros(len(R))
        for f in range(8):
            mu,sd=A[Fo!=f].mean(0),A[Fo!=f].std(0)+1e-6; lr=LogisticRegression(alpha=20,max_iter=1000).fit((A[Fo!=f]-mu)/sd,B_[Fo!=f]); conf[Fo==f]=lr.predict_proba((A[Fo==f]-mu)/sd)[:,1]
        o=np.argsort(-conf)
        for q in (.1,.2,.3,.4,.5,.6,.7,.8,1): k=o[:int(q*len(o))]; print('surest %3d%% (%d songs): %.1f%% right, claimed %.1f%%, cutoff %.2f'%(q*100,len(k),100*B_[k].mean(),100*conf[k].mean(),conf[k[-1]]))
    pickle.dump(dict(R=R,conf=conf,X=X,Y=Y,w=w,A=A,B=B_),open(DD+'res2.pkl','wb'))
