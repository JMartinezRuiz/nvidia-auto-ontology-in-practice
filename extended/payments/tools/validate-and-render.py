"""Read preserved runs + fresh SQL exports; generate figures, assertions and manifest.
No network, no model call; only stdlib.
"""
import csv
from collections import Counter, defaultdict
from datetime import datetime
import hashlib, html, json
from pathlib import Path
R=Path(__file__).resolve().parent.parent
W=R/'01-weekly-swift'
M=R/'02-monthly-audit'
P=R/'03-partial-returns'
def rows(d, name): return list(csv.DictReader((d/'raw'/name).open()))
def obj(d,name): return json.loads((d/'raw'/name).read_text())
def write(d, name, data):
    assert data
    with (d/'raw'/name).open('w',newline='') as f:
        w=csv.DictWriter(f,list(data[0]),lineterminator="\n");w.writeheader();w.writerows(data)
def numrows(items, keys, intcols):
    return sorted(tuple(int(r[k]) if k in intcols else r[k] for k in keys) for r in items)
def eq(items, keys, intcols):
    norm=[numrows(r,keys,intcols) for r in items]
    assert all(r==norm[0] for r in norm),norm
def dt(s): return datetime.fromisoformat(s)
weekly=rows(W,'order-level-control.csv')
unique={(r['order_id'],r['direction']) for r in weekly}
assert len(unique)==len(weekly)
inside=lambda d:'2026-11-23'<=d<'2026-11-30'
true=[r for r in weekly if inside(r['activity_date_et'])]
weekly_counts=Counter((r['message_type'],r['direction']) for r in true)
weekly_family=Counter((r['family'],r['direction']) for r in true)
weekly_control=[dict(type=t,direction=d,payment_count=n) for (t,d),n in sorted(weekly_counts.items())]
eq([weekly_control,rows(W,'versioned-result-rows.csv'),obj(W,'payments-9.json')['rows'],rows(W,'generated-sql-reexecution.csv')],('type','direction','payment_count'),{'payment_count'})
weekly_mismatch=[r for r in weekly if r['direction']=='received' and inside(r['activity_date_et'])!=inside(r['intake_date_et'])]
assert not weekly_mismatch
write(W,'independent-aggregate.csv',weekly_control)
daily=Counter((r['activity_date_et'],r['family'],r['direction']) for r in true)
write(W,'daily-family-control.csv',[dict(day_et=d,family=t,direction=k,payment_count=n) for (d,t,k),n in sorted(daily.items())])
family_table=[dict(type=t,received=weekly_family[t,'received'],sent=weekly_family[t,'sent'],total=weekly_family[t,'received']+weekly_family[t,'sent']) for t in sorted({r['family'] for r in true})]
write(W,'family-pivot.csv',family_table)
month=rows(M,'order-level-control.csv')
assert len({r['order_id'] for r in month})==len(month)
month_counts=Counter((r['activity_date_et'][:7],r['rail'],r['direction']) for r in month)
month_daily=Counter((r['activity_date_et'],r['rail'],r['direction']) for r in month)
write(M,'daily-rail-control.csv',[dict(day_et=d,rail=t,direction=k,payment_count=n) for (d,t,k),n in sorted(month_daily.items())])
monthly=[]
for mo,rail in sorted({(m,t) for m,t,k in month_counts}):
    r,s=[month_counts[mo,rail,k] for k in ('received','sent')]
    monthly.append(dict(month=mo,rail=rail,received=r,sent=s,total=r+s))
eq([monthly,rows(M,'raw-control.csv'),rows(M,'view-control.csv'),obj(M,'model-run-repo-export.json')['model_rows'],rows(M,'generated-sql-reexecution.csv')],('month','rail','received','sent','total'),{'received','sent','total'})
month_shift=[r for r in month if r['activity_date_et'][:7]!=r['intake_date_et'][:7]]
assert month_shift
write(M,'cross-month-clock-differences.csv',month_shift)
write(M,'independent-order-aggregate.csv',monthly)
docs=rows(P,'qualified-documents-control.csv')
pgroup=defaultdict(list)
for r in docs:
    assert r['first_business_status']=='SETTLEMENT_REPORTED' and dt(r['dispatch_at'])<dt(r['first_business_at'])<dt(r['return_receipt_at'])
    assert all(d < dt(r['earliest_qualifying_dispatch_at']) for d in map(dt,r['prior_open_report_instants'].strip('{}').replace('"','').split(',')))
    pgroup[r['icn'],r['currency']].append(r)
