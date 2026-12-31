import os; W=os.path.dirname(os.path.abspath(__file__))+'/'; DD=W+'data/'
import json,random,urllib.parse,sys
from openpyxl import Workbook
from openpyxl.styles import Font,PatternFill,Alignment
from openpyxl.utils import get_column_letter as L
from openpyxl.worksheet.datavalidation import DataValidation
S=json.load(open(W+'scored.json')); random.seed(20261230)
mm=lambda x:None if x is None else '%d:%02d'%(int(x)//60,int(x)%60)
wb=Workbook(); B=Font(bold=True); H=PatternFill('solid',fgColor='FFD9E4')
def head(ws,r,cols,w=None):
    for i,c in enumerate(cols,1): x=ws.cell(r,i,c); x.font=B; x.fill=H; x.alignment=Alignment(wrap_text=True,vertical='top')
    for i,c in enumerate(w or [],1): ws.column_dimensions[L(i)].width=c
def text(ws,r,cols):
    for c in cols: ws.cell(r,c).data_type='s'
def link(s): return 'https://music.apple.com/us/search?term='+urllib.parse.quote_plus(s['song']+' '+s['artist'])
def check(ws,col,n):
    d=DataValidation(type='list',formula1='"Right,Wrong,No chorus"',allow_blank=True); ws.add_data_validation(d); d.add(f'{L(col)}2:{L(col)}{n+1}')
def songs(ws,X,spot=False):
    cols=['Song','Artist','Chorus at','Your check','Confidence','Status']+(['Suspected problem'] if not spot else [])+['Notes','Song length','Evidence','Era','Listen']
    head(ws,1,cols,[34,28,11,13,12,10]+([44] if not spot else [])+[26,12,36,9,14])
    for i,s in enumerate(X,2):
        v=[s['song'],s['artist'],mm(s['start']),None,round(s['conf'],2) if s['conf'] is not None else None,s['status']]+([s['why']] if not spot else [])+[None,mm(s['length']),s['evidence'],s['era'],'Open']
        for j,a in enumerate(v,1): ws.cell(i,j,a)
        text(ws,i,(1,2)); 
        for j in (3,cols.index('Song length')+1):
            if ws.cell(i,j).value: ws.cell(i,j).data_type='s'
        ws.cell(i,5).number_format='0%'; x=ws.cell(i,len(cols)); x.hyperlink=link(s); x.font=Font(color='C21D5E',underline='single')
    ws.freeze_panes='B2'; ws.auto_filter.ref=f'A1:{L(len(cols))}{len(X)+1}'; check(ws,4,len(X))
ready=[s for s in S if s['status']=='Ready']; rest=[s for s in S if s['status']!='Ready']
rest.sort(key=lambda s:({'Check':0,'Suspect':1,'Missing':2}[s['status']],-s['pts'])); ready.sort(key=lambda s:-s['pts'])
a=wb.active; a.title='Summary'; f=wb.create_sheet('Suspected failures'); r=wb.create_sheet('Ready songs'); q=wb.create_sheet('Spot check'); t=wb.create_sheet('Test log')
songs(f,rest); songs(r,ready); pool=[s for s in ready if s['evidence'].startswith('Timed lyrics')]; spot=random.sample(pool,61); songs(q,spot,True)
a['A1']='Where the chorus tracking stands'; a['A1'].font=Font(bold=True,size=14)
head(a,3,['Status','Songs','How often right in testing','What it means']); nF,nR=len(rest)+1,len(ready)+1
D=json.load(open(W+'bands.json'))
for i,(n,sh,m,acc) in enumerate([('Ready','Ready songs','Safe to use on Easy',D['ready']),('Check','Suspected failures','Probably right, worth a listen before using',D['check']),('Suspect','Suspected failures','Likely enough to be wrong that Easy should skip it',D['suspect']),('Missing','Suspected failures','No timed lyrics, so no answer yet',None)],4):
    e=nR if sh=='Ready songs' else nF; a.cell(i,1,n); a.cell(i,2,f"=COUNTIF('{sh}'!$F$2:$F${e},A{i})"); a.cell(i,3,acc); a.cell(i,3).number_format='0%'; a.cell(i,4,m)
a['A8']='Total'; a['B8']='=SUM(B4:B7)'; a['A8'].font=a['B8'].font=B
a['A10']='Spot check of Ready songs'; a['A10'].font=B
for i,(x,y) in enumerate([('Songs to listen to',"=COUNTA('Spot check'!$A$2:$A$62)"),('Checked so far',"=COUNTA('Spot check'!$D$2:$D$62)"),('Marked wrong or no chorus',"=COUNTIF('Spot check'!$D$2:$D$62,\"Wrong\")+COUNTIF('Spot check'!$D$2:$D$62,\"No chorus\")"),('Result','=IF(B13>2,"Fail: raise the bar for Ready",IF(B12<B11,"Not finished","Pass"))')],11): a.cell(i,1,x); a.cell(i,2,y)
a['D11']='61 random Ready songs with 2 or fewer wrong shows, with 95% confidence, that at least 90% of Ready songs are right.'
a['A16']='How it works'; a['A16'].font=B
for i,x in enumerate(['1. Look up timed lyrics that match the length of the usual recording. A different length means different timing.',
 '2. Find passages that come back later in the song, sit where choruses usually sit, and sing the title. A model trained on hand-timed songs scores every line.',
 '3. Pick the safest moment, then score how far to trust it. If two lyric files or a person agree, the score goes up. If they disagree, it goes down.',
 '4. Ready needs 90% or more. Everything else stays in Suspected failures with the reason.',
 '5. For each new batch of songs, repeat steps 1 to 4, then listen to 61 random Ready songs. Three or more wrong means the bar goes up before the batch is used.',
 'Only chorus times are saved here, never lyrics.'],17): a.cell(i,1,x)
for c,w in zip('ABCD',(30,14,26,58)): a.column_dimensions[c].width=w
head(t,1,['Test','What was tried','Songs tested','Right','Percent right','Decision'],[8,62,14,10,14,58])
for i,x in enumerate(json.load(open(W+'testlog.json')),2):
    for j,v in enumerate([i-1]+x[:3],1): t.cell(i,j,v)
    t.cell(i,5,f'=IF(AND(ISNUMBER(C{i}),ISNUMBER(D{i})),D{i}/C{i},"")').number_format='0%'; t.cell(i,6,x[3])
    for j in (2,6): t.cell(i,j).alignment=Alignment(wrap_text=True,vertical='top')
t.freeze_panes='A2'
os.makedirs(W+'out',exist_ok=True)
wb.save(W+'out/chorus-tracker.xlsx')
json.dump([dict(song=s['song'],artist=s['artist'],length=s['length'],chorus=s['start'],confidence=round(s['conf'],3)) for s in S if s['start'] is not None],open(W+'out/chorus-times.json','w'),ensure_ascii=False,indent=0)
print(len(ready),len(rest),wb.sheetnames)
