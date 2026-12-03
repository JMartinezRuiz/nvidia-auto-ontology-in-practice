"""Native SVG illustrations, sourced from this dossier's CSVs. No image generation."""
from pathlib import Path
import csv
from collections import Counter
from xml.sax.saxutils import escape as E
r=Path(__file__).resolve().parents[1]

def csvr(f):
    with (r/f).open(newline='') as i:return list(csv.DictReader(i))

class Graphic:
    def __init__(self,fn,title,subtitle,h):
        self.p=r/'visuals'/fn
        self.b=[f'<svg xmlns="http://www.w3.org/2000/svg" width="900" height="{h}" viewBox="0 0 900 {h}" role="img" aria-labelledby="title"><title id="title">{E(title)}</title>','<g font-family="system-ui,-apple-system,sans-serif">']
        self.box(0,0,900,h,'#f4f7f9',radius=16)
        self.txt(35,48,title,31,700);self.txt(36,76,subtitle,15,color='#40576a')
    def box(self,x,y,w,h,c,stroke='none',radius=0):
        self.b.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{radius}" fill="{c}" stroke="{stroke}"/>')
    def txt(self,x,y,s,size=17,weight=400,color='#172e40',anchor='start'):
        self.b.append(f'<text x="{x}" y="{y}" font-size="{size}" font-weight="{weight}" fill="{color}" text-anchor="{anchor}">{E(s)}</text>')
    def save(self):
        self.p.write_text('\n'.join(self.b+['</g></svg>','']))
g=Graphic('01-inventory.svg','42 service instances, not 42 apps','Actual model result  |  Independent count  |  Synthetic snapshot',400)
p=Counter()
for row in csvr('01-inventory/breakdown-by-environment-and-state.csv'):p[row['environment_id']]+=int(row['instances'])
for i,key in enumerate(('production','preproduction','development','recovery')):
    y=112+55*i
    g.txt(36,y+24,key.title(),16,650)
    g.box(206,y+4,495,24,'#e6edf0',radius=5);g.box(206,y+4,p[key]*25,24,'#28756c',radius=5)
    g.txt(718,y+24,str(p[key]),18,750)
g.txt(36,363,'All environments and states. The portfolio contains 22 applications.',14,color='#40576a')
g.save()
g=Graphic('02-reconciliation.svg','Same labels, four different decisions','Latest active production images at Dec 2, 2026 12:00 UTC. All identifiers are synthetic.',419)
reco={i['hostname']:i for i in csvr('02-reconciliation/control-result.csv')}
hints={'harbor-array-01':'Two serials; physical slots A and B',
       'ledger-array-02':'Two CI links to the same physical serial',
       'reserve-array-04':'One confirmed match; second unmatched',
       'shield-array-03':'Same source/serial; new firmware and identity'}
g.txt(50,117,'GROUP',12,750);g.txt(223,117,'INDEPENDENT EVIDENCE',12,750);g.txt(652,117,'DISPOSITION',12,750)
for i,(key,row) in enumerate(reco.items()):
    y=130+i*55
    g.box(34,y,830,49,'#ffffff','#d7e4e8',7)
    g.txt(50,y+31,key.split('-')[0].title(),16,700)
    g.txt(223,y+31,hints[key],15)
    g.txt(652,y+31,row['recommendation'].title(),15,700,'#0e665c')
g.txt(36,386,'Illustration of the deterministic control. No records were merged.',14,color='#40576a');g.save()
g=Graphic('03-replacement.svg','Same slot, different physical history','Sequence view, not to scale. Deterministic isolated control only; no model run.',429)
for i,row in enumerate(csvr('03-replacement-control/reproduced-control.csv')):
    y=111+138*i
    g.box(34,y,832,126,'#fff','#d7e4e8',7)
    g.txt(51,y+28,row['hostname'].split('-')[0].title(),19,750)
    g.txt(51,y+54,row['ne_code']+' · slot '+row['slot'],13,550)
    g.txt(245,y+30,'EARLIER CAPTURE',11,750)
    g.txt(245,y+54,row['old_serial']+' / '+row['old_identity'],15,700)
    g.txt(245,y+75,row['before_at'].replace('T',' ').replace('Z',' UTC'),12)
    g.txt(442,y+30,'CHANGE RECORD',11,750)
    g.txt(442,y+54,(row['change_ref']+' completed') if row['change_ref'] else 'No hardware change',15,700)
    g.txt(442,y+75,'Old retired / new in service' if row['change_ref'] else 'Same physical asset',12)
    g.txt(663,y+30,'LATER CAPTURE',11,750)
    g.txt(663,y+54,row['new_serial']+' / '+row['new_identity'],15,700)
    g.txt(663,y+75,row['after_at'].replace('T',' ').replace('Z',' UTC'),12)
    g.txt(245,y+104,row['disposition'].capitalize(),14,750,'#0e665c')
g.save()
