// SEVS shared helpers: API, demo account, formatting, nav, motion, payment sheet, ticket asset.

export const api = async (path, options = {}) => {
  const res = await fetch(path, { headers: { "content-type": "application/json" }, ...options });
  const data = res.status === 204 ? null : await res.json();
  if (!res.ok) throw new Error(data?.error ?? `Request failed (${res.status})`);
  return data;
};

export const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
const TZ = "Asia/Manila";
export const peso = (n) => new Intl.NumberFormat("en-PH", { style: "currency", currency: "PHP", maximumFractionDigits: Number(n) % 1 ? 2 : 0 }).format(Number(n));
export const fmt = (d, opts) => new Intl.DateTimeFormat("en-PH", { timeZone: TZ, ...opts }).format(new Date(d));
export const day = (d) => fmt(d, { day: "2-digit" });
export const month = (d) => fmt(d, { month: "short" });
export const longDate = (d) => fmt(d, { weekday: "short", month: "short", day: "numeric", year: "numeric" });
export const time = (d) => fmt(d, { hour: "numeric", minute: "2-digit" });
export const code = (id) => `SEVS-${String(id).padStart(6, "0")}`;
export const esc = (s = "") => String(s).replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
export const param = (k) => new URLSearchParams(location.search).get(k);
export const methodName = (m) => ({ gcash: "GCash", card: "Card", cash: "Cash" })[m] ?? m;
export const bookingTotal = (b) => b.items.reduce((s, i) => s + i.quantity * Number(i.unitPrice), 0);
export const daysUntil = (d) => Math.ceil((new Date(d) - new Date()) / 864e5);

// ---------- Account ----------
/** Where to go after signing in. Only paths on this site are allowed. */
export const nextPath = () => {
  const url = new URL(param("next") ?? "/", location.origin);
  return url.origin === location.origin ? url.pathname + url.search + url.hash : "/";
};
export const loginUrl = () => `/login.html?next=${encodeURIComponent(location.pathname + location.search)}`;

/** Organizers and admins can create and manage events. */
export const canManage = (user) => user?.role === "organizer" || user?.role === "admin";

/** Draws the nav and returns the signed-in user, or null. Pages for one account pass { required: true }. */
export async function renderNav(active, { required = false } = {}) {
  const me = await api("/api/me");
  if (!me && required) { location.replace(loginUrl()); await new Promise(() => {}); }
  const nav = document.querySelector("#nav");
  nav.innerHTML = `
    <a class="skip" href="#main">Skip to content</a>
    <div class="wrap">
      <a class="brand" href="/" aria-label="SEVS home"><span class="brand-mark">${pixel("star")}</span>SEVS</a>
      <nav class="nav-links" aria-label="Main">
        <a href="/#events" ${active === "events" ? 'aria-current="page"' : ""}>Events</a>
        <a href="/tickets.html" ${active === "tickets" ? 'aria-current="page"' : ""}>My Tickets<span class="badge" id="ticket-count" hidden></span></a>
        ${canManage(me) ? `<a href="/manage.html" ${active === "manage" ? 'aria-current="page"' : ""}>Manage</a>` : ""}
      </nav>
      <span class="nav-spacer"></span>
      ${me ? `<span class="account"><span class="avatar" aria-hidden="true">${esc(me.firstName[0])}</span><span class="account-name">${esc(me.firstName)}</span><button id="sign-out" type="button">Sign out</button></span>`
        : active === "login" ? "" : `<a class="account account-in" href="${esc(loginUrl())}">Sign in</a>`}
    </div>`;
  document.querySelector("#sign-out")?.addEventListener("click", async () => {
    try { await api("/api/logout", { method: "POST" }); location.href = "/"; }
    catch (x) { toast(x.message, { error: true }); }
  });

  // Upcoming-ticket count badge
  if (me) api("/api/me/bookings").then((bs) => {
    const n = bs.filter((b) => b.status !== "cancelled" && new Date(b.items[0]?.ticketType.event.endTime) > new Date()).length;
    const badge = document.querySelector("#ticket-count");
    if (n) { badge.textContent = n; badge.hidden = false; }
  }).catch(() => {}); // the badge is a nicety: the page works without it

  // Nav: hairline once scrolled; slides away on scroll down, back on scroll up
  let last = scrollY;
  addEventListener("scroll", () => {
    const y = scrollY;
    nav.classList.toggle("scrolled", y > 8);
    nav.classList.toggle("hidden", y > 240 && y > last && !document.querySelector(".scrim.open"));
    last = y;
  }, { passive: true });
  return me;
}

