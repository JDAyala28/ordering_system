-- STATION CATEGORIES
CREATE TABLE public.station_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  color TEXT NOT NULL DEFAULT '#dc2626',
  text_color TEXT NOT NULL DEFAULT '#ffffff',
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.station_categories TO authenticated;
GRANT ALL ON public.station_categories TO service_role;
ALTER TABLE public.station_categories ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth read categories" ON public.station_categories FOR SELECT TO authenticated USING (true);
CREATE POLICY "auth write categories" ON public.station_categories FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- STATIONS
CREATE TABLE public.stations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID NOT NULL REFERENCES public.station_categories(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.stations TO authenticated;
GRANT ALL ON public.stations TO service_role;
ALTER TABLE public.stations ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all stations" ON public.stations FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- EMPLOYEES
CREATE TABLE public.employees (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  employee_code TEXT,
  name TEXT NOT NULL,
  position TEXT,
  default_station_id UUID REFERENCES public.stations(id) ON DELETE SET NULL,
  status TEXT NOT NULL DEFAULT 'active',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.employees TO authenticated;
GRANT ALL ON public.employees TO service_role;
ALTER TABLE public.employees ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all employees" ON public.employees FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- SCHEDULES
CREATE TABLE public.schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  schedule_date DATE NOT NULL UNIQUE,
  day_name TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'draft',
  version INT NOT NULL DEFAULT 1,
  warning_text TEXT,
  created_by UUID,
  updated_by UUID,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.schedules TO authenticated;
GRANT ALL ON public.schedules TO service_role;
ALTER TABLE public.schedules ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all schedules" ON public.schedules FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- SCHEDULE ITEMS
CREATE TABLE public.schedule_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  schedule_id UUID NOT NULL REFERENCES public.schedules(id) ON DELETE CASCADE,
  station_category_id UUID REFERENCES public.station_categories(id) ON DELETE SET NULL,
  station_id UUID REFERENCES public.stations(id) ON DELETE SET NULL,
  station_label TEXT NOT NULL DEFAULT '',
  employee_id UUID REFERENCES public.employees(id) ON DELETE SET NULL,
  employee_name TEXT NOT NULL DEFAULT '',
  shift_start TEXT,
  shift_end TEXT,
  hours NUMERIC NOT NULL DEFAULT 0,
  break_minutes INT NOT NULL DEFAULT 0,
  meal_minutes INT NOT NULL DEFAULT 0,
  a_value TEXT,
  b_value TEXT,
  remarks TEXT,
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.schedule_items TO authenticated;
GRANT ALL ON public.schedule_items TO service_role;
ALTER TABLE public.schedule_items ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all items" ON public.schedule_items FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- REST DAY / SICK CALL ASSIGNMENTS
CREATE TABLE public.rest_assignments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  schedule_id UUID NOT NULL REFERENCES public.schedules(id) ON DELETE CASCADE,
  kind TEXT NOT NULL DEFAULT 'restday',
  employee_id UUID REFERENCES public.employees(id) ON DELETE SET NULL,
  employee_name TEXT NOT NULL DEFAULT '',
  sort_order INT NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.rest_assignments TO authenticated;
GRANT ALL ON public.rest_assignments TO service_role;
ALTER TABLE public.rest_assignments ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all rest" ON public.rest_assignments FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- DAILY TARGETS
CREATE TABLE public.daily_targets (
  schedule_id UUID PRIMARY KEY REFERENCES public.schedules(id) ON DELETE CASCADE,
  target_sales NUMERIC NOT NULL DEFAULT 0,
  total_manhours NUMERIC,
  target_manhours NUMERIC NOT NULL DEFAULT 0,
  dailies NUMERIC,
  spmh NUMERIC,
  auto_calculate BOOLEAN NOT NULL DEFAULT true,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.daily_targets TO authenticated;
GRANT ALL ON public.daily_targets TO service_role;
ALTER TABLE public.daily_targets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all targets" ON public.daily_targets FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- SETTINGS (key/value)
CREATE TABLE public.app_settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL DEFAULT '',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
GRANT SELECT, INSERT, UPDATE, DELETE ON public.app_settings TO authenticated;
GRANT ALL ON public.app_settings TO service_role;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth all settings" ON public.app_settings FOR ALL TO authenticated USING (true) WITH CHECK (true);

INSERT INTO public.app_settings (key, value) VALUES
  ('company_name', 'EMPLOYEE SHIFT SCHEDULE'),
  ('logo_url', ''),
  ('warning_text', 'SWITCHING OF SCHEDULE IS PROHIBITED'),
  ('quote_text', 'WE ARE WHAT WE REPEATEDLY DO. EXCELLENCE IS NOT AN ACT BUT A HABIT.'),
  ('default_break_minutes', '30'),
  ('default_meal_minutes', '60'),
  ('target_manhours_factor', '0.00108'),
  ('footer_text', 'Prepared by Store Management');

-- SEED CATEGORIES + STATIONS
WITH cat AS (
  INSERT INTO public.station_categories (name, color, text_color, sort_order) VALUES
    ('SHIFT SUPPORT MANAGEMENT', '#f2c200', '#3b0a0a', 1),
    ('SMT SUPPORT MANAGEMENT', '#f2c200', '#3b0a0a', 2),
    ('SMARTSOK', '#f6a700', '#3b0a0a', 3),
    ('RIDER / PROJECT CATCH / DOOR MANAGEMENT', '#f6a700', '#3b0a0a', 4),
    ('DRIVE-THRU', '#b91c1c', '#ffffff', 5),
    ('DINING / ODT / PG', '#b91c1c', '#ffffff', 6),
    ('WASHER / CIC / PROJECT CATCH', '#b91c1c', '#ffffff', 7),
    ('COUNTER', '#b91c1c', '#ffffff', 8),
    ('PC / FRY STATION', '#15803d', '#ffffff', 9),
    ('FRIES BAGGER', '#15803d', '#ffffff', 10),
    ('GRILL', '#15803d', '#ffffff', 11),
    ('BACK UP', '#15803d', '#ffffff', 12),
    ('PANTRY', '#15803d', '#ffffff', 13),
    ('SODA / ASSEMBLER', '#15803d', '#ffffff', 14),
    ('STOCKMAN / SODA', '#15803d', '#ffffff', 15)
  RETURNING id, name
)
INSERT INTO public.stations (category_id, name, sort_order)
SELECT cat.id, s.name, s.ord
FROM cat
JOIN (VALUES
  ('SHIFT SUPPORT MANAGEMENT', 'SHIFT SUPPORT MANAGEMENT', 1),
  ('SHIFT SUPPORT MANAGEMENT', 'CLOSING AC', 2),
  ('SMT SUPPORT MANAGEMENT', 'SMT SUPPORT MANAGEMENT', 1),
  ('SMARTSOK', 'SOK / QUALITRICS', 1),
  ('SMARTSOK', 'SALES CALL', 2),
  ('SMARTSOK', 'SALES CALL 2', 3),
  ('SMARTSOK', 'SOK / QUALITRICS 2', 4),
  ('RIDER / PROJECT CATCH / DOOR MANAGEMENT', 'RIDER', 1),
  ('RIDER / PROJECT CATCH / DOOR MANAGEMENT', 'PROJECT CATCH / DOOR MANAGEMENT', 2),
  ('RIDER / PROJECT CATCH / DOOR MANAGEMENT', 'PROJECT CATCH / DOOR MANAGEMENT 2', 3),
  ('DRIVE-THRU', 'OPENING W1', 1),
  ('DRIVE-THRU', 'OPENING W2', 2),
  ('DRIVE-THRU', 'PROJECT CATCH', 3),
  ('DRIVE-THRU', 'PRE CLOSE / DTO', 4),
  ('DRIVE-THRU', 'CLOSING W1', 5),
  ('DRIVE-THRU', 'CLOSING W2', 6),
  ('DINING / ODT / PG', 'OPENING DINING', 1),
  ('DINING / ODT / PG', 'ZONE A / GLASSPANEL', 2),
  ('DINING / ODT / PG', 'ZONE B / ZONE C', 3),
  ('DINING / ODT / PG', 'ZONE B / ZONE C 2', 4),
  ('DINING / ODT / PG', 'PRE CLOSE / ZONE B', 5),
  ('DINING / ODT / PG', 'CLOSING DINING', 6),
  ('WASHER / CIC / PROJECT CATCH', 'OPENING WASHER', 1),
  ('WASHER / CIC / PROJECT CATCH', 'OPENING CIC', 2),
  ('WASHER / CIC / PROJECT CATCH', 'CLOSING CIC', 3),
  ('WASHER / CIC / PROJECT CATCH', 'CLOSING WASHER', 4),
  ('COUNTER', 'COUNTER 1', 1),
  ('COUNTER', 'ASSEMBLER 1', 2),
  ('COUNTER', 'COUNTER 2', 3),
  ('COUNTER', 'ASSEMBLER 2', 4),
  ('COUNTER', 'ASSEMBLER 3', 5),
  ('COUNTER', 'COUNTER 3', 6),
  ('COUNTER', 'DISPATCH', 7),
  ('COUNTER', 'COUNTER 4', 8),
  ('COUNTER', 'ASSEMBLER 4', 9),
  ('PC / FRY STATION', 'OPENING PC', 1),
  ('PC / FRY STATION', 'PC', 2),
  ('PC / FRY STATION', 'CLOSING PC', 3),
  ('FRIES BAGGER', 'FRY', 1),
  ('FRIES BAGGER', 'OPENING FRY', 2),
  ('FRIES BAGGER', '2ND COMER', 3),
  ('FRIES BAGGER', 'PRE CLOSE', 4),
  ('FRIES BAGGER', 'GRILL CLOSING FRY', 5),
  ('GRILL', 'OPENING GRILL', 1),
  ('GRILL', 'MID GRILL', 2),
  ('GRILL', 'CLOSING GRILL', 3),
  ('BACK UP', 'OPENING BACK UP', 1),
  ('BACK UP', 'CLOSING BACK UP', 2),
  ('PANTRY', 'OPENING PANTRY', 1),
  ('PANTRY', 'PANTRY', 2),
  ('PANTRY', 'CLOSING PANTRY', 3),
  ('SODA / ASSEMBLER', 'OPENING SODA', 1),
  ('SODA / ASSEMBLER', 'CLOSING SODA', 2),
  ('STOCKMAN / SODA', 'OPENING STOCKMAN', 1),
  ('STOCKMAN / SODA', 'CLOSING STOCKMAN', 2)
) AS s(cat_name, name, ord) ON s.cat_name = cat.name;