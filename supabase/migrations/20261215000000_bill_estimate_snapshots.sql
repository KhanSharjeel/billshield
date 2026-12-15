ALTER TABLE public.electricity_bills
    ADD COLUMN IF NOT EXISTS client_ref TEXT,
    ADD COLUMN IF NOT EXISTS calculation JSONB;

-- A bill with credits can have a negative balance.
ALTER TABLE public.electricity_bills
    DROP CONSTRAINT IF EXISTS electricity_bills_total_bill_pkr_check;

CREATE UNIQUE INDEX IF NOT EXISTS electricity_bills_user_client_ref
    ON public.electricity_bills (user_id, client_ref);
