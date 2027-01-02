import { api, renderNav, peso, longDate, time, esc, param, footer, fmt, countTo, bump, paySheet, toast, daysUntil, reveal, pixel, loginUrl } from "./app.js";

const me = await renderNav("events");
document.querySelector("#footer").innerHTML = footer();
reveal();

const page = document.querySelector("#main");
let event;
try {
  event = await api(`/api/events/${param("id")}`);
} catch {
  page.innerHTML = `<div class="wrap empty"><h1 class="h2">We couldn't find that event</h1><p><a class="link-arrow" href="/#events">See all events</a></p></div>`;
  throw new Error("not found");
}
document.title = `${event.title} · SEVS`;

const now = new Date();
const open = event.status === "published" && new Date(event.endTime) > now;
const onSale = (t) => open && now >= new Date(t.salesStart) && now <= new Date(t.salesEnd);
const qty = Object.fromEntries(event.ticketTypes.map((t) => [t.id, 0]));
const d = daysUntil(event.startTime);

page.innerHTML = `
  <section class="event-hero">
    <div class="wrap">
      <a class="back fade-up" href="/#events">‹ All events</a>
      <p class="eyebrow fade-up" style="--d:80">${esc(event.category.name)} · Hosted by ${esc(event.organization.name)}</p>
      <h1 class="h1" style="view-transition-name: event-${event.id}">${esc(event.title)}</h1>
      <div class="countdown fade-up" style="--d:160" id="countdown" role="timer" aria-live="off"></div>
      <div class="facts fade-up" style="--d:200">
        <div><span>Date</span><b>${longDate(event.startTime)}</b></div>
        <div><span>Time</span><b>${time(event.startTime)} – ${time(event.endTime)}</b></div>
        <div><span>Venue</span><b>${esc(event.venue.name)}</b></div>
      </div>
    </div>
  </section>
  <section class="wrap event-body">
    <div class="prose">
      <div class="about reveal">
        <span class="bracket">01 — About</span>
        <p class="about-text">${esc(event.description ?? `${event.title} is happening at ${event.venue.name}. Grab your seat before tickets run out.`)}</p>
      </div>
      <div class="host reveal" style="--i:1">
        <span class="host-mark" aria-hidden="true">${esc(event.organization.shortName)}</span>
        <div>
          <span class="bracket">Hosted by</span>
          <b>${esc(event.organization.name)}</b>
          ${event.organization.description ? `<p>${esc(event.organization.description)}</p>` : ""}
        </div>
      </div>
      <div class="spec reveal" style="--i:2">
        <span class="bracket">02 — Details</span>
        <dl>
          <div><dt>${pixel("eye")}Venue</dt><dd><b>${esc(event.venue.name)}</b><span>${esc(event.venue.building)}${event.venue.room ? `, Room ${esc(event.venue.room)}` : ""} · ${event.venue.capacity} seats</span></dd></div>
          <div><dt>${pixel("bolt")}Doors</dt><dd><b>${time(new Date(new Date(event.startTime) - 18e5))}</b><span>30 minutes before the ${time(event.startTime)} start${d > 0 ? ` · in ${d} day${d === 1 ? "" : "s"}` : ""}</span></dd></div>
          <div><dt>${pixel("ticket")}Sales close</dt><dd><b>${fmt(event.ticketTypes[0]?.salesEnd ?? event.startTime, { month: "long", day: "numeric" })}</b><span>Unpaid bookings hold your seats for 24 hours</span></dd></div>
          <div><dt>${pixel("star")}Category</dt><dd><b>${esc(event.category.name)}</b><span>${esc(event.category.description ?? "")}</span></dd></div>
        </dl>
      </div>
    </div>
    <aside class="checkout" aria-labelledby="get-title">
      <div class="checkout-head scan">
        <span class="bracket">Admit · ${esc(event.organization.shortName)}</span>
        <h2 id="get-title">${event.status === "cancelled" ? "This event was cancelled" : new Date(event.endTime) <= now ? "This event has ended" : open ? "Get tickets" : "Not open for booking"}</h2>
        <p>${me ? `Booking as ${esc(me.firstName)} ${esc(me.lastName)}` : `<a href="${esc(loginUrl())}">Sign in</a> to book`}</p>
      </div>
      <div class="checkout-body">
        <div id="tiers"></div>
        <div class="total"><span class="bracket">Total</span><b id="total" class="num" aria-live="polite">${peso(0)}</b></div>
        <button class="btn btn-primary btn-block" id="book" type="button" disabled>Select tickets</button>
        <p class="note">You'll review and pay on the next step.</p>
      </div>
    </aside>
  </section>`;

