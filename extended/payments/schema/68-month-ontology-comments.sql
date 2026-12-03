BEGIN;
DO $$
DECLARE c record; description text;
BEGIN
 FOR c IN SELECT table_name,column_name FROM information_schema.columns WHERE table_schema='ontology_payments_month' LOOP
  IF col_description(format('%I.%I','ontology_payments_month',c.table_name)::regclass,
   (SELECT attnum FROM pg_attribute WHERE attrelid=format('%I.%I','ontology_payments_month',c.table_name)::regclass AND attname=c.column_name)) IS NOT NULL THEN CONTINUE; END IF;
  description=CASE c.column_name
   WHEN 'order_id' THEN 'Stable router order identifier. Join only on the same order; one order may have several messages, attempts, or dated snapshots.'
   WHEN 'message_version_id' THEN 'Exact version identifier for a payment message. Join role evidence on this column, not on a substring or bank display name.'
   WHEN 'participant_id' THEN 'Stable fictional bank entity key, independent of issuer name, network ID, branch, or effective dates.'
   WHEN 'identifier_id' THEN 'Stable identity record scoped to rail, scheme and validity interval. For message_participants it is the identity resolved at observation.'
   WHEN 'legal_name' THEN 'Exact fictional registered bank name. Jhon Doe Bank uses the spelling Jhon.'
   WHEN 'role' THEN 'Observed ISO party role: INSTRUCTING_AGENT is direct network sender; DEBTOR_AGENT or DEBTOR_INSTITUTION is debtor-side bank and can differ.'
   WHEN 'received_date_et' THEN 'Calendar date of receipt in America/New_York. Join the receipt day to daily_closings.business_date when the question asks its own daily cutoff.'
   WHEN 'report_at' THEN 'ET daily snapshot cutoff, expressed as a timestamp with time zone. Apply to effective and observed evidence times for as-of reports.'
   WHEN 'observed_at' THEN 'When this evidence was available to the synthetic bank. Do not substitute an earlier settlement or posting instant for observation time.'
   WHEN 'settled_at' THEN 'Effective network settlement time of the independent statement or return leg. Not a transport ACK; may predate observation.'
   WHEN 'posted_at' THEN 'Effective core posting time. A technical ACK or internal handoff does not prove a core posting.'
   WHEN 'direction' THEN 'IN or OUT relative to the lab bank; interpret at the entity grain of this view (order or independent movement).'
   WHEN 'movement_type' THEN 'PRINCIPAL is original value; RETURN is a linked separate movement. Do not count a return as another customer payment.'
   WHEN 'rail' THEN 'Network discriminator: fednow, fedwire or swift. Compare role and identifiers within the same rail.'
   WHEN 'currency' THEN 'ISO currency code. Amounts in different currencies must never be added without an explicit conversion.'
   WHEN 'external_ref' THEN 'Reference from independent producer, not a unique order ID by itself. Use statement_order_links for resolved order correlation.'
   WHEN 'statement_entry_id' THEN 'Independent settlement-account observation key; joins into statement_order_links and reconciliation_matches.'
   WHEN 'posting_id' THEN 'Independent core posting key; joins to reconciliation_matches.'
   WHEN 'dispatch_key' THEN 'Idempotent identity of one outbound dispatch leg. Join network responses using this key, not just order_id.'
   WHEN 'cohort' THEN 'NEW or CARRY_IN at the selected daily close; repeated carry-ins across dates are not additional orders.'
   WHEN 'close_state' THEN 'Order status at the stored bank reporting snapshot, not an independent ledger or settlement statement.'
   WHEN 'amount_minor_units' THEN 'Integer amount in the minor units of the row currency.'
   WHEN 'principal_minor_units' THEN 'Integer principal in the minor units of the row currency; one row per order.'
   WHEN 'returned_minor_units' THEN 'Integer returned amount in the minor units of currency; sum only once per distinct return movement.'
   WHEN 'status' THEN CASE c.table_name WHEN 'network_responses' THEN 'Reported status for this response. ACK never proves settlement. SETTLEMENT_REPORTED is business evidence.' WHEN 'reconciliation_matches' THEN 'MATCHED or AMOUNT_MISMATCH between two independent records.' ELSE 'Status of the recorded dispatch leg.' END
   WHEN 'outcome' THEN 'RECEIVED or DUPLICATE. A suppressed duplicate is an attempt, not a second order or settlement.'
   WHEN 'message_type' THEN 'Versioned ISO message type; original inbound payment families are pacs.008 and pacs.009.'
   WHEN 'kind' THEN 'TRANSPORT, BUSINESS or INVESTIGATION. Distinguish technical ACKs from business responses.'
   WHEN 'valid_from' THEN 'Inclusive beginning of the identifier validity interval.'
   WHEN 'valid_until' THEN 'Exclusive end of validity; null remains effective.'
   ELSE replace(initcap(replace(c.column_name,'_',' ')),' Id',' ID')||' recorded for the entity grain of '||replace(c.table_name,'_',' ')||'.'
  END;
  EXECUTE format('COMMENT ON COLUMN ontology_payments_month.%I.%I IS %L',c.table_name,c.column_name,description);
 END LOOP;
END $$;
COMMIT;
