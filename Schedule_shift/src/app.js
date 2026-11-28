const demoMenu = [
  { id: "green-goddess", name: "Green Goddess Bowl", category: "Bowls", price: 14.5, description: "Avocado, quinoa, cucumber, herbs & our bright green dressing.", time: "15–20 min", tag: "BESTSELLER", image: "photo-1512621776951-a57141f2eefd" },
  { id: "crispy-chicken", name: "Crispy Chicken Club", category: "Sandwiches", price: 13.25, description: "Buttermilk chicken, crunchy slaw, pickles & comeback sauce.", time: "15–20 min", tag: "HOUSE FAVORITE", image: "photo-1606755962773-d324e0a13086" },
  { id: "sunshine-bowl", name: "Sunshine Grain Bowl", category: "Bowls", price: 15.0, description: "Roasted sweet potato, warm grains, feta & tahini drizzle.", time: "15–20 min", tag: "", image: "photo-1512621776951-a57141f2eefd" },
  { id: "tomato-toast", name: "Garden Tomato Toast", category: "Sandwiches", price: 11.5, description: "Whipped ricotta, heirloom tomato, basil & toasted sourdough.", time: "10–15 min", tag: "", image: "photo-1525351484163-7529414344d8" },
  { id: "lemon-pasta", name: "Lemon Butter Pasta", category: "Mains", price: 16.0, description: "Silky lemon sauce, parmesan, cracked pepper & fresh parsley.", time: "15–20 min", tag: "COMFORT FOOD", image: "photo-1473093295043-cdd812d0e601" },
  { id: "miso-salmon", name: "Miso Glazed Salmon", category: "Mains", price: 18.5, description: "Sweet-savory glazed salmon, jasmine rice & sesame greens.", time: "20–25 min", tag: "", image: "photo-1467003909585-2f8a72700288" },
  { id: "lemonade", name: "House Lemonade", category: "Drinks", price: 4.0, description: "Fresh-squeezed lemons, a little honey, lots of sunshine.", time: "2 min", tag: "", image: "photo-1544145945-f90425340c7e" },
  { id: "brownie", name: "Warm Fudge Brownie", category: "Sweet things", price: 6.5, description: "Deep chocolate, flaky salt, baked fresh every morning.", time: "5 min", tag: "A LITTLE TREAT", image: "photo-1606313564200-e75d5e30476c" },
];

const demoCategories = ["Everything", "Bowls", "Sandwiches", "Mains", "Drinks", "Sweet things"];
const DELIVERY_FEE = 2.5;
const FREE_DELIVERY_AT = 25;
const CART_KEY = "goodside-cart-v1";
const ORDERS_KEY = "goodside-orders-v1";
const imageUrl = (image, width = 560) => `https://images.unsplash.com/${image}?auto=format&fit=crop&w=${width}&q=80`;
const dollars = (amount) => `$${amount.toFixed(2)}`;
const databaseConfig = window.GOODSIDE_CONFIG || {};
const databaseEnabled = Boolean(
  String(databaseConfig.supabaseUrl || "").trim() || String(databaseConfig.supabaseAnonKey || "").trim(),
);

const state = {
  menu: demoMenu,
  categories: demoCategories,
  category: "Everything",
  search: "",
  cart: loadStorage(CART_KEY, {}),
  orders: loadStorage(ORDERS_KEY, []),
  databaseReady: !databaseEnabled,
  toastTimer: null,
};

function loadStorage(key, fallback) {
  try {
    const stored = JSON.parse(localStorage.getItem(key));
    return stored ?? fallback;
  } catch (error) {
    console.warn(`Could not read ${key} from local storage.`, error);
    return fallback;
  }
}

function saveStorage(key, value) {
  try {
    localStorage.setItem(key, JSON.stringify(value));
  } catch (error) {
    showToast("Couldn't save this on your device. Check your browser storage settings.");
    console.error(`Could not save ${key} to local storage.`, error);
  }
}

function updateDatabaseStatus(message, connected = false) {
  const status = document.querySelector("#database-status");
  status.textContent = message;
  status.classList.toggle("connected", connected);
}

async function requestDatabase(path, options = {}) {
  const projectUrl = String(databaseConfig.supabaseUrl || "").trim().replace(/\/+$/, "");
  const anonKey = String(databaseConfig.supabaseAnonKey || "").trim();
  if (!projectUrl || !anonKey) {
    throw new Error("Add both the Supabase project URL and anon key in src/config.js.");
  }

  const response = await fetch(`${projectUrl}/rest/v1/${path}`, {
    ...options,
    headers: {
      apikey: anonKey,
      Authorization: `Bearer ${anonKey}`,
      "Content-Type": "application/json",
      ...options.headers,
    },
  });
  const responseText = await response.text();
  let result = null;
  if (responseText) {
    try {
      result = JSON.parse(responseText);
    } catch (error) {
      throw new Error("The database returned an unreadable response.");
    }
  }
  if (!response.ok) {
    throw new Error(result?.message || `Database request failed (${response.status}).`);
  }
  return result;
}

