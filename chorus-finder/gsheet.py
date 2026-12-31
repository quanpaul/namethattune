import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; os.makedirs(W+'out',exist_ok=True)
import json,random,urllib.parse,collections,re,sys
sys.argv=['x']; exec(open(W+'ev.py').read().split("\nif __name__=='__main__'")[0])
from openpyxl import Workbook
from openpyxl.styles import Font,PatternFill,Alignment
from openpyxl.utils import get_column_letter as L
from openpyxl.worksheet.datavalidation import DataValidation
rows=json.load(open(W+'rows.json')); S={s['key']:s for s in json.load(open(W+'scored.json'))}; old=json.load(open(W+'testlog.json')); D=json.load(open(W+'bands.json'))
mm=lambda x:None if x is None else '%d:%02d'%(int(x)//60,int(x)%60)
g=collections.OrderedDict()
for r in rows:
    k=nrm(r[3])+'|'+nrm(art(r[4])); q=g.setdefault(k,dict(ge=[],er=[],y=r[5],src=r[8]))
    if r[0] not in q['ge']: q['ge'].append(r[0])
    if r[1] not in q['er']: q['er'].append(r[1])
wb=Workbook(); F='Arial'; H=PatternFill('solid',fgColor='FFC21D5E')
def cell(ws,r,c,v,**k):
    x=ws.cell(r,c,v); x.font=Font(name=F,size=10,**k); x.alignment=Alignment(vertical='top')
    if isinstance(v,str) and not v.startswith('=') : x.data_type='s'
    return x
def head(ws,r,cols,w):
    for i,(c,z) in enumerate(zip(cols,w),1):
        x=cell(ws,r,i,c,bold=True,color='FFFFFFFF'); x.fill=H; x.alignment=Alignment(wrap_text=True,vertical='center'); ws.column_dimensions[L(i)].width=z
def tick(ws,c,n):
    d=DataValidation(type='list',formula1='"Right,Wrong,No chorus"',allow_blank=True); ws.add_data_validation(d); d.add(f'{c}2:{c}{n}')
url=lambda s:'https://music.apple.com/us/search?term='+urllib.parse.quote_plus(s['song']+' '+s['artist'])
a=wb.active; a.title='Summary'; q=wb.create_sheet('Songs'); f=wb.create_sheet('Suspected failures'); p=wb.create_sheet('Spot check'); t=wb.create_sheet('Test log'); h=wb.create_sheet('Song check process')
cols=['Song','Artist','Chorus at','Status','Confidence','Suspected problem','Your check','Notes','Genres','Era','Year','Song length','Evidence','Listed because','Listen']; wd=[34,26,10,10,12,40,13,28,36,13,8,10,32,16,9]
head(q,1,cols,wd); songs=sorted(S.values(),key=lambda s:(s['artist'].lower().removeprefix('the '),s['song'].lower())); n=len(songs)+1
for i,s in enumerate(songs,2):
    z=g[s['key']]; v=[s['song'],s['artist'],mm(s['start']),s['status'],None if s['conf'] is None else round(s['conf'],3),s['why'] or ('No clear problem, but the score is under 90%' if s['status']=='Check' else ''),None,None,', '.join(x.replace(' Only (All Genres)','') for x in z['ge']),', '.join(z['er']),z['y'] or None,mm(s['length']),s['evidence'],z['src'],None]
    if s['status']=='Ready': v[5]=''
    for j,y in enumerate(v,1):
        if y not in(None,''): cell(q,i,j,y).number_format='0.0%' if j==5 else '@' if j in(3,12) else 'General'
    x=cell(q,i,15,'Open',color='FF1155CC',underline='single'); x.hyperlink=url(s); x.font=Font(name=F,size=10,color='FF1155CC',underline='single')
q.freeze_panes='B2'; q.auto_filter.ref=f'A1:O{n}'; tick(q,'G',5000)
head(f,1,cols[:14],wd[:14]); cell(f,2,1,'=FILTER(Songs!A2:N5000,Songs!D2:D5000<>"Ready",Songs!A2:A5000<>"")'); f.freeze_panes='B2'
random.seed(20261230); ready=sorted([s for s in S.values() if s['status']=='Ready' and s['evidence'].startswith('Timed lyrics')],key=lambda s:s['key'])
old_spot=json.load(open(W+'spot.json')); sp=[S[k] for k in old_spot]
head(p,1,['Song','Artist','Chorus at','Your check','Notes','Song length','Listen'],[34,28,10,13,34,10,9])
for i,s in enumerate(sp,2):
    for j,y in enumerate([s['song'],s['artist'],mm(s['start']),None,None,mm(s['length'])],1):
        if y: cell(p,i,j,y)
    x=cell(p,i,7,'Open'); x.hyperlink=url(s); x.font=Font(name=F,size=10,color='FF1155CC',underline='single')
p.freeze_panes='B2'; tick(p,'D',62)
head(t,1,['Date','What was tried','Songs tested','Right','Percent right','Decision'],[12,60,14,10,14,56])
for i,x in enumerate(old,2):
    for j,y in enumerate(['2026-12-30']+x[:3],1): cell(t,i,j,y)
    cell(t,i,5,f'=IF(C{i}=0,"",D{i}/C{i})').number_format='0%'; cell(t,i,6,x[3])
    for j in(2,6): t.cell(i,j).alignment=Alignment(wrap_text=True,vertical='top')
t.freeze_panes='A2'
cell(a,1,1,'Name That Tune: songs and chorus times',bold=True).font=Font(name=F,size=14,bold=True)
head(a,3,['Status','Songs','Right in testing','How the app uses it'],[34,12,16,78])
row={r[0][:18]:i for i,r in enumerate(old,2)}
ti={'Ready':7,'Check':8,'Suspect':9}
for i,(x,m) in enumerate([('Ready','Easy plays these first.'),('Check','Easy only uses these when a genre and era have too few Ready songs.'),('Suspect','No chorus time in the app. Easy skips the song, or plays its start if the mix is very small.'),('Missing','No timed lyrics found, so there is no answer yet. Handled like Suspect.')],4):
    cell(a,i,1,x); cell(a,i,2,f'=COUNTIF(Songs!$D$2:$D$5000,A{i})'); cell(a,i,4,m)
    if x in ti: cell(a,i,3,f"='Test log'!E{ti[x]}").number_format='0%'
cell(a,8,1,'Total',bold=True); cell(a,8,2,'=SUM(B4:B7)',bold=True)
cell(a,10,1,'Spot check',bold=True)
for i,(x,y) in enumerate([('Songs to listen to',"=COUNTA('Spot check'!A2:A62)"),('Checked so far',"=COUNTA('Spot check'!D2:D62)"),('Marked Wrong or No chorus',"=COUNTIF('Spot check'!D2:D62,\"Wrong\")+COUNTIF('Spot check'!D2:D62,\"No chorus\")"),('Most misses allowed',2),('Result','=IF(B13>B14,"Fail: raise the bar for Ready",IF(B12<B11,"Not finished","Pass"))')],11): cell(a,i,1,x); cell(a,i,2,y)
cell(a,14,4,'With 61 random songs, 2 or fewer misses means at least 90% of Ready songs are right, with 95% confidence.')
cell(a,17,1,'Times were last worked out'); cell(a,17,2,'2026-12-30')
head(h,1,['Step','What to do','Where'],[8,96,44])
P=[('Add the new songs to the list with title, artist, genre and era.','Songs tab, rows.json and hits.json'),
('Look up timed lyrics for each song on lrclib.net. Keep the lyrics off this sheet and out of GitHub, because they are copyrighted.','fetch.py'),
('Find the usual recording by the length most lyric files agree on. A different length means different timing.','score2.py'),
('Score every line with the model trained on songs people timed by hand. It looks for lines that repeat, sit where choruses usually sit, and sing the title.','score2.py'),
('Compare the sources. Two lyric files or a hand timing that agree raise the score. Disagreement lowers it.','score2.py'),
('Set the status. Ready is 90% or more, Check is 75 to 90%, Suspect is under 75%, Missing has no timed lyrics.','Songs tab, Status'),
('Listen to 61 random new Ready songs and mark each one. Three or more misses means the bar for Ready goes up, and a new sample is drawn.','Spot check tab'),
('Work through Suspected failures when there is time, starting with Check. A song marked Right can move to Ready.','Suspected failures tab, marks go on the Songs tab'),
('Export the times to the app and rebuild it.','export.py'),
('Log any new test or change to the method, including ideas that fail.','Test log tab')]
for i,(x,y) in enumerate(P,2):
    cell(h,i,1,i-1); cell(h,i,2,x).alignment=Alignment(wrap_text=True,vertical='top'); cell(h,i,3,y).alignment=Alignment(wrap_text=True,vertical='top')
cell(h,13,2,'Scripts and technical notes:'); x=cell(h,14,2,'https://github.com/quanpaul/namethattune/tree/ios-app/chorus-finder'); x.hyperlink=x.value
wb.save(''+W+'out/songs-and-choruses.xlsx'); print(n-1,wb.sheetnames)
