"""Export scoped synthetic evidence; opens source data in read-only mode."""
from pathlib import Path
import csv, json, sqlite3, shutil, hashlib

ROOT=Path(__file__).resolve().parents[1]
HOME=Path.home()
LAB=HOME/'Projects/CMDB-Lab'
REPO=HOME/'Projects/operational-data-case-studies'
QA=LAB/'qa/ontology'
WB=HOME/'Projects/Lab-Workbench/qa-native/linkedin-demo'
ADV=Path('/tmp/omni-cmdb-advanced')
D1=ROOT/'01-inventory'; D2=ROOT/'02-reconciliation'; D3=ROOT/'03-replacement-control'
APP=ROOT/'appendix-recovery'
AS=ROOT/'screenshots'
SOURCES=[]

def capture(src,dst,description):
    shutil.copyfile(src,dst)
    SOURCES.append((dst.relative_to(ROOT),str(src).replace(str(HOME),'~'),description))
def csvq(db,dst,sql):
    with dst.open('w',newline='') as out:
        cur=db.execute(sql)
        w=csv.writer(out,lineterminator='\n')
        w.writerow([x[0] for x in cur.description]); w.writerows(cur)
def connect(path):
    return sqlite3.connect(path.as_uri()+'?mode=ro',uri=True)
def sql_from_json(data_path,target):
    d=json.loads(data_path.read_text())
    if d.get('sql'):
        target.write_text(d['sql'].strip().rstrip(';')+';\n')
    return d

for file,brief in {
    'cmdb-inventory.png':'Mock app inventory; not a model response.',
    'cmdb-analyst-desk.png':'Mock app analyst desk; not a model response.',
    'cmdb-services.png':'Mock app service inventory, Case 1 evidence.',
    'cmdb-source-precedence.png':'Mock app source precedence. Does not show isolated Forge.',
    'cmdb-restore-age.png':'Actual Auto Ontology restore comparison, appendix only.',
    'cmdb-restore-evidence.png':'Mock app backup & restore evidence, appendix.',
}.items():
    capture(REPO/'assets'/file,AS/file,brief)
for n in (1,2,3):
    for variant in ('raw','sql')+(('native-thread',) if n==3 else ()):
        f=f'cmdb-{n}-{variant}.png'
        capture(WB/f,AS/f'recovery-attempt-{n}-{variant}.png','Actual recovery attempt evidence (appendix); not any of Cases 1–3.')

f=D1/'isolated-model-run.json'
capture(QA/'diagnosis-20261202/isolated/volume.live.json',f,'Actual isolated Auto Ontology baseline run.')
r=sql_from_json(f,D1/'model-generated.postgresql.sql')
assert r['passed'] and r['rows']==[{'total_services':42}]

for n in ('omni-live','omni-refreshed-live','omni-guided-live','omni-precision-live'):
    f=D2/(n+'.json')
    capture(QA/'reconciliation'/(n+'.json'),f,'Recorded Auto Ontology run; see case notes for failure classification.')
    sql_from_json(f,D2/(n+'.postgresql.sql'))
capture(QA/'reconciliation/control.sql',D2/'independent-control.sql','Independent control SQL, compatible with SQLite and PostgreSQL search path.')
capture(REPO/'cmdb/reconciliation-comparison.csv',D2/'attempt-comparison.csv','Original attempt comparison from case study.')
capture(ADV/'control.sql',D3/'independent-control.sqlite.sql','Exact chronology query originally run.')
capture(ADV/'run.py',D3/'original-run.py','Original in-memory fixture and negative tests; reads local v5 source; writes outputs beside itself.')
capture(ADV/'temporal-identity-control.csv',D3/'original-control.csv','Original full two-row control export.')
capture(REPO/'cmdb/hardware-change-control.csv',D3/'case-study-extract.csv','Published-case compact extract; all data are synthetic.')
capture(ADV/'EVIDENCE.md',D3/'original-evidence.md','Original control-only notes.')
for n in (1,2,3):
    f=APP/f'auto-ontology-attempt-{n}.json'
    capture(WB/f'cmdb-{n}.json',f,'Actual native chat response: recovery comparison, not the replacement study.')
    sql_from_json(f,APP/f'auto-ontology-attempt-{n}.postgresql.sql')