async function initializeDatabase() {
  if (!databaseEnabled) {
    updateDatabaseStatus("Demo mode — orders stay in this browser. Add Supabase settings in src/config.js to save orders to a database.");
    return;
  }

  updateDatabaseStatus("Connecting to the menu database…");
  try {
    const [categories, items] = await Promise.all([
      requestDatabase("menu_categories?select=id,name,sort_order&is_available=eq.true&order=sort_order.asc"),
      requestDatabase("menu_items?select=category_id,slug,name,description,price_cents,prep_time_min,prep_time_max,image_key,badge&is_available=eq.true&order=sort_order.asc"),
    ]);
    if (!Array.isArray(categories) || !Array.isArray(items) || categories.length === 0) {
      throw new Error("The database has no available menu categories. Check the setup migration.");
    }
    const categoryNames = new Map(categories.map((category) => [category.id, category.name]));
    state.menu = items
      .filter((item) => categoryNames.has(item.category_id))
      .map((item) => ({
        id: item.slug,
        name: item.name,
        category: categoryNames.get(item.category_id),
        price: item.price_cents / 100,
        description: item.description,
        time: `${item.prep_time_min}–${item.prep_time_max} min`,
        tag: item.badge || "",
        image: /^[a-zA-Z0-9-]+$/.test(item.image_key || "") ? item.image_key : "photo-1512621776951-a57141f2eefd",
      }));
    state.categories = ["Everything", ...categories.map((category) => category.name)];
    state.category = state.categories.includes(state.category) ? state.category : "Everything";
    state.databaseReady = true;
    document.querySelector("#place-order-label").textContent = "Place order";
    document.querySelector("#checkout-disclaimer").textContent = "Payment is handled in person at delivery.";
    updateDatabaseStatus("Connected — menu and new orders are saved in your Supabase database.", true);
    renderCategories();
    renderMenu();
    renderCart();
  } catch (error) {
    state.databaseReady = false;
    updateDatabaseStatus(`Database unavailable — checkout is disabled. ${error.message}`);
    renderCart();
    showToast("Couldn't connect to the ordering database.");
    console.error("Could not load the database menu.", error);
  }
}

function renderCategories() {
  const nav = document.querySelector("#category-list");
  nav.innerHTML = state.categories.map((category) => `
    <button class="category-chip ${category === state.category ? "active" : ""}" type="button" data-category="${escapeHtml(category)}" aria-pressed="${category === state.category}">
      ${escapeHtml(category)}
    </button>
  `).join("");
}

function renderMenu() {
  const filtered = state.menu.filter((item) => {
    const categoryMatches = state.category === "Everything" || item.category === state.category;
    const searchMatches = `${item.name} ${item.description} ${item.category}`.toLowerCase().includes(state.search.toLowerCase());
    return categoryMatches && searchMatches;
  });
  const title = state.search
    ? `Results for “${escapeHtml(state.search)}”`
    : state.category === "Everything" ? "Made fresh for you" : escapeHtml(state.category);
  document.querySelector("#menu-intro").innerHTML = `<h3>${title}</h3><span>${filtered.length} delicious ${filtered.length === 1 ? "thing" : "things"}</span>`;
  const grid = document.querySelector("#menu-grid");
  if (!filtered.length) {
    grid.innerHTML = '<div class="no-results">Nothing on the menu just yet. Try another search.</div>';
    return;
  }
  grid.innerHTML = filtered.map((item) => `
    <article class="menu-card">
      <div class="menu-photo" style="background-image:url('${imageUrl(item.image)}')">
        ${item.tag ? `<span class="popular-tag">${escapeHtml(item.tag)}</span>` : ""}
      </div>
      <div class="menu-card-body">
        <div class="menu-card-title-row"><h3>${escapeHtml(item.name)}</h3><span class="price">${dollars(item.price)}</span></div>
        <p>${escapeHtml(item.description)}</p>
        <div class="menu-card-bottom"><span>◷ &nbsp;${escapeHtml(item.time)}</span><button class="add-button" type="button" data-add="${escapeHtml(item.id)}" aria-label="Add ${escapeHtml(item.name)} to bag">+</button></div>
      </div>
    </article>
  `).join("");
}

function getCartLines() {
  return Object.entries(state.cart)
    .map(([id, quantity]) => ({ item: state.menu.find((entry) => entry.id === id), quantity }))
    .filter((line) => line.item && Number.isInteger(line.quantity) && line.quantity > 0);
}

