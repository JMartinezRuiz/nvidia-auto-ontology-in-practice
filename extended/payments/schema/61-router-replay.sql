-- Apply only to the dedicated simulation database, never to payments_lab.
BEGIN;
DO $$ BEGIN
 IF current_database() NOT LIKE 'payments_lab_replay_%' THEN
   RAISE EXCEPTION 'Replay-only migration requires an isolated simulation database';
 END IF;
END $$;
CREATE FUNCTION router.operation_time() RETURNS timestamptz LANGUAGE sql VOLATILE AS $$
 SELECT coalesce(nullif(current_setting('router.sim_time',true),'')::timestamptz, clock_timestamp())
$$;
CREATE OR REPLACE FUNCTION router.sync_exception() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE code text; prev router.exception_cases%ROWTYPE; t timestamptz;
BEGIN
 code:=router.classify_exception(NEW.step,NEW.phase,NEW.item);
 SELECT * INTO prev FROM router.exception_cases WHERE order_id=NEW.id AND closed_at IS NULL;
 IF prev.queue_code IS NOT DISTINCT FROM code THEN RETURN NEW; END IF;
 t:=router.operation_time();
 IF prev.id IS NOT NULL THEN
   UPDATE router.exception_cases SET closed_at=t WHERE id=prev.id;
   INSERT INTO router.events(order_id,at,stage,detail) VALUES(NEW.id,t,'Queue exit',prev.queue_code);
 END IF;
 IF code IS NOT NULL THEN
   INSERT INTO router.exception_cases(order_id,queue_code,opened_at,reason)
     VALUES(NEW.id,code,t,coalesce(NEW.item->>'hold_reason',NEW.item->>'order_state',code));
   INSERT INTO router.events(order_id,at,stage,detail) VALUES(NEW.id,t,'Queue entry',code);
 END IF;
 RETURN NEW;
END;
$$;
CREATE OR REPLACE FUNCTION router.sync_interface() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 PERFORM router.record_interface(NEW,router.operation_time());
 RETURN NEW;
END;
$$;
CREATE TABLE router.replay_run (
 id integer PRIMARY KEY CHECK(id=1),
 started_on date NOT NULL,
 ended_on date NOT NULL CHECK(ended_on>=started_on),
 timezone text NOT NULL,
 expected_orders integer NOT NULL CHECK(expected_orders>0),
 simulated_now timestamptz NOT NULL,
 state text NOT NULL CHECK(state IN('RUNNING','COMPLETE')),
 seed bigint NOT NULL
);
CREATE TABLE router.replay_day (
 business_date date PRIMARY KEY,
 opened_at timestamptz NOT NULL,
 bank_cutoff_checkpoint timestamptz NOT NULL CHECK(bank_cutoff_checkpoint>=opened_at),
 report_at timestamptz NOT NULL CHECK(report_at>bank_cutoff_checkpoint),
 calendar_label text NOT NULL,
 summary jsonb NOT NULL,
 CHECK(jsonb_typeof(summary)='object')
);
CREATE TABLE router.replay_day_orders (
 business_date date NOT NULL REFERENCES router.replay_day(business_date),
 order_id text NOT NULL REFERENCES router.orders(id),
 cohort text NOT NULL CHECK(cohort IN ('NEW','CARRY_IN')),
 close_state text NOT NULL CHECK(close_state IN ('COMPLETED','RETURNED','REJECTED','OPEN')),
 phase text NOT NULL, step text NOT NULL,
 order_state text NOT NULL, network_state text NOT NULL,
 transport_state text NOT NULL, risk_state text NOT NULL,
 unresolved_reason text, next_at timestamptz,
 PRIMARY KEY(business_date,order_id)
);
CREATE INDEX replay_close_state ON router.replay_day_orders(business_date,close_state,order_id);
GRANT SELECT,INSERT,UPDATE ON router.replay_run,router.replay_day TO hub_runtime;
GRANT SELECT,INSERT ON router.replay_day_orders TO hub_runtime;
COMMIT;
