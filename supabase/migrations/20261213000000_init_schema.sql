-- BillShield Supabase PostgreSQL Final Production Migration
-- Target: Supabase Free (PostgreSQL) with Strict Least-Privilege Grants, RLS & Integrity Constraints

CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = now();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE UNIQUE NOT NULL,
    full_name TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.households (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    disco_code TEXT NOT NULL,
    is_three_phase BOOLEAN DEFAULT false NOT NULL,
    sanctioned_load_kw REAL CHECK (sanctioned_load_kw > 0),
    consumer_no TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.appliances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    watts REAL NOT NULL CHECK (watts > 0),
    quantity INT NOT NULL CHECK (quantity > 0),
    daily_hours REAL NOT NULL CHECK (daily_hours >= 0 AND daily_hours <= 24),
    is_peak_hours BOOLEAN DEFAULT false NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.electricity_bills (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    provider TEXT NOT NULL,
    total_units REAL NOT NULL CHECK (total_units >= 0),
    peak_units REAL NOT NULL CHECK (peak_units >= 0),
    CONSTRAINT chk_peak_total_units CHECK (peak_units <= total_units),
    total_bill_pkr NUMERIC(12, 2) NOT NULL CHECK (total_bill_pkr >= 0),
    is_protected BOOLEAN NOT NULL,
    meter_type TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.consumption_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    cycle_id TEXT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL CHECK (end_date >= start_date),
    units REAL NOT NULL CHECK (units >= 0),
    provenance_source TEXT NOT NULL,
    provenance_origin TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    CONSTRAINT uq_user_cycle UNIQUE (user_id, cycle_id)
);

CREATE TABLE IF NOT EXISTS public.solar_configurations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    system_capacity_kw REAL NOT NULL CHECK (system_capacity_kw > 0),
    daily_peak_sun_hours REAL NOT NULL CHECK (daily_peak_sun_hours > 0),
    export_buyback_rate NUMERIC(8, 2) NOT NULL CHECK (export_buyback_rate >= 0),
    system_cost_pkr NUMERIC(12, 2) NOT NULL CHECK (system_cost_pkr >= 0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.battery_configurations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE NOT NULL,
    battery_voltage INT NOT NULL CHECK (battery_voltage > 0),
    capacity_ah REAL NOT NULL CHECK (capacity_ah > 0),
    battery_type TEXT NOT NULL,
    inverter_efficiency REAL NOT NULL CHECK (inverter_efficiency > 0 AND inverter_efficiency <= 1.0),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS public.user_preferences (
    user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    theme_mode TEXT DEFAULT 'light' NOT NULL,
    default_disco TEXT DEFAULT 'IESCO' NOT NULL,
    is_three_phase BOOLEAN DEFAULT false NOT NULL,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT now() NOT NULL
);

CREATE TRIGGER tr_profiles_updated BEFORE UPDATE ON public.profiles FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_households_updated BEFORE UPDATE ON public.households FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_appliances_updated BEFORE UPDATE ON public.appliances FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_bills_updated BEFORE UPDATE ON public.electricity_bills FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_consumption_updated BEFORE UPDATE ON public.consumption_history FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_solar_updated BEFORE UPDATE ON public.solar_configurations FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_battery_updated BEFORE UPDATE ON public.battery_configurations FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();
CREATE TRIGGER tr_prefs_updated BEFORE UPDATE ON public.user_preferences FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE INDEX IF NOT EXISTS idx_households_user_id ON public.households(user_id);
CREATE INDEX IF NOT EXISTS idx_appliances_user_id ON public.appliances(user_id);
CREATE INDEX IF NOT EXISTS idx_bills_user_id ON public.electricity_bills(user_id);
CREATE INDEX IF NOT EXISTS idx_consumption_user_id ON public.consumption_history(user_id);
CREATE INDEX IF NOT EXISTS idx_solar_user_id ON public.solar_configurations(user_id);
CREATE INDEX IF NOT EXISTS idx_battery_user_id ON public.battery_configurations(user_id);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.households ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appliances ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.electricity_bills ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.consumption_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.solar_configurations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.battery_configurations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_preferences ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.profiles, public.households, public.appliances, public.electricity_bills, public.consumption_history, public.solar_configurations, public.battery_configurations, public.user_preferences FROM anon;

GRANT USAGE ON SCHEMA public TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.profiles, public.households, public.appliances, public.electricity_bills, public.consumption_history, public.solar_configurations, public.battery_configurations, public.user_preferences TO authenticated;

CREATE POLICY "Users can manage profile" ON public.profiles FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage households" ON public.households FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage appliances" ON public.appliances FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage bills" ON public.electricity_bills FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage consumption" ON public.consumption_history FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage solar" ON public.solar_configurations FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage battery" ON public.battery_configurations FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);
CREATE POLICY "Users can manage preferences" ON public.user_preferences FOR ALL TO authenticated USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