// ---------- Motion helpers ----------
export function reveal(root = document) {
  const io = new IntersectionObserver((entries) => entries.forEach((e) => {
    if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); }
  }), { threshold: 0.12, rootMargin: "0px 0px -40px 0px" });
  root.querySelectorAll(".reveal, .reveal-chars").forEach((el) => io.observe(el));
}

/** Counts a number up (or rolls between values) with an ease-out curve. */
export function countTo(el, to, { format = (n) => Math.round(n).toLocaleString(), duration = 900 } = {}) {
  const from = Number(el.dataset.value ?? 0);
  el.dataset.value = to;
  if (reduced || from === to) { el.textContent = format(to); return; }
  const start = performance.now();
  const tick = (now) => {
    const t = Math.min(1, (now - start) / duration), e = 1 - Math.pow(1 - t, 4);
    el.textContent = format(from + (to - from) * e);
    if (t < 1) requestAnimationFrame(tick);
  };
  requestAnimationFrame(tick);
}

export const bump = (el) => { el.classList.remove("bump"); void el.offsetWidth; el.classList.add("bump"); };

/** Moves a pill-shaped "thumb" under the pressed button of a group. */
export function slideThumb(group) {
  let thumb = group.querySelector(".thumb");
  if (!thumb) { thumb = document.createElement("span"); thumb.className = "thumb"; group.prepend(thumb); }
  const on = group.querySelector('[aria-pressed="true"]');
  if (!on) return;
  if (group.classList.contains("segmented")) { thumb.style.transform = `translateX(${on.offsetLeft - 3}px)`; return; }
  thumb.style.width = `${on.offsetWidth}px`;
  thumb.style.transform = `translateX(${on.offsetLeft}px)`;
}

export function toast(message, { error = false, ms = 3200 } = {}) {
  let host = document.querySelector(".toasts");
  if (!host) { host = document.createElement("div"); host.className = "toasts"; host.setAttribute("role", "status"); document.body.append(host); }
  const t = document.createElement("div");
  t.className = `toast ${error ? "error" : ""}`;
  t.textContent = message;
  host.append(t);
  setTimeout(() => { t.classList.add("out"); t.addEventListener("animationend", () => t.remove()); }, ms);
}

/** Gold and maroon confetti burst (canvas, about 1.6 s). */
export function confetti() {
  if (reduced) return;
  const c = document.createElement("canvas");
  c.className = "confetti";
  document.body.append(c);
  const ctx = c.getContext("2d"), dpr = devicePixelRatio || 1;
  c.width = innerWidth * dpr; c.height = innerHeight * dpr; ctx.scale(dpr, dpr);
  const colors = ["#800000", "#f2b705", "#f8d96b", "#650000", "#fdf1c9"];
  const parts = Array.from({ length: 140 }, () => ({
    x: innerWidth / 2 + (Math.random() - 0.5) * 120, y: innerHeight * 0.32,
    vx: (Math.random() - 0.5) * 16, vy: -Math.random() * 15 - 5,
    w: 6 + Math.random() * 6, h: 8 + Math.random() * 10, r: Math.random() * 6, vr: (Math.random() - 0.5) * 0.4,
    c: colors[Math.floor(Math.random() * colors.length)],
  }));
  const start = performance.now();
  const frame = (now) => {
    const t = (now - start) / 1000;
    ctx.clearRect(0, 0, innerWidth, innerHeight);
    for (const p of parts) {
      p.vy += 0.45; p.vx *= 0.985; p.x += p.vx; p.y += p.vy; p.r += p.vr;
      ctx.save(); ctx.globalAlpha = Math.max(0, 1 - t / 2.2); ctx.translate(p.x, p.y); ctx.rotate(p.r);
      ctx.fillStyle = p.c; ctx.fillRect(-p.w / 2, -p.h / 2, p.w, p.h * Math.abs(Math.cos(p.r * 2))); ctx.restore();
    }
    t < 2.2 ? requestAnimationFrame(frame) : c.remove();
  };
  requestAnimationFrame(frame);
}

