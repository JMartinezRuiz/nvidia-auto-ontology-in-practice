from pathlib import Path
import csv, json, sqlite3
loc=Path(__file__).parent
source=Path.home()/'Projects/CMDB-Lab/data/cmdb-v5.sqlite3'
db=sqlite3.connect(':memory:')
with sqlite3.connect(source.as_uri()+'?mode=ro',uri=True) as origin:
    origin.backup(db)
db.row_factory=sqlite3.Row
db.execute('PRAGMA foreign_keys=ON')
db.executescript('''
CREATE TABLE equipment_changes(
 change_ref TEXT PRIMARY KEY, service_id TEXT NOT NULL REFERENCES services(id), ne_code TEXT NOT NULL,
 component_slot TEXT NOT NULL, removed_asset_id TEXT NOT NULL REFERENCES physical_asset_registry(asset_id),
 installed_asset_id TEXT NOT NULL REFERENCES physical_asset_registry(asset_id),
 effective_at TEXT NOT NULL, status TEXT NOT NULL CHECK(status IN ('planned','completed','cancelled')),
 CHECK(removed_asset_id<>installed_asset_id)
);
CREATE TABLE asset_lifecycle_events(
 change_ref TEXT NOT NULL REFERENCES equipment_changes(change_ref),
 asset_id TEXT NOT NULL REFERENCES physical_asset_registry(asset_id),
 effective_at TEXT NOT NULL, to_state TEXT NOT NULL CHECK(to_state IN ('retired','in_service')),
 PRIMARY KEY(change_ref,asset_id)
);
''')
service='svc-fra-prd'
vendor='Tin Can Storage'
host='forge-array-05'
ne='SIM-NE-688'
key='scan-152'
asset_old='sim-inv-911'
asset_new='sim-inv-912'
change='SIM-CHG-232'
effective='2026-12-02T08:15:00Z'
before_capture='2026-12-01T21:00:00Z'
after_capture='2026-12-02T08:35:00Z'
for asset,serial,activity,when in [(asset_old,'TC-95-OLD','retired','2026-11-30T18:00:00Z'),(asset_new,'TC-95-NEW','in_service',effective)]:
    db.execute('INSERT INTO physical_asset_registry VALUES (?,?,?,?,?,?,?,?)',(asset,vendor,serial,ne,'A',service,activity,when))
db.execute('INSERT INTO equipment_changes VALUES (?,?,?,?,?,?,?,?)',(change,service,ne,'A',asset_old,asset_new,effective,'completed'))
db.executemany('INSERT INTO asset_lifecycle_events VALUES (?,?,?,?)',[(change,asset_old,effective,'retired'),(change,asset_new,effective,'in_service')])
for suffix,serial,capture,d,p,status in [
 ('f91','TC-95-OLD',before_capture,'2026-12-01T21:01:00Z','2026-12-01T21:02:00Z','retired'),
 ('f92','TC-95-NEW',after_capture,'2026-12-02T08:36:00Z','2026-12-02T08:37:00Z','active'),
]:
    cid=f'ci-storage-{suffix}'; oid=f'sim-observation-{suffix}'; event=f'sim-reconcile-{suffix}'
    db.execute('INSERT INTO cis VALUES (?,?,?,?,?,?,?,?,?,?)',(cid,f'Storage Controller {suffix.upper()}','store','production',status,'risk',service,'P2',None,json.dumps({'synthetic':True})))
    db.execute('INSERT INTO source_asset_observations VALUES (?,?,?,?,?,?,?,?)',(oid,'discover',key,capture,host,vendor,serial,'8.1'))
    db.execute('INSERT INTO ci_reconciliation_events VALUES (?,?,?,?,?,?,?)',(event,oid,cid,f'RID-{suffix.upper()}',d,'created','serial'))
    db.execute('INSERT INTO published_ci_images VALUES (?,?,?,?,?,?)',(cid,p,host,ne,'8.1',event))
db.commit()
assert not db.execute('PRAGMA foreign_key_check').fetchall()
sql=(loc/'control.sql').read_text()
def fetch(): return {r['hostname']:dict(r) for r in db.execute(sql)}
baseline=fetch()
assert set(baseline)=={host,'shield-array-03'}, baseline
assert baseline[host]['disposition'].startswith('verified replacement')
assert baseline['shield-array-03']['disposition'].startswith('same hardware')
for stmt in [
 "UPDATE equipment_changes SET status='planned'",
 "UPDATE equipment_changes SET effective_at='2026-12-02T09:00:00Z'",
 "DELETE FROM asset_lifecycle_events WHERE to_state='retired'",
]:
    db.execute('SAVEPOINT negative')
    db.execute(stmt)
    assert fetch()[host]['disposition'].startswith('insufficient evidence'), stmt
    db.execute('ROLLBACK TO negative')
    db.execute('RELEASE negative')
assert fetch()==baseline
with sqlite3.connect(loc/'isolated.sqlite3') as out: db.backup(out)
with (loc/'temporal-identity-control.csv').open('w',newline='') as out:
    rows=list(baseline.values())
    w=csv.DictWriter(out,fieldnames=list(rows[0]),lineterminator='\n'); w.writeheader(); w.writerows(rows)
print('PASS: two distinct chronology classifications and three negative controls')
for rec in baseline.values(): print(rec)
