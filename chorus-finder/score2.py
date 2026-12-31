import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
# Scores every song. Run after fetch.py and train2.py; add new songs to rows.json first.
exec(open(W+'train2.py').read().split("\nif __name__=='__main__'")[0])
rows=json.load(open(W+'rows.json')); songs={}
for r in rows:
    k=nrm(r[3])+'|'+nrm(art(r[4])); s=songs.setdefault(k,dict(song=r[3],artist=re.sub(r'\s*\(?\b(Featuring|Feat\.|With|Duet With)\b.*','',r[4]),era=r[1],genres=[],pts=r[7] or 0)); s['genres'].append(r[0])
def length(k,ti,ar=None):
    """The length most lyric files agree on; the chart table's length settles ties."""
    if not os.path.exists(fn(k)): return None,0,False
    d=[f['dur'] for f in json.load(open(fn(k)))['found'] if f['dur'] and 60<f['dur']<900 and not re.search(r'live|remix|karaoke|sped|slowed|instrumental|acoustic|cover|extended',(f['title']+' '+(f['album'] or '')).lower())]
    if not d: return None,0,False
    sp=SP.get(k,(None,))[0]; best=max(d,key=lambda x:(sum(abs(y-x)<=2 for y in d)+(1.5 if sp and abs(sp-x)<=2 else 0),-abs(x-(sp or x)))); return best,sum(abs(y-best)<=2 for y in d)/len(d),bool(sp and abs(sp-best)>3)
def jb(k):
    s=songs[k]; L,share,odd=length(k,s['song']); 
    if not L: return k,L,share,odd,[]
    o=[]
    for p in variants(k,L):
        X,P=feats(p,L,s['song'])
        if X: o.append((X,P))
    return k,L,share,odd,o
if __name__=='__main__':
    z=pickle.load(open(DD+'res2.pkl','rb')); m=params().fit(z['X'],z['Y'],sample_weight=z['w']); mu,sd=z['A'].mean(0),z['A'].std(0)+1e-6; lr=LogisticRegression(alpha=20,max_iter=1000).fit((z['A']-mu)/sd,z['B'])
    held={J[r[0]]['key']:(r[2],float(c),J[r[0]]['dur']) for r,c in zip(z['R'],z['conf'])}   # answers made without having seen that song
    # songs people marked as having no chorus: the score should be low for them
    nc=[t for t in T if t['src']=='mcgill' and not t['ch']]; cn=[]
    for t in nc:
        v=[feats(p,t['dur'],t['title']) for p in variants(t['key'],t['dur'])]; v=[a for a in v if a[0]]
        if v: c,f=summary([m.predict_proba(np.array(x))[:,1] for x,_ in v],v,t['dur']); cn.append(lr.predict_proba((np.array([f])-mu)/sd)[0,1])
    if cn: print('songs with no chorus at all',len(cn),'scored as ready',sum(c>=.9 for c in cn),'median',round(float(np.median(cn)),2))
    with Pool() as pool: O=pool.map(jb,list(songs),chunksize=30)
    out=[]
    for k,L,share,odd,v in O:
        s=dict(songs[k],key=k,length=L,start=None,conf=None,status='',evidence='',why='',ends=None)
        hand=[t for t in G.get(k,[]) if L and abs(t['dur']-L)<=3]
        if v:
            prs=[m.predict_proba(np.array(x))[:,1] for x,_ in v]; c,f=summary(prs,v,L); cf=float(lr.predict_proba((np.array([f])-mu)/sd)[0,1])
            if k in held and abs(held[k][2]-L)<=3: c,cf,_=held[k]
            s.update(start=round(float(c),1),conf=cf,evidence='Timed lyrics'+(f', {len(v)} files' if len(v)>1 else ', 1 file'))
            why=[]
            if odd: why.append('Sources disagree on which recording is the usual one')
            if share<.5: why.append('Many versions of different lengths')
            if len(v)>1 and f[6]<.5: why.append('Lyric files disagree on the timing')
            if f[10]<2: why.append('The picked line never repeats')
            if not f[13]: why.append('The title is never sung')
            if cf<.8 and not why: why.append('No passage clearly stands out as the chorus')
            s['why']='; '.join(why[:2])
            if odd: s['conf']=cf=min(cf,.7)
        elif L is None: s['why']='No timed lyrics found'
        else: s['why']='Too few lyric lines to judge'
        if hand:
            t=hand[0]; ok=v and inside(t,s['start']); long=[c for c in t['merged'] if c[1]-c[0]>=6] or t['merged']
            if ok: s.update(conf=max(s['conf'],.97),evidence='Timed by hand and timed lyrics agree',why='')
            else: s.update(start=round(long[0][0]+.5,1),conf=.88 if v else .9,evidence='Timed by hand',why='Lyrics point to a different spot than the person did' if v else '')
        s['status']='Missing' if s['start'] is None else 'Ready' if s['conf']>=.9 and not (odd) else 'Check' if s['conf']>=.75 else 'Suspect'
        out.append(s)
    json.dump(out,open(W+'scored.json','w')); c=collections.Counter(s['status'] for s in out); print(len(out),c)
    print('expected right among ready %.1f%%'%(100*np.mean([s['conf'] for s in out if s['status']=='Ready'])))
    g=collections.defaultdict(collections.Counter)
    for s in out:
        for x in set(s['genres']): g[x][s['status']]+=1
    for x in g: print(x[:12],dict(g[x]))
    print(collections.Counter(s['why'] for s in out if s['status'] in('Suspect','Missing')).most_common(9))
