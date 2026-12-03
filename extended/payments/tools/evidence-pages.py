"""Build compact local evidence sheets from verified exports, without imitating the product UI."""
import csv, html, json
from pathlib import Path
R=Path(__file__).resolve().parent.parent
groups=[
 ('01-weekly-swift','Weekly SWIFT payments','Four reported groups, one order counted once','family-pivot.csv',
  ['verified-family-chart.svg'],('1,059 orders','345 received','714 sent'),
  [('Business clock','Earliest network receipt or actual dispatch, grouped in Eastern Time.'),
   ('Source lineage','Order, rail, network event and original message version, not transport/status documents.'),
   ('Control finding','The model used intake date inbound; no day or membership difference in this slice.')],
  'Native UI capture also available in this case. This page is a reconstruction, not that capture.'),
 ('02-monthly-audit','Monthly SWIFT and Fedwire audit','October and December are partial; November is the only complete month','independent-order-aggregate.csv',
  ['verified-full-month-chart.svg'],('17,740 period total','11,026 full November','91 clocks differ'),
  [('Business clock','Use the day of first receipt or first actual dispatch, never the month of outbound intake.'),
   ('Three controls','Generated SQL re-executed read-only and independently reconciled to both curated and raw path totals.'),
   ('Control finding','91 eligible outbound payments would move to a different month using the intake clock.')],
  'Original model SQL and result events are preserved, but not an exact-run product screenshot.'),
 ('03-partial-returns','Partial returns after reported settlement','Two currencies, with the chronology proven on each exact dispatch','amount-bridge.csv',
  ['payment-return-amount-bridge.svg','qualified-return-event-order.svg'],('2 orders','4 return documents','14 / 14 values match'),
  [('Evidence chain','Prior OPEN close → qualifying dispatch → its first business response → return receipt.'),
   ('Separate grains','Aggregate return documents and closing days separately before joining per order and currency.'),
   ('Control finding','The strict ET / partial-only interpretation gives the same results; the model SQL used UTC.')],
  'Original model SSE and generated SQL are preserved, but not an exact-run product screenshot.')
]
esc=html.escape
def amount(n): return f'{int(n)/100:,.2f}'
def table(d, raw):
    data=list(csv.DictReader((d/'raw'/raw).open()))
    headers=list(data[0])
    if raw=='amount-bridge.csv':
        headers=['currency','open_closings','return_documents','principal_minor_units','returned_minor_units','not_returned_minor_units']
        title=['Currency','Prior OPEN closes','Documents','Principal','Returned','Not returned']
        lookup=lambda x,k: amount(x[k]) if k.endswith('_units') else x[k]
    else:
        title=[h.title() for h in headers]
        if raw=='independent-order-aggregate.csv': title[0]='Month (ET)'
        lookup=lambda x,k: f'{int(x[k]):,}' if k in ('received','sent','total') else x[k]
    return ('<table><thead><tr>'+''.join(f'<th>{esc(k)}</th>' for k in title)+'</tr></thead><tbody>'+
        ''.join('<tr>'+''.join(f'<td>{esc(lookup(r,k))}</td>' for k in headers)+'</tr>' for r in data)+'</tbody></table>')
for slug,title,subtitle,raw,figures,stats,methods,note in groups:
    d=R/slug
    pieces=[
    '<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">',
    f'<title>{esc(title)} | Payment Lab evidence</title>',
    '''<style>
    *{box-sizing:border-box}body{margin:0;background:#ecf1f6;color:#152d43;font:16px system-ui,sans-serif}
    main{max-width:1100px;margin:26px auto 34px;padding:30px 34px;background:#fff;border:1px solid #d4e0eb;border-radius:14px}
    .eyebrow{font-size:12px;letter-spacing:.12em;text-transform:uppercase;color:#246281;font-weight:750;margin:0}
    h1{font-size:42px;letter-spacing:-.035em;margin:7px 0;line-height:1.1}.subtitle{margin:0;color:#435e76}
    .tiles{display:flex;gap:10px;margin:21px 0}.tile{flex:1;padding:13px;background:#edf6fc;border:1px solid #cfe1ef;border-radius:8px;font-size:16px;font-weight:700}
    .method{display:grid;grid-template-columns:repeat(3,1fr);gap:13px;margin:20px 0 12px}.method div{border-top:2px solid #acceea;padding-top:8px;color:#36536c;font-size:13px}
    .method strong{display:block;color:#142d43;font-size:14px;margin-bottom:3px}
    .figures{display:grid;place-items:center;gap:10px;margin:13px 0}.figures img{display:block;width:min(760px, 100%);height:auto}
    table{width:100%;border-collapse:collapse;font-size:14px;margin:10px 0 14px}td,th{text-align:left;padding:7px 10px;border-bottom:1px solid #deebf4}
    th{background:#eff5fa;color:#203b54}td:nth-last-child(-n+3),th:nth-last-child(-n+3){text-align:right;font-variant-numeric:tabular-nums}
    .note{font-size:12px;color:#455f75;margin:15px 0 0}.note a{color:#235b88}
    @media(max-width:800px){main{margin:8px;padding:20px}.method{grid-template-columns:1fr}h1{font-size:30px}.tile{padding:8px;font-size:13px}}
    </style><main>''',
    f'<p class="eyebrow">Payment Lab / case {slug[:2]} · Reconstructed evidence sheet</p><h1>{esc(title)}</h1><p class="subtitle">{esc(subtitle)}</p>',
    '<section class="tiles">'+''.join(f'<div class="tile">{esc(v)}</div>' for v in stats)+'</section>',
    table(d,raw),
    '<section class="figures">'+''.join(f'<img src="{name}" alt="{esc(name[:-4].replace("-"," "))}">' for name in figures)+'</section>',
    '<section class="method">'+''.join(f'<div><strong>{esc(k)}</strong>{esc(v)}</div>' for k,v in methods)+'</section>',
    f'<p class="note">{esc(note)} <a href="../README.md">Full case notes and evidence</a>.</p>',
    '</main></html>']
    (d/'visuals/evidence-sheet.html').write_text('\n'.join(pieces)+'\n')
