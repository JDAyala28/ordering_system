CREATE TABLE public.menu_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name TEXT NOT NULL,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_available BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE public.menu_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID NOT NULL REFERENCES public.menu_categories(id) ON DELETE RESTRICT,
  slug TEXT NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  price_cents INTEGER NOT NULL CHECK (price_cents BETWEEN 0 AND 1000000),
  prep_time_min INTEGER NOT NULL DEFAULT 5 CHECK (prep_time_min BETWEEN 0 AND 1440),
  prep_time_max INTEGER NOT NULL DEFAULT 10 CHECK (prep_time_max BETWEEN prep_time_min AND 1440),
  image_key TEXT NOT NULL DEFAULT '',
  badge TEXT,
  sort_order INTEGER NOT NULL DEFAULT 0,
  is_available BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX menu_items_available_sort_idx
  ON public.menu_items (is_available, sort_order);
CREATE INDEX menu_items_category_sort_idx
  ON public.menu_items (category_id, sort_order);

CREATE TABLE public.food_orders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_number TEXT NOT NULL UNIQUE,
  customer_name TEXT NOT NULL CHECK (char_length(customer_name) BETWEEN 1 AND 80),
  customer_phone TEXT NOT NULL CHECK (char_length(customer_phone) BETWEEN 7 AND 24),
  delivery_address TEXT NOT NULL CHECK (char_length(delivery_address) BETWEEN 1 AND 160),
  payment_method TEXT NOT NULL CHECK (payment_method IN ('cash_on_delivery', 'card_on_delivery')),
  status TEXT NOT NULL DEFAULT 'confirmed'
    CHECK (status IN ('confirmed', 'preparing', 'ready', 'out_for_delivery', 'completed', 'cancelled')),
  subtotal_cents INTEGER NOT NULL CHECK (subtotal_cents >= 0),
  delivery_fee_cents INTEGER NOT NULL CHECK (delivery_fee_cents >= 0),
  total_cents INTEGER NOT NULL CHECK (total_cents = subtotal_cents + delivery_fee_cents),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX food_orders_created_at_idx ON public.food_orders (created_at DESC);
CREATE INDEX food_orders_status_idx ON public.food_orders (status, created_at DESC);

CREATE TABLE public.food_order_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES public.food_orders(id) ON DELETE CASCADE,
  menu_item_id UUID REFERENCES public.menu_items(id) ON DELETE SET NULL,
  menu_slug TEXT NOT NULL,
  item_name TEXT NOT NULL,
  unit_price_cents INTEGER NOT NULL CHECK (unit_price_cents >= 0),
  quantity INTEGER NOT NULL CHECK (quantity BETWEEN 1 AND 50),
  line_total_cents INTEGER NOT NULL CHECK (line_total_cents = unit_price_cents * quantity),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX food_order_items_order_id_idx ON public.food_order_items (order_id);

ALTER TABLE public.menu_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.menu_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.food_order_items ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.menu_categories, public.menu_items TO anon, authenticated;
GRANT ALL ON public.menu_categories, public.menu_items TO service_role;
GRANT ALL ON public.food_orders, public.food_order_items TO service_role;

CREATE POLICY "public read available menu categories"
  ON public.menu_categories FOR SELECT TO anon, authenticated
  USING (is_available = true);

CREATE POLICY "public read available menu items"
  ON public.menu_items FOR SELECT TO anon, authenticated
  USING (
    is_available = true
    AND EXISTS (
      SELECT 1
      FROM public.menu_categories AS category
      WHERE category.id = menu_items.category_id
        AND category.is_available = true
    )
  );

INSERT INTO public.menu_categories (slug, name, sort_order) VALUES
  ('bowls', 'Bowls', 1),
  ('sandwiches', 'Sandwiches', 2),
  ('mains', 'Mains', 3),
  ('drinks', 'Drinks', 4),
  ('sweet-things', 'Sweet things', 5);