// ---------- Payment sheet (used by the event page and by pending tickets) ----------
export function paySheet(booking, { onPaid } = {}) {
  let scrim = document.querySelector("#pay-sheet");
  if (!scrim) {
    scrim = document.createElement("div");
    scrim.id = "pay-sheet";
    scrim.className = "scrim";
    scrim.innerHTML = `
      <div class="sheet" role="dialog" aria-modal="true" aria-labelledby="pay-title">
        <div class="grabber" aria-hidden="true"></div>
        <h2 id="pay-title">Pay for your tickets</h2>
        <p class="hold">● Seats held for 24 hours</p>
        <div class="segmented" role="group" aria-label="Payment method">
          <button type="button" aria-pressed="true" data-m="gcash">GCash</button>
          <button type="button" aria-pressed="false" data-m="card">Card</button>
          <button type="button" aria-pressed="false" data-m="cash">Cash</button>
        </div>
        <ul class="summary"></ul>
        <div class="total"><span>Total</span><b class="pay-total num"></b></div>
        <button class="btn btn-primary btn-block pay-go" type="button">Pay</button>
        <button class="btn btn-ghost btn-block pay-later" type="button" style="margin-top:10px">Pay later</button>
        <p class="note">Demo payment: no money is charged. Unpaid bookings are cancelled after 24 hours.</p>
      </div>`;
    document.body.append(scrim);
  }
  const seg = scrim.querySelector(".segmented"), go = scrim.querySelector(".pay-go");
  let method = "gcash";
  const total = bookingTotal(booking);
  scrim.querySelector(".summary").innerHTML = booking.items.map((i) =>
    `<li><span>${i.quantity}× ${esc(i.ticketType?.name ?? "Ticket")}</span><span>${peso(i.quantity * Number(i.unitPrice))}</span></li>`).join("");
  scrim.querySelector(".pay-total").textContent = peso(total);
  go.disabled = false;
  go.className = "btn btn-primary btn-block pay-go";
  const free = total === 0;
  const label = (m) => (free ? "Confirm free tickets" : `Pay ${peso(total)} with ${methodName(m)}`);
  seg.hidden = free;
  scrim.querySelector("#pay-title").textContent = free ? "Confirm your tickets" : "Pay for your tickets";
  go.textContent = label("gcash");
  seg.querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", b.dataset.m === "gcash"));

  const opener = document.activeElement;
  const close = () => {
    scrim.classList.remove("open");
    scrim.setAttribute("aria-hidden", "true");
    removeEventListener("keydown", onKey);
    opener?.focus?.();
  };
  const onKey = (e) => {
    if (e.key === "Escape") close();
    if (e.key === "Tab") { // keep focus inside the sheet
      const f = [...scrim.querySelectorAll("button:not([disabled])")];
      if (e.shiftKey && document.activeElement === f[0]) { e.preventDefault(); f.at(-1).focus(); }
      else if (!e.shiftKey && document.activeElement === f.at(-1)) { e.preventDefault(); f[0].focus(); }
    }
  };
  seg.onclick = (e) => {
    const b = e.target.closest("button");
    if (!b) return;
    method = b.dataset.m;
    seg.querySelectorAll("button").forEach((x) => x.setAttribute("aria-pressed", x === b));
    slideThumb(seg);
    go.textContent = label(method);
  };
  go.onclick = async () => {
    go.disabled = true;
    go.innerHTML = `<span class="spinner" aria-hidden="true"></span>Processing`;
    try {
      await api(`/api/bookings/${booking.id}/pay`, { method: "POST", body: JSON.stringify({ method, transactionRef: `DEMO-${booking.id}-${Date.now()}` }) });
      go.classList.add("done");
      go.innerHTML = `<svg class="tick" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>${free ? "Confirmed" : "Paid"}`;
      setTimeout(() => onPaid?.(), 650);
    } catch (x) {
      toast(x.message, { error: true });
      go.disabled = false;
      go.textContent = label(method);
    }
  };
  scrim.querySelector(".pay-later").onclick = () => { close(); toast("Saved to My Tickets. Pay within 24 hours to keep your seats."); };
  scrim.onclick = (e) => { if (e.target === scrim) close(); };

  scrim.setAttribute("aria-hidden", "false");
  requestAnimationFrame(() => { scrim.classList.add("open"); slideThumb(seg); go.focus(); });
  addEventListener("keydown", onKey);
  return close;
}

