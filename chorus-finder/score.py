import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
# Combines every clue we have about each song's chorus into one row with a confidence. Rerun after adding songs or evidence.
exec(open(W+'ev.py').read().split("\nif __name__=='__main__'")[0])
rows=json.load(open(W+'rows.json'))
LY=json.load(open(W+'lyric_guess.json')) if os.path.exists(W+'lyric_guess.json') else {}
songs={}
for r in rows:
    k=nrm(r[3])+'|'+nrm(art(r[4])); s=songs.setdefault(k,dict(song=r[3],artist=re.sub(r'\s*\(?\b(Featuring|Feat\.|With|Duet With)\b.*','',r[4]),era=r[1],sets=0)); s['sets']+=1
mm=lambda x:'%d:%02d'%(int(x)//60,int(x)%60)
out=[]
for k,s in songs.items():
    st_=SP.get(k,(None,))[0]; ev=G.get(k,[])
    good=[t for t in ev if st_ and abs(t['dur']-st_)<=3]; ly=LY.get(k)
    row=dict(s,key=k,length=st_,start=None,conf=None,status='No evidence yet',evidence='',why='')
    if ev:
        t=(good or ev)[0]; long=[c for c in t['merged'] if c[1]-c[0]>=6] or t['merged']; row['start']=long[0][0]+.3
        src={'mcgill':'McGill Billboard','harmonix':'Harmonix'}.get(t['src'],'SALAMI'); row['evidence']='Timed by hand ('+src+')'
        if good: row['status']='Ready'; row['conf']=.90
        elif st_: row['status']='Suspect'; row['conf']=.5; row['why']=f"Timed on a {mm(t['dur'])} recording, but the usual one is {mm(st_)}"
        else: row['status']='Suspect'; row['conf']=.6; row['why']='Timed by hand, but the usual recording length is unknown'
    out.append(row)
if __name__=='__main__':
    print(len(out),collections.Counter(r['status'] for r in out)); print([ (r['song'],mm(r['start']),r['why']) for r in out if r['status']=='Suspect'][:8])
    print([ (r['song'],r['artist'],mm(r['start'])) for r in out if r['status']=='Ready'][:15])
    json.dump(out,open(W+'scored.json','w'))
