"""Control-only verification with this export's CSVs. No database, network or model required."""
from collections import Counter
from pathlib import Path
import csv,sqlite3
ROOT=Path(__file__).resolve().parents[1]
def rows(p):
    with p.open(newline='') as f:return list(csv.DictReader(f))
def load(db,path,table):
    with path.open(newline='') as f:
        rd=csv.reader(f);cols=next(rd)
        names=','.join('"'+x.replace('"','""')+'" TEXT' for x in cols)
        db.execute(f'CREATE TABLE "{table}" ({names})')
        db.executemany(f'INSERT INTO "{table}" VALUES ('+','.join('?' for x in cols)+')',
                       ([x or None for x in row] for row in rd))
def verify_csv(db,sql,expected):
    cur=db.execute(sql.read_text()); cols=[x[0] for x in cur.description]
    observed=[{col:'' if x is None else str(x) for col,x in zip(cols,row)} for row in cur]
    assert observed==rows(expected),(sql,observed,rows(expected))
def lineage(db,d):
    for f,t in [('configuration-items.csv','cis'),('published-images.csv','published_ci_images'),
                ('registry-assets.csv','physical_asset_registry'),('reconciliation-events.csv','ci_reconciliation_events'),
                ('source-observations.csv','source_asset_observations')]:
        load(db,d/f,t)
d=ROOT/'01-inventory'
db=sqlite3.connect(':memory:')
load(db,d/'service-instances.csv','services')
verify_csv(db,d/'independent-control.sqlite.sql',d/'control-result.csv')
count=Counter((r['environment_id'],r['status']) for r in rows(d/'service-instances.csv'))
assert count=={(r['environment_id'],r['status']):int(r['instances']) for r in rows(d/'breakdown-by-environment-and-state.csv')}
print('PASS: 42 rows and environment/status breakdown, from scoped CSVs')
db.close()
d=ROOT/'02-reconciliation';db=sqlite3.connect(':memory:')
lineage(db,d);verify_csv(db,d/'independent-control.sql',d/'control-result.csv')
print('PASS: four duplicate-looking group dispositions, from scoped CSVs')
db.close()
d=ROOT/'03-replacement-control';db=sqlite3.connect(':memory:')
lineage(db,d)
for t in ('equipment_changes','asset_lifecycle_events'):load(db,d/(t+'.csv'),t)
q=d/'independent-control.sqlite.sql'
verify_csv(db,q,d/'reproduced-control.csv')
for r in rows(d/'negative-control-results.csv'):
    db.execute('SAVEPOINT negative')
    db.execute(r['mutation_in_memory'])
    out={x[0]:x[-1] for x in db.execute(q.read_text())}
    assert out=={'forge-array-05':r['forge_disposition'],'shield-array-03':r['shield_disposition']}
    db.execute('ROLLBACK TO negative');db.execute('RELEASE negative')
verify_csv(db,q,d/'original-control.csv')
print('PASS: both temporal classifications and three negative controls, from scoped CSVs')