// ---------- Ticket asset ----------
/** Decorative barcode drawn from the booking code (not scannable). */
export function barcode(text) {
  let x = 0;
  const bars = [];
  for (const ch of text) {
    const n = ch.charCodeAt(0);
    for (let i = 0; i < 6; i++) {
      const w = (n >> i) & 1 ? 2.2 : 1;
      if (i % 2 === 0) bars.push(`<rect x="${x.toFixed(1)}" width="${w}" height="40"/>`);
      x += w + 1.1;
    }
  }
  return `<svg class="barcode" viewBox="0 0 ${x.toFixed(1)} 40" preserveAspectRatio="none" fill="currentColor" aria-hidden="true">${bars.join("")}</svg>`;
}

/** Decorative QR-style pattern seeded by the booking code (not a real QR code). */
function pattern(text, n = 21) {
  let seed = [...text].reduce((h, c) => (h * 31 + c.charCodeAt(0)) >>> 0, 7);
  const rnd = () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 2 ** 32);
  const cells = [];
  const finder = (x, y) => (x < 7 && y < 7) || (x > n - 8 && y < 7) || (x < 7 && y > n - 8);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) if (!finder(x, y) && rnd() > 0.5) cells.push(`<rect x="${x}" y="${y}" width="1" height="1"/>`);
  const eye = (x, y) => `<rect x="${x + .5}" y="${y + .5}" width="6" height="6" fill="none" stroke="currentColor"/><rect x="${x + 2}" y="${y + 2}" width="3" height="3"/>`;
  return `<svg viewBox="0 0 ${n} ${n}" fill="currentColor" shape-rendering="crispEdges" aria-hidden="true">${cells.join("")}${eye(0, 0)}${eye(n - 7, 0)}${eye(0, n - 7)}</svg>`;
}

/** Builds the SEVS ticket (front + back) for a booking or a preview object. */
export function ticketHTML(b, { small = false, flippable = false } = {}) {
  const items = b.items ?? [];
  const event = items[0]?.ticketType?.event ?? b.event;
  const qty = items.reduce((s, i) => s + i.quantity, 0);
  const tiers = items.map((i) => `${i.quantity}× ${i.ticketType.name}`).join(" · ");
  const status = b.status ?? "confirmed";
  const holder = b.user ? `${b.user.firstName} ${b.user.lastName}` : "Guest";
  const c = code(b.id ?? 0);
  return `
  <div class="ticket-wrap" style="${small ? "--w:480px" : ""}" data-tilt>
    <div class="ticket-3d">
      <article class="ticket ${small ? "ticket-sm" : ""} ${status}" aria-label="Ticket for ${esc(event.title)}, ${qty} admission${qty === 1 ? "" : "s"}, ${status}" style="view-transition-name: ticket-${b.id ?? "preview"}">
        <div class="ticket-main">
          <div class="ticket-top"><span class="seal"><i>S</i>SEVS · Admit${event.organization ? ` · ${esc(event.organization.shortName)}` : ""}</span>${status === "confirmed" ? `<span>${esc(event.category?.name ?? "Event")}</span>` : `<span class="status">${status === "pending" ? "Unpaid" : esc(status)}</span>`}</div>
          <h3 class="ticket-title">${esc(event.title)}</h3>
          <div class="ticket-fields">
            <div><span>Date</span><b>${fmt(event.startTime, { month: "short", day: "numeric", year: "numeric" })}</b></div>
            <div><span>Doors</span><b>${time(event.startTime)}</b></div>
            <div><span>Venue</span><b>${esc(event.venue?.name ?? "")}</b></div>
          </div>
        </div>
        <div class="ticket-stub">
          <div class="admit">${esc(holder)}</div>
          <div class="qty">${qty}<small>${esc(tiers || "Admit")}</small></div>
          ${barcode(c)}
          <div class="code">${c}</div>
        </div>
      </article>
      ${flippable ? `
      <div class="ticket back" aria-hidden="true">
        <div class="back-inner">
          <div>
            <h4>At the door</h4>
            <ul>
              <li>Show this ticket and your PUP ID.</li>
              <li>Doors open 30 minutes before start.</li>
              <li>One entry per admission; no re-entry.</li>
              <li>Booking code ${c}</li>
            </ul>
          </div>
          <div class="qr">${pattern(c)}</div>
        </div>
      </div>` : ""}
    </div>
  </div>`;
}