function renderCart() {
  const lines = getCartLines();
  const count = lines.reduce((sum, line) => sum + line.quantity, 0);
  const subtotal = lines.reduce((sum, line) => sum + line.item.price * line.quantity, 0);
  const delivery = subtotal === 0 || subtotal >= FREE_DELIVERY_AT ? 0 : DELIVERY_FEE;
  const total = subtotal + delivery;
  document.querySelector("#cart-count").textContent = count;
  document.querySelector("#mobile-cart-count").textContent = count;
  document.querySelector("#cart-empty").hidden = count > 0;
  document.querySelector("#cart-summary").hidden = count === 0;
  document.querySelector("#subtotal").textContent = dollars(subtotal);
  document.querySelector("#delivery-fee").textContent = delivery === 0 ? (count ? "FREE" : dollars(0)) : dollars(delivery);
  document.querySelector("#total").textContent = dollars(total);
  document.querySelector("#checkout-total").textContent = dollars(total);
  document.querySelector("#checkout-button").disabled = !state.databaseReady;
  document.querySelector("#free-delivery-hint").textContent =
    count === 0 || subtotal >= FREE_DELIVERY_AT ? "" : `Add ${dollars(FREE_DELIVERY_AT - subtotal)} more for free delivery`;

  document.querySelector("#cart-items").innerHTML = lines.map(({ item, quantity }) => `
    <div class="cart-item">
      <div class="cart-item-thumb" style="background-image:url('${imageUrl(item.image, 120)}')"></div>
      <div class="cart-item-info">
        <strong>${escapeHtml(item.name)}</strong><small>${dollars(item.price)} each</small>
        <div class="quantity-control" aria-label="Quantity for ${item.name}">
          <button type="button" data-quantity="-1" data-id="${escapeHtml(item.id)}" aria-label="Remove one ${escapeHtml(item.name)}">−</button>
          <span>${quantity}</span>
          <button type="button" data-quantity="1" data-id="${escapeHtml(item.id)}" aria-label="Add one ${escapeHtml(item.name)}">+</button>
        </div>
      </div>
      <span class="cart-item-price">${dollars(item.price * quantity)}</span>
    </div>
  `).join("");
}

function addToCart(id, amount = 1) {
  const item = state.menu.find((entry) => entry.id === id);
  if (!item) {
    showToast("That menu item isn't available right now.");
    return;
  }
  state.cart[id] = Math.max(0, (state.cart[id] || 0) + amount);
  if (state.cart[id] === 0) delete state.cart[id];
  saveStorage(CART_KEY, state.cart);
  renderCart();
  showToast(amount > 0 ? `${item.name} added to your bag` : `${item.name} removed from your bag`);
}

function openDialog(id) {
  const dialog = document.getElementById(id);
  if (dialog && !dialog.open) dialog.showModal();
}

function showToast(message) {
  const toast = document.querySelector("#toast");
  toast.textContent = message;
  toast.classList.add("visible");
  clearTimeout(state.toastTimer);
  state.toastTimer = setTimeout(() => toast.classList.remove("visible"), 2400);
}

function escapeHtml(value) {
  return value.replace(/[&<>"']/g, (character) => ({
    "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
  })[character]);
}

function renderOrderHistory() {
  const container = document.querySelector("#order-history");
  if (!state.orders.length) {
    container.innerHTML = '<div class="history-empty">Your next good meal is just a few clicks away.</div>';
    return;
  }
  container.innerHTML = [...state.orders].reverse().map((order) => `
    <article class="history-order">
      <div class="history-order-head"><span>Order ${escapeHtml(order.number)}</span><strong>${dollars(order.total)}</strong></div>
      <p>${escapeHtml(order.items)}<br>${escapeHtml(order.date)} · ${escapeHtml(paymentLabel(order.payment))}</p>
      <span class="history-status">${order.database ? "Confirmed · Database order" : "Confirmed · Demo order"}</span>
    </article>
  `).join("");
}

function paymentLabel(payment) {
  if (payment === "cash_on_delivery") return "Cash on delivery";
  if (payment === "card_on_delivery") return "Card on delivery";
  return payment;
}