returned=[]
for (icn,curr),group in sorted(pgroup.items()):
    a=group[0]
    assert len({r['return_id'] for r in group})==len(group)
    principal=int(a['principal_minor_units']); total=sum(int(r['returned_minor_units']) for r in group)
    assert 0<total<principal
    returned.append(dict(icn=icn,rail=a['rail'],currency=curr,open_closings=len(a['prior_open_business_dates'].strip('{}').split(',')),return_documents=len(group),returned_minor_units=total,principal_minor_units=principal))
retcols=tuple(returned[0])
case3=obj(P,'02-returns-sse.json')
eq([returned,case3['result']['rows'],case3['expected'],rows(P,'generated-sql-reexecution.csv')],retcols,set(retcols[3:]))
write(P,'independent-order-aggregate.csv',returned)
for r in returned:
    r['not_returned_minor_units']=r['principal_minor_units']-r['returned_minor_units']
    r['return_share_pct']=f"{100*r['returned_minor_units']/r['principal_minor_units']:.4f}"
write(P,'amount-bridge.csv',returned)
summary={
 'case_1':dict(order_rows=len(true),received=sum(r['direction']=='received' for r in true),sent=sum(r['direction']=='sent' for r in true),
               original_run_seconds=obj(W,'payments-9.json')['seconds'],aggregate_groups=len(weekly_counts),inbound_population_boundary_mismatches=len(weekly_mismatch),
               inbound_clock_day_differences_within_window=sum(r['intake_date_et']!=r['activity_date_et'] for r in true if r['direction']=='received')),
 'case_2':dict(order_rows=len(month),full_november_orders=sum(r['total'] for r in monthly if r['month']=='2026-11'),
               group_rows=len(monthly),cross_month_event_vs_intake_order_count=len(month_shift),
               cross_month_by_direction=dict(Counter(r['direction'] for r in month_shift)),
               original_run_seconds=obj(M,'model-run-repo-export.json')['wall_seconds']),
 'case_3':dict(return_documents=len(docs),payment_rows=len(returned),matched_model_fields=len(returned)*len(retcols),
               original_run_seconds=case3['seconds']),
 'checks':'Archived model rows, fresh model SQL re-execution and independent raw source aggregates match for all three cases.'
}
(R/'validation-summary.json').write_text(json.dumps(summary,indent=2)+'\n')
C={'received':'#2462b2','sent':'#147d72','neutral':'#a0b5cc'}
def txt(x,y,val,sz=15,w=400,fill='#163047',anchor='start'):
    return f'<text x="{x}" y="{y}" font-size="{sz}" font-weight="{w}" fill="{fill}" text-anchor="{anchor}">{html.escape(str(val))}</text>'
def rect(x,y,w,h,fill,rx=3):
    return f'<rect x="{x}" y="{y}" width="{w:.3f}" height="{h}" rx="{rx}" fill="{fill}"/>'
def paint(dest,title,sub,items,height=330):
    p=['<svg xmlns="http://www.w3.org/2000/svg" width="820" height="%d" viewBox="0 0 820 %d" role="img">'%(height,height),
       '<title>'+html.escape(title)+'</title>',rect(0,0,820,height,'#f5f8fc',13),
       '<g font-family="system-ui,Segoe UI,sans-serif">',txt(29,46,title,28,750),
       txt(30,73,sub,14,400),*items,
       txt(30,height-21,'Synthetic Payment Lab · reconstructed from verified rows (not a chat screenshot)',12,550,'#3f5670'),
       '</g></svg>']
    dest.write_text('\n'.join(p)+'\n')