/** Apple-style 3D tilt + foil sheen following the pointer. */
export function tilt(root = document) {
  if (reduced || matchMedia("(hover: none)").matches) return;
  root.querySelectorAll("[data-tilt]").forEach((wrap) => {
    const t = wrap.querySelector(".ticket");
    wrap.addEventListener("pointermove", (e) => {
      const r = wrap.getBoundingClientRect();
      const px = (e.clientX - r.left) / r.width, py = (e.clientY - r.top) / r.height;
      t.style.transition = "transform 120ms ease-out";
      t.style.transform = `rotateY(${(px - 0.5) * 14}deg) rotateX(${(0.5 - py) * 12}deg)`;
      t.style.setProperty("--mx", `${px * 100}%`);
      t.style.setProperty("--my", `${py * 100}%`);
    });
    wrap.addEventListener("pointerleave", () => { t.style.transition = ""; t.style.transform = ""; });
  });
}

export const footer = () => `
  <div class="wrap">
    <div class="footer-top">
      <p>Every campus moment, <em>one ticket.</em></p>
      <span class="tiles"><a class="tile lime" href="/#events" aria-label="Browse events">${pixel("star")}</a><a class="tile next" href="/tickets.html"><span>Open</span><b>My tickets →</b></a></span>
    </div>
    <p class="footer-word reveal-chars" aria-label="SEVS">${[..."SEVS"].map((l, i) => `<span class="ch" style="--c:${i}" aria-hidden="true">${l}</span>`).join("")}</p>
    <div class="footer-row"><span class="bracket">Sinta Event Starter · PUP Sta. Mesa</span><span class="bracket">Express · Prisma · PostgreSQL</span></div>
  </div>`;

// ---------- Pixel sigils (drawn from string art, so they stay crisp at any size) ----------
const SIGILS = {
  star: ["...#...", "...#...", "..###..", "#######", "..###..", "...#...", "...#..."],
  eye: ["..#####..", ".#.....#.", "#..###..#", "#..###..#", ".#.....#.", "..#####.."],
  ticket: ["#########", "#.....#.#", "#.###.#..", "#.....#.#", "#########"],
  bolt: ["...##", "..##.", ".####", "..##.", ".##..", "##..."],
};
export function pixel(name) {
  const rows = SIGILS[name];
  const w = rows[0].length, h = rows.length;
  const rects = rows.flatMap((r, y) => [...r].map((c, x) => (c === "#" ? `<rect x="${x}" y="${y}" width="1" height="1"/>` : ""))).join("");
  return `<svg class="pixel-ico" viewBox="0 0 ${w} ${h}" fill="currentColor" aria-hidden="true">${rects}</svg>`;
}

/** Full-screen loader, once per browser session. */
export function loader() {
  if (reduced || sessionStorage.getItem("sevs:loaded")) return;
  sessionStorage.setItem("sevs:loaded", "1");
  const el = document.createElement("div");
  el.className = "loader scan";
  el.innerHTML = `<span class="sigil">${pixel("star")}</span><b>SEVS</b><span class="bracket">Loading <span class="num">0</span>%</span>`;
  document.body.prepend(el);
  const n = el.querySelector(".num"), start = performance.now();
  const tick = (now) => {
    const t = Math.min(1, (now - start) / 1100);
    n.textContent = Math.round(100 * (1 - Math.pow(1 - t, 3)));
    if (t < 1) return requestAnimationFrame(tick);
    el.classList.add("out");
    el.addEventListener("transitionend", () => el.remove(), { once: true });
  };
  requestAnimationFrame(tick);
}

/** Splits a heading into per-letter spans for the rise-in reveal. */
export function splitChars(el) {
  const text = el.textContent;
  el.setAttribute("aria-label", text);
  el.innerHTML = [...text].map((ch, i) => (ch === " " ? " " : `<span class="ch" aria-hidden="true" style="--c:${i}">${esc(ch)}</span>`)).join("");
  el.classList.add("reveal-chars");
}
