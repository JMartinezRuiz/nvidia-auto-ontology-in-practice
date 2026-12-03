BEGIN;
SET LOCAL lock_timeout='5s';
CREATE TABLE IF NOT EXISTS router.payment_returns (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    order_id text NOT NULL REFERENCES router.orders(id),
    dispatch_key text NOT NULL REFERENCES router.dispatch_attempts(dispatch_key),
    message_version_id bigint NOT NULL UNIQUE REFERENCES router.message_versions(id),
    message_id text NOT NULL,
    received_at timestamptz NOT NULL,
    currency text NOT NULL CHECK (currency ~ '^[A-Z]{3}$'),
    amount_cents bigint NOT NULL CHECK (amount_cents>0),
    reason_code text NOT NULL,
    UNIQUE (dispatch_key,message_id)
);
CREATE INDEX IF NOT EXISTS payment_returns_order_idx ON router.payment_returns(order_id,id);
GRANT SELECT, INSERT ON router.payment_returns TO hub_runtime;
GRANT USAGE ON SEQUENCE router.payment_returns_id_seq TO hub_runtime;

CREATE OR REPLACE FUNCTION router.require_valid_return() RETURNS trigger
LANGUAGE plpgsql SET search_path=pg_catalog,router,pg_temp AS $$
DECLARE orig jsonb;
DECLARE outstanding bigint;
BEGIN
    SELECT o.item INTO orig FROM router.orders o
    JOIN router.dispatch_attempts d ON d.order_id=o.id AND d.dispatch_key=NEW.dispatch_key
    WHERE o.id=NEW.order_id FOR UPDATE OF o;
    IF orig IS NULL OR orig->>'order_state' IS DISTINCT FROM 'SETTLED' THEN
        RAISE EXCEPTION 'Return must refer to a settled original dispatch' USING ERRCODE='23514';
    END IF;
    IF NOT EXISTS (
        SELECT 1 FROM router.message_versions v
        JOIN router.messages m ON m.sequence=v.message_sequence
        JOIN router.validation_results vr ON vr.message_version_id=v.id
        WHERE v.id=NEW.message_version_id AND m.order_id=NEW.order_id
          AND m.document_key=NEW.message_id AND m.direction='IN' AND m.type='pacs.004.001.09' AND vr.valid
    ) THEN
        RAISE EXCEPTION 'Return must link to its validated inbound ISO message' USING ERRCODE='23514';
    END IF;
    SELECT (orig->>'amount_cents')::bigint-coalesce(sum(r.amount_cents),0)
    INTO outstanding FROM router.payment_returns r WHERE r.order_id=NEW.order_id;
    IF NEW.currency IS DISTINCT FROM orig->>'currency' OR NEW.amount_cents>outstanding THEN
        RAISE EXCEPTION 'Return currency or remaining principal is invalid' USING ERRCODE='23514';
    END IF;
    RETURN NEW;
END
$$;
DROP TRIGGER IF EXISTS valid_return ON router.payment_returns;
CREATE TRIGGER valid_return BEFORE INSERT ON router.payment_returns
FOR EACH ROW EXECUTE FUNCTION router.require_valid_return();
COMMIT;
