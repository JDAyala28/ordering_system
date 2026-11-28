# Goodside database setup

The ordering app uses a Supabase PostgreSQL database. The SQL migration creates and seeds the menu, stores customer orders and item/price snapshots, and exposes a validated checkout function. The browser never receives database access to private order tables; it can only read the available menu and call the checkout function.

## Set up Supabase

1. Create a Supabase project.
2. In the Supabase Dashboard, open **SQL Editor**, paste in [`drizzle/migration/0001_food_ordering_system.sql`](./drizzle/migration/0001_food_ordering_system.sql), and run it once.
3. Copy the project's **Project URL** and **anon/public key** from **Project Settings → API**.
4. Put those two values in [`src/config.js`](./src/config.js).
5. Serve the project from a local web server or your web host, then reload the app. A `file://` page may not be allowed to make requests to Supabase.

Only the public anon key belongs in the browser. **Never** put the service-role key in `src/config.js` or any other client-side file.

## Tables

- `menu_categories` and `menu_items` store the live, editable menu and prices.
- `food_orders` stores contact, delivery, payment-method, status, and server-calculated total details.
- `food_order_items` stores a price/name snapshot for each item, so later menu edits do not change past orders.

The public app can read available menu rows and execute `place_food_order`. It cannot directly read customer/order records or insert arbitrary prices. Checkout validates menu slugs and quantities and calculates prices and delivery fees inside PostgreSQL.

Orders currently support cash or card **at delivery**; payment is recorded as a method choice, not processed by a payment provider. Anonymous order creation is suitable for a demo, but a public launch should add server-side abuse controls (such as rate limiting or CAPTCHA) and an authenticated staff workflow for viewing and updating orders.

The app's **Your orders** list is saved in the current browser. Private order records are deliberately not readable by anonymous visitors; cross-device order lookup and staff order management need an authenticated backend workflow.

## Demo mode

If both Supabase settings in `src/config.js` are empty, the app uses its built-in sample menu and saves demo orders in the current browser. No database or payment processing is involved. If settings are partially filled or the database cannot be reached, the app shows a connection warning and disables checkout instead of silently creating a local order.