// D-day countdown: ticks every second until doors open, then switches to live/ended states
const cd = document.querySelector("#countdown");
const start = new Date(event.startTime), end = new Date(event.endTime);
const units = [["Days", 864e5], ["Hours", 36e5], ["Minutes", 6e4], ["Seconds", 1e3]];
function drawCountdown() {
  const t = Date.now();
  if (t >= end) { cd.innerHTML = `<p class="cd-state"><span class="bracket">D-day passed</span> This event has ended.</p>`; return false; }
  if (t >= start) { cd.innerHTML = `<p class="cd-state live"><span class="bracket">D-day</span> Happening now at ${esc(event.venue.name)}</p>`; return false; }
  let left = start - t;
  const parts = units.map(([, ms]) => { const v = Math.floor(left / ms); left -= v * ms; return v; });
  if (!cd.firstElementChild?.classList.contains("cd-head")) {
    cd.innerHTML = `<p class="cd-head"><span class="bracket">Countdown to D-day</span><span class="cd-dday">${fmt(start, { weekday: "short", month: "short", day: "numeric" })} · ${time(start)}</span></p>
      <div class="cd-cells">${units.map(([label], i) => `<div class="cd-cell"><b class="cd-num" data-u="${i}"><span>--</span></b><span>${label}</span></div>`).join("")}</div>`;
    cd.setAttribute("aria-label", "");
  }
  parts.forEach((v, i) => {
    const el = cd.querySelector(`[data-u="${i}"]`);
    const txt = String(v).padStart(2, "0");
    if (el.dataset.v === txt) return;
    el.dataset.v = txt;
    el.innerHTML = `<span class="roll">${txt}</span>`;
  });
  cd.setAttribute("aria-label", `${parts[0]} days, ${parts[1]} hours and ${parts[2]} minutes until ${event.title} starts`);
  return true;
}
if (drawCountdown()) {
  const timer = setInterval(() => { if (!drawCountdown()) clearInterval(timer); }, 1000);
}

reveal(page);
const setNotch = () => { const h = document.querySelector(".checkout-head"); h && document.querySelector(".checkout").style.setProperty("--notch", `${h.offsetHeight - 12}px`); };
setNotch(); addEventListener("resize", setNotch);
const tiersEl = document.querySelector("#tiers");
const buybar = document.querySelector("#buybar");

function drawTiers() {
  tiersEl.innerHTML = event.ticketTypes.map((t) => {
    const left = t.remaining, avail = onSale(t) && left > 0, q = qty[t.id];
    const soldPct = Math.round(((t.quantity - left) / t.quantity) * 100);
    const note = !onSale(t) ? "Not on sale" : left === 0 ? "Sold out" : left <= 10 ? `<span class="low">Only ${left} left</span>` : `${left} left`;
    return `
      <div class="tier ${q ? "on" : ""} ${avail ? "" : "off"}">
        <div>
          <b>${esc(t.name)}</b>
          <small><em>${Number(t.price) === 0 ? "Free" : peso(t.price)}</em> · ${note}</small>
          <div class="meter" title="${soldPct}% sold"><i style="width:${Math.max(soldPct, 3)}%"></i></div>
        </div>
        <div class="stepper" role="group" aria-label="${esc(t.name)} tickets">
          <button type="button" data-id="${t.id}" data-d="-1" aria-label="One fewer ${esc(t.name)}" ${q === 0 ? "disabled" : ""}>−</button>
          <output id="q-${t.id}" aria-live="polite">${q}</output>
          <button type="button" data-id="${t.id}" data-d="1" aria-label="One more ${esc(t.name)}" ${!avail || q >= Math.min(left, 10) ? "disabled" : ""}>+</button>
        </div>
      </div>`;
  }).join("");
}

function updateTotals() {
  const total = event.ticketTypes.reduce((s, t) => s + qty[t.id] * Number(t.price), 0);
  const count = Object.values(qty).reduce((a, b) => a + b, 0);
  countTo(document.querySelector("#total"), total, { format: peso, duration: 500 });
  countTo(document.querySelector("#bar-total"), total, { format: peso, duration: 500 });
  const label = count ? `Book ${count} ticket${count > 1 ? "s" : ""}` : "Select tickets";
  for (const b of [document.querySelector("#book"), document.querySelector("#bar-book")]) { b.disabled = count === 0; b.textContent = count ? label : b.id === "bar-book" ? "Book" : label; }
  buybar.classList.toggle("show", count > 0 && !bookInView);
  buybar.setAttribute("aria-hidden", String(count === 0));
  document.body.classList.toggle("has-buybar", count > 0);
}

// Hide the mobile bar while the card's own Book button is on screen
let bookInView = false;
new IntersectionObserver(([e]) => { bookInView = e.isIntersecting; updateTotals(); }).observe(document.querySelector("#book"));

tiersEl.addEventListener("click", (e) => {
  const b = e.target.closest("button[data-id]");
  if (!b || b.disabled) return;
  const id = b.dataset.id;
  qty[id] += Number(b.dataset.d);
  drawTiers();
  bump(document.querySelector(`#q-${id}`));
  tiersEl.querySelector(`button[data-id="${id}"][data-d="${b.dataset.d}"]`)?.focus();
  updateTotals();
});
drawTiers();
updateTotals();

async function book(e) {
  if (!me) return void (location.href = loginUrl());
  const btn = e.currentTarget;
  btn.disabled = true;
  const label = btn.textContent;
  btn.innerHTML = `<span class="spinner" aria-hidden="true"></span>Holding seats`;
  try {
    const lines = Object.entries(qty).filter(([, q]) => q > 0).map(([id, q]) => ({ ticketTypeId: Number(id), quantity: q }));
    const booking = await api("/api/bookings", { method: "POST", body: JSON.stringify({ lines }) });
    booking.items.forEach((i) => (i.ticketType = event.ticketTypes.find((t) => t.id === i.ticketTypeId)));
    // Seats are now held: reflect that and reset the picker
    booking.items.forEach((i) => (i.ticketType.remaining -= i.quantity));
    Object.keys(qty).forEach((k) => (qty[k] = 0));
    drawTiers(); updateTotals();
    paySheet(booking, { onPaid: () => (location.href = `/ticket.html?id=${booking.id}&new=1`) });
  } catch (x) {
    toast(x.message, { error: true });
    btn.disabled = false;
    btn.textContent = label;
  }
}
document.querySelector("#book").addEventListener("click", book);
document.querySelector("#bar-book").addEventListener("click", book);
