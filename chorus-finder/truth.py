import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
import csv,re,glob,json,os,collections
D=DD+'struct/'
def nrm(s): return re.sub(r'[^a-z0-9]','',re.sub(r'\(.*?\)|\[.*?\]','',s.lower().replace('&','and')))
def art(a): return re.sub(r'^(the|a) ','',re.split(r' (?:featuring|feat\.?|ft\.?|with|&|and|x) |,|/|;',a.lower())[0].strip())
T=[]
def add(src,title,artist,secs,end,extra=None):
    ch=[(a,b) for l,a,b in secs if re.search('chorus|refrain',l) and not re.search('pre|inst',l)]
    T.append(dict(src=src,title=title,artist=artist,dur=end,ch=ch,secs=secs,key=nrm(title)+'|'+nrm(art(artist)),x=extra))
def close(ev,end): return [(l,a,(ev[i+1][1] if i+1<len(ev) else end)) for i,(l,a) in enumerate(ev)]
for r in csv.DictReader(open(D+'harmonixset/dataset/metadata.csv')):
    ev=[l.split(None,1) for l in open(D+'harmonixset/dataset/segments/'+r['File']+'.txt')]
    ev=[(b.strip().lower(),float(a)) for a,b in ev]; add('harmonix',r['Title'],r['Artist'],close(ev,ev[-1][1]),ev[-1][1],r['File'])
for d in sorted(glob.glob(D+'billboardcorpus/McGill-Billboard/*')):
    f=d+'/salami_chords.txt'
    if not os.path.exists(f): continue
    t=open(f,encoding='utf8').read(); ti=re.search('# title: (.*)',t)[1]; ar=re.search('# artist: (.*)',t)[1]
    ev=[]; cur='';end=0
    for l in t.splitlines():
        m=re.match(r'([\d.]+)\t(.*)',l)
        if not m: continue
        s=float(m[1]); end=max(end,s); b=m[2]
        lab=[x.strip().lower() for x in b.split('|')[0].split(',') if x.strip()]
        lab=[x for x in lab if not re.fullmatch(r"[a-z]'*",x) and not x.startswith('(')]
        lab=[x for x in lab if x not in('fadein','fadeout','fade in','fade out')]
        if lab: cur=lab[0]
        elif re.match(r"[A-Z]'*,",b): cur='unlabelled'
        ev.append((cur,s))
    if ev: add('mcgill',ti,ar,close(ev,end),end,d[-4:])
for r in csv.DictReader(open(D+'salami-data-public/metadata/metadata.csv')):
    if r['CLASS']!='popular': continue
    for n in '12':
        f=D+f"salami-data-public/annotations/{r['SONG_ID']}/parsed/textfile{n}_functions.txt"
        if os.path.exists(f):
            ev=[l.split('\t') for l in open(f) if '\t' in l]; ev=[(b.strip().lower(),float(a)) for a,b in ev]
            if ev: add('salami'+n,r['SONG_TITLE'].replace('_',' '),r['ARTIST'].replace('_',' '),close(ev,ev[-1][1]),ev[-1][1],r['SONG_ID'])
if __name__=='__main__':
    print(collections.Counter(t['src'] for t in T)); print('with chorus',collections.Counter(t['src'] for t in T if t['ch']))
    rows=json.load(open(W+'rows.json')); L={}
    for r in rows: L.setdefault(nrm(r[3])+'|'+nrm(art(r[4])),(r[3],r[4]))
    by=collections.defaultdict(list)
    for t in T:
        if t['ch']: by[t['key']].append(t)
    m=[k for k in L if k in by]; print('list songs',len(L),'matched',len(m), 'with 2+',sum(len({t["src"] for t in by[k]})>1 for k in m))
    multi=[(k,by[k]) for k in by if len({t['src'] for t in by[k]})>1]; print('songs in 2+ sets',len(multi)); 
    for k,v in multi[:12]: print(k,[(t['src'],round(t['dur']),[round(a) for a,b in t['ch']][:4]) for t in v])