def volume(dest,title,sub,table,nmax,step):
    x0=255; span=485
    items=[rect(30,105,13,13,C['received']),txt(50,117,'Received',13,600),rect(147,105,13,13,C['sent']),txt(167,117,'Sent',13,600)]
    axis_lo=135; axis_hi=160+len(table)*54
    for t in range(0,nmax+1,step):
        x=x0+span*t/nmax
        items.append(f'<path d="M{x} {axis_lo}V{axis_hi}" stroke="#d3e0ee"/>')
        items.append(txt(x,axis_hi+19,f'{t:,}',11,500,anchor='middle'))
    for i,r in enumerate(table):
        y=145+i*54
        items.append(txt(30,y+23,r['type'],16,700))
        for j,k in enumerate(('received','sent')):
            l=span*r[k]/nmax
            items.extend([rect(x0,y+20*j,l,15,C[k]),txt(x0+l+7,y+20*j+12,f"{r[k]:,}",11,700)])
    paint(dest,title,sub,items,axis_hi+69)
volume(W/'visuals'/'verified-family-chart.svg','Weekly SWIFT payments','November 23–29, 2026 · distinct orders by original ISO 20022 family',family_table,600,150)
mt=[dict(type=r['rail'].upper(),received=r['received'],sent=r['sent']) for r in monthly if r['month']=='2026-11']
volume(M/'visuals'/'verified-full-month-chart.svg','November payment-volume audit','November 1–30, 2026 · only the full month · distinct payment orders',mt,5000,1000)
bars=[rect(30,105,13,13,C['sent']),txt(50,117,'Returned',13,600),rect(147,105,13,13,C['neutral']),txt(167,117,'Not returned',13,600)]
for i,r in enumerate(returned):
    y=153+i*64; x0=255; scale=485
    p=r['returned_minor_units']/r['principal_minor_units']
    bars += [txt(30,y+12,r['currency'],18,750),txt(30,y+32,r['icn'],12,550),
             rect(x0,y,scale,20,C['neutral']),rect(x0,y,scale*p,20,C['sent']),
             txt(x0+8,y+14,f"{r['returned_minor_units']/100:,.2f}",13,700,'#ffffff'),
             txt(x0+scale*p+8,y+14,f"{r['not_returned_minor_units']/100:,.2f}",13,700),
             txt(x0,y+39,f"Principal {r['principal_minor_units']/100:,.2f} · {r['open_closings']} prior OPEN close(s) · {r['return_documents']} returns",13,550)]
paint(P/'visuals'/'payment-return-amount-bridge.svg','What came back after settlement?','One 100% bar per order · keep USD and EUR separate',bars)
timeline=[]
coords=[245,388,530,661]
for i,(key,group) in enumerate(sorted(pgroup.items())):
    y=143+i*103
    a=group[0]
    datefmt=lambda t:dt(t).strftime('%H:%M:%S.%f')[:-3]
    labs=[datefmt(a['dispatch_at']),datefmt(a['first_business_at'])]+[datefmt(r['return_receipt_at']) for r in group]
    timeline.extend([txt(30,y,key[1],17,750),txt(30,y+19,key[0],12,500),txt(30,y+38,'OPEN: '+a['prior_open_business_dates'].strip('{}').replace(',',', '),10,600),
        f'<path d="M{coords[0]} {y+19}H{coords[-1]}" stroke="#91a9bf" stroke-width="2"/>'])
    for j,(x,l) in enumerate(zip(coords,labs)):
        timeline.extend([f'<circle cx="{x}" cy="{y+19}" r="5" fill="{C["sent"] if j>1 else C["received"]}"/>',
          txt(x,y,('Dispatch','First business','Return 1','Return 2')[j],12,700,anchor='middle'),
          txt(x,y+43,l+'Z',11,550,anchor='middle')])
paint(P/'visuals'/'qualified-return-event-order.svg','Follow the evidence on the same dispatch','November 27, 2026 · timestamps in UTC · sequence spacing is schematic',timeline,345)
manifest=[]
for p in sorted(R.rglob('*')):
    if p.is_file() and p.name!='SHA256SUMS.txt':
        manifest.append(hashlib.sha256(p.read_bytes()).hexdigest()+'  '+str(p.relative_to(R)))
(R/'SHA256SUMS.txt').write_text('\n'.join(manifest)+'\n')
print(json.dumps(summary,indent=2))