INSERT INTO public.menu_items
  (category_id, slug, name, description, price_cents, prep_time_min, prep_time_max, image_key, badge, sort_order)
SELECT category.id, item.slug, item.name, item.description, item.price_cents,
       item.prep_time_min, item.prep_time_max, item.image_key, item.badge, item.sort_order
FROM (VALUES
  ('bowls', 'green-goddess', 'Green Goddess Bowl', 'Avocado, quinoa, cucumber, herbs & our bright green dressing.', 1450, 15, 20, 'photo-1512621776951-a57141f2eefd', 'BESTSELLER', 1),
  ('sandwiches', 'crispy-chicken', 'Crispy Chicken Club', 'Buttermilk chicken, crunchy slaw, pickles & comeback sauce.', 1325, 15, 20, 'photo-1606755962773-d324e0a13086', 'HOUSE FAVORITE', 1),
  ('bowls', 'sunshine-bowl', 'Sunshine Grain Bowl', 'Roasted sweet potato, warm grains, feta & tahini drizzle.', 1500, 15, 20, 'photo-1512621776951-a57141f2eefd', NULL, 2),
  ('sandwiches', 'tomato-toast', 'Garden Tomato Toast', 'Whipped ricotta, heirloom tomato, basil & toasted sourdough.', 1150, 10, 15, 'photo-1525351484163-7529414344d8', NULL, 2),
  ('mains', 'lemon-pasta', 'Lemon Butter Pasta', 'Silky lemon sauce, parmesan, cracked pepper & fresh parsley.', 1600, 15, 20, 'photo-1473093295043-cdd812d0e601', 'COMFORT FOOD', 1),
  ('mains', 'miso-salmon', 'Miso Glazed Salmon', 'Sweet-savory glazed salmon, jasmine rice & sesame greens.', 1850, 20, 25, 'photo-1467003909585-2f8a72700288', NULL, 2),
  ('drinks', 'lemonade', 'House Lemonade', 'Fresh-squeezed lemons, a little honey, lots of sunshine.', 400, 2, 2, 'photo-1544145945-f90425340c7e', NULL, 1),
  ('sweet-things', 'brownie', 'Warm Fudge Brownie', 'Deep chocolate, flaky salt, baked fresh every morning.', 650, 5, 5, 'photo-1606313564200-e75d5e30476c', 'A LITTLE TREAT', 1)
) AS item(category_slug, slug, name, description, price_cents, prep_time_min, prep_time_max, image_key, badge, sort_order)
JOIN public.menu_categories AS category ON category.slug = item.category_slug;

CREATE FUNCTION public.place_food_order(
  p_customer_name TEXT,
  p_customer_phone TEXT,
  p_delivery_address TEXT,
  p_payment_method TEXT,
  p_items JSONB
)
RETURNS TABLE (order_number TEXT, total_cents INTEGER, status TEXT)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
  v_line JSONB;
  v_slug TEXT;
  v_quantity_text TEXT;
  v_menu_item_id UUID;
  v_item_name TEXT;
  v_subtotal INTEGER;
  v_delivery_fee INTEGER;
  v_order_id UUID;
  v_order_number TEXT;