with connect(LAB/'data/cmdb-v5.sqlite3') as db:
    tables='services business_applications service_portfolio_links published_ci_images ci_reconciliation_events source_asset_observations physical_asset_registry cis discovery_sources'.split()
    ddl=db.execute('select name, sql from sqlite_master where type=\'table\' order by name').fetchall()
    (ROOT/'reproduce'/'source-schema-extract.sqlite.sql').write_text('\n\n'.join(s+';' for name,s in ddl if name in tables)+'\n')
    q='SELECT COUNT(*) AS total_services FROM services'
    (D1/'independent-control.sqlite.sql').write_text(q+';\n')
    assert db.execute(q).fetchone()[0]==42
    csvq(db,D1/'control-result.csv',q)
    csvq(db,D1/'service-instances.csv','''SELECT s.id AS service_id,s.name,s.environment_id,s.status,s.criticality,a.id AS application_id,a.name AS application_name
      FROM services s LEFT JOIN service_portfolio_links l ON l.service_id=s.id
      LEFT JOIN business_applications a ON a.id=l.application_id ORDER BY s.id''')
    csvq(db,D1/'breakdown-by-environment-and-state.csv','SELECT environment_id,status,COUNT(*) AS instances FROM services GROUP BY 1,2 ORDER BY 1,2')
    csvq(db,D1/'counting-units.csv','''SELECT (SELECT count(*) FROM services) AS service_count,
      (SELECT count(*) FROM business_applications) AS portfolio_app_count,
      (SELECT count(DISTINCT application_id) FROM service_portfolio_links) AS linked_app_count''')
    q=(D2/'independent-control.sql').read_text()
    csvq(db,D2/'control-result.csv',q)
    assert [x[-1] for x in db.execute(q)]==['keep separate','merge candidate','more evidence','review reconciliation']

def write_lineage(db,dir,where):
    csvq(db,dir/'published-images.csv',f'SELECT * FROM published_ci_images WHERE reported_hostname IN {where} ORDER BY reported_hostname,published_at,ci_id')
    csvq(db,dir/'source-observations.csv',f'SELECT * FROM source_asset_observations WHERE reported_hostname IN {where} ORDER BY reported_hostname,captured_at,observation_id')
    csvq(db,dir/'reconciliation-events.csv',f"""SELECT e.* FROM ci_reconciliation_events e JOIN source_asset_observations o USING(observation_id)
       WHERE o.reported_hostname IN {where} ORDER BY o.reported_hostname,e.decided_at,e.event_id""")
    csvq(db,dir/'registry-assets.csv',f"""SELECT * FROM physical_asset_registry WHERE ne_code IN
        (SELECT ne_code FROM published_ci_images WHERE reported_hostname IN {where}) ORDER BY ne_code,component_slot,asset_id""")
    csvq(db,dir/'configuration-items.csv',f"""SELECT id,name,class_id,environment_id,status,service_id,criticality FROM cis WHERE id IN
        (SELECT ci_id FROM published_ci_images WHERE reported_hostname IN {where}) ORDER BY id""")
with connect(LAB/'data/cmdb-v5.sqlite3') as db:
    write_lineage(db,D2,"('harbor-array-01','ledger-array-02','reserve-array-04','shield-array-03')")
with connect(ADV/'isolated.sqlite3') as db:
    write_lineage(db,D3,"('forge-array-05','shield-array-03')")
    for t in ('equipment_changes','asset_lifecycle_events'):
        csvq(db,D3/(t+'.csv'),f'SELECT * FROM {t} ORDER BY 1,2')
    q=(D3/'independent-control.sqlite.sql').read_text()
    csvq(db,D3/'reproduced-control.csv',q)
    out=list(db.execute(q))
    assert len(out)==2
    assert out[0][-1].startswith('verified replacement') and out[1][-1].startswith('same hardware')
    mem=sqlite3.connect(':memory:')
    db.backup(mem)
    mutations=[('planned_change',"UPDATE equipment_changes SET status='planned'"),
      ('out_of_window',"UPDATE equipment_changes SET effective_at='2026-12-02T09:00:00Z'"),
      ('missing_retirement',"DELETE FROM asset_lifecycle_events WHERE to_state='retired'")]
    neg=[]
    for name,mutation in mutations:
        mem.execute('SAVEPOINT negative')
        mem.execute(mutation)
        val=list(mem.execute(q))
        assert val[0][-1].startswith('insufficient evidence') and val[1]==out[1]
        neg.append((name,mutation,val[0][-1],val[1][-1]))
        mem.execute('ROLLBACK TO negative')
        mem.execute('RELEASE negative')
    assert list(mem.execute(q))==out
    with (D3/'negative-control-results.csv').open('w',newline='') as f:
        w=csv.writer(f,lineterminator='\n');w.writerow(['test','mutation_in_memory','forge_disposition','shield_disposition']);w.writerows(neg)
with (ROOT/'source-provenance.tsv').open('w',newline='') as f:
    w=csv.writer(f,delimiter='\t',lineterminator='\n');w.writerow(['file','original_local_source','meaning']);w.writerows(SOURCES)
print('PASS: 42 services; four reconciliation outcomes; two temporal outcomes; three negative controls.')