async function handleCheckout(event) {
  event.preventDefault();
  if (!state.databaseReady) {
    showToast("Connect the database before placing an order.");
    return;
  }
  const lines = getCartLines();
  if (!lines.length) {
    showToast("Add something to your bag before checking out.");
    return;
  }
  const form = event.currentTarget;
  if (!form.reportValidity()) return;

  const formData = new FormData(form);
  const subtotal = lines.reduce((sum, line) => sum + line.item.price * line.quantity, 0);
  const payment = String(formData.get("payment"));
  const customerName = String(formData.get("name")).trim();
  const orderDetails = {
    name: customerName,
    address: String(formData.get("address")).trim(),
    payment,
    items: lines.map(({ item, quantity }) => `${quantity}× ${item.name}`).join(", "),
    date: new Intl.DateTimeFormat(undefined, { dateStyle: "medium", timeStyle: "short" }).format(new Date()),
  };
  if (!orderDetails.name || !orderDetails.address) {
    showToast("Please enter your name and delivery address.");
    return;
  }

  const submitButton = form.querySelector('button[type="submit"]');
  submitButton.disabled = true;
  try {
    let order;
    if (databaseEnabled) {
      const savedOrders = await requestDatabase("rpc/place_food_order", {
        method: "POST",
        body: JSON.stringify({
          p_customer_name: orderDetails.name,
          p_customer_phone: String(formData.get("phone")).trim(),
          p_delivery_address: orderDetails.address,
          p_payment_method: payment,
          p_items: lines.map(({ item, quantity }) => ({ slug: item.id, quantity })),
        }),
      });
      const savedOrder = Array.isArray(savedOrders) ? savedOrders[0] : null;
      if (!savedOrder || typeof savedOrder.order_number !== "string" || !Number.isInteger(savedOrder.total_cents)) {
        throw new Error("The database did not confirm the order. Please try again.");
      }
      order = {
        ...orderDetails,
        number: savedOrder.order_number,
        total: savedOrder.total_cents / 100,
        database: true,
      };
    } else {
      order = {
        ...orderDetails,
        number: `GS-${Math.random().toString(36).slice(2, 8).toUpperCase()}`,
        total: subtotal + (subtotal >= FREE_DELIVERY_AT ? 0 : DELIVERY_FEE),
        database: false,
      };
    }

    state.orders.push(order);
    saveStorage(ORDERS_KEY, state.orders);
    state.cart = {};
    saveStorage(CART_KEY, state.cart);
    renderCart();
    document.querySelector(".cart-panel").classList.remove("mobile-open");
    form.reset();
    document.querySelector("#confirmation-message").textContent =
      `Thanks, ${customerName.split(/\s+/)[0]}! ${databaseEnabled ? "Your order is saved and in the kitchen." : "Your demo order is in the kitchen."}`;
    document.querySelector("#confirmation-number").textContent =
      `Order ${order.number} · ${dollars(order.total)} · ${paymentLabel(payment)}`;
    document.querySelector("#checkout-dialog").close();
    openDialog("confirmation-dialog");
  } catch (error) {
    showToast(`Order wasn't placed. ${error.message}`);
    console.error("Could not place the food order.", error);
  } finally {
    submitButton.disabled = false;
  }
}

document.querySelector("#category-list").addEventListener("click", (event) => {
  const button = event.target.closest("[data-category]");
  if (!button) return;
  state.category = button.dataset.category;
  renderCategories();
  renderMenu();
});

document.querySelector("#menu-grid").addEventListener("click", (event) => {
  const button = event.target.closest("[data-add]");
  if (button) addToCart(button.dataset.add);
});

document.querySelector("#cart-items").addEventListener("click", (event) => {
  const button = event.target.closest("[data-quantity]");
  if (button) addToCart(button.dataset.id, Number(button.dataset.quantity));
});

document.querySelector("#menu-search").addEventListener("input", (event) => {
  state.search = event.target.value.trim();
  renderMenu();
});

document.querySelector("#checkout-button").addEventListener("click", () => {
  if (!getCartLines().length) {
    showToast("Your bag is empty — add something delicious first.");
    return;
  }
  openDialog("checkout-dialog");
});

document.querySelector("#checkout-form").addEventListener("submit", handleCheckout);
document.querySelector("#orders-button").addEventListener("click", () => {
  renderOrderHistory();
  openDialog("orders-dialog");
});

document.querySelector("#mobile-cart-button").addEventListener("click", () => {
  document.querySelector(".cart-panel").classList.toggle("mobile-open");
});

document.querySelector("#close-mobile-cart").addEventListener("click", () => {
  document.querySelector(".cart-panel").classList.remove("mobile-open");
});

document.querySelectorAll("[data-close]").forEach((button) => {
  button.addEventListener("click", () => document.getElementById(button.dataset.close).close());
});

document.querySelectorAll(".app-dialog").forEach((dialog) => {
  dialog.addEventListener("click", (event) => {
    if (event.target === dialog) dialog.close();
  });
});

document.addEventListener("keydown", (event) => {
  if (event.key === "/" && !["INPUT", "TEXTAREA"].includes(document.activeElement.tagName)) {
    event.preventDefault();
    document.querySelector("#menu-search").focus();
  }
  if (event.key === "Escape") document.querySelector(".cart-panel").classList.remove("mobile-open");
});

renderCategories();
renderMenu();
renderCart();
void initializeDatabase();