BEGIN
  IF p_customer_name IS NULL OR char_length(btrim(p_customer_name)) NOT BETWEEN 1 AND 80 THEN
    RAISE EXCEPTION 'Enter a name between 1 and 80 characters.';
  END IF;
  IF p_customer_phone IS NULL OR char_length(btrim(p_customer_phone)) NOT BETWEEN 7 AND 24 THEN
    RAISE EXCEPTION 'Enter a phone number between 7 and 24 characters.';
  END IF;
  IF p_delivery_address IS NULL OR char_length(btrim(p_delivery_address)) NOT BETWEEN 1 AND 160 THEN
    RAISE EXCEPTION 'Enter a delivery address between 1 and 160 characters.';
  END IF;
  IF p_payment_method IS NULL OR p_payment_method NOT IN ('cash_on_delivery', 'card_on_delivery') THEN
    RAISE EXCEPTION 'Choose a supported payment method.';
  END IF;
  IF jsonb_typeof(p_items) IS DISTINCT FROM 'array' THEN
    RAISE EXCEPTION 'An order must contain between 1 and 30 menu items.';
  END IF;
  IF jsonb_array_length(p_items) NOT BETWEEN 1 AND 30 THEN
    RAISE EXCEPTION 'An order must contain between 1 and 30 menu items.';
  END IF;

  FOR v_line IN
    SELECT entry.value FROM jsonb_array_elements(p_items) AS entry(value)
  LOOP
    IF jsonb_typeof(v_line) IS DISTINCT FROM 'object' THEN
      RAISE EXCEPTION 'Each order item must be an object.';
    END IF;
    v_slug := v_line ->> 'slug';
    v_quantity_text := v_line ->> 'quantity';
    IF v_slug IS NULL OR v_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' THEN
      RAISE EXCEPTION 'An order item has an invalid menu item.';
    END IF;
    IF COALESCE(v_quantity_text, '') !~ '^(1|[2-9]|[1-4][0-9]|50)$' THEN
      RAISE EXCEPTION 'Item quantities must be between 1 and 50.';
    END IF;
    SELECT item.id, item.name
      INTO v_menu_item_id, v_item_name
      FROM public.menu_items AS item
      JOIN public.menu_categories AS category ON category.id = item.category_id
      WHERE item.slug = v_slug
        AND item.is_available = true
        AND category.is_available = true;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'A menu item in this order is no longer available.';
    END IF;
  END LOOP;

  IF EXISTS (
    SELECT entry.value ->> 'slug'
    FROM jsonb_array_elements(p_items) AS entry(value)
    GROUP BY entry.value ->> 'slug'
    HAVING count(*) > 1
  ) THEN
    RAISE EXCEPTION 'An order can only list each menu item once.';
  END IF;

  SELECT sum(item.price_cents * (entry.value ->> 'quantity')::INTEGER)::INTEGER
    INTO v_subtotal
    FROM jsonb_array_elements(p_items) AS entry(value)
    JOIN public.menu_items AS item ON item.slug = entry.value ->> 'slug';
  v_delivery_fee := CASE WHEN v_subtotal >= 2500 THEN 0 ELSE 250 END;
  v_order_number := 'GS-' || upper(substr(replace(pg_catalog.gen_random_uuid()::TEXT, '-', ''), 1, 8));

  INSERT INTO public.food_orders (
    order_number, customer_name, customer_phone, delivery_address,
    payment_method, subtotal_cents, delivery_fee_cents, total_cents
  )
  VALUES (
    v_order_number, btrim(p_customer_name), btrim(p_customer_phone), btrim(p_delivery_address),
    p_payment_method, v_subtotal, v_delivery_fee, v_subtotal + v_delivery_fee
  )
  RETURNING id INTO v_order_id;

  INSERT INTO public.food_order_items (
    order_id, menu_item_id, menu_slug, item_name,
    unit_price_cents, quantity, line_total_cents
  )
  SELECT v_order_id, item.id, item.slug, item.name, item.price_cents,
         (entry.value ->> 'quantity')::INTEGER,
         item.price_cents * (entry.value ->> 'quantity')::INTEGER
    FROM jsonb_array_elements(p_items) AS entry(value)
    JOIN public.menu_items AS item ON item.slug = entry.value ->> 'slug';

  RETURN QUERY
    SELECT order_row.order_number, order_row.total_cents, order_row.status
    FROM public.food_orders AS order_row
    WHERE order_row.id = v_order_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.place_food_order(TEXT, TEXT, TEXT, TEXT, JSONB)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.place_food_order(TEXT, TEXT, TEXT, TEXT, JSONB)
  TO anon, authenticated;
