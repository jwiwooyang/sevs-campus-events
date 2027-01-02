import { api, renderNav, peso, day, month, time, esc, reveal, footer, countTo, slideThumb, daysUntil, pixel, loader, splitChars, fmt, reduced } from "./app.js";

loader();
document.querySelector("#pill-star").innerHTML = pixel("star");
document.querySelector("#tile-sigil").innerHTML = pixel("eye");
["ico1", "ico2", "ico3"].forEach((id, i) => (document.querySelector(`#${id}`).innerHTML = pixel(["eye", "ticket", "bolt"][i])));
splitChars(document.querySelector("#whats-on"));

// Live Manila clock in the corner label
const clock = document.querySelector("#clock");
const tickClock = () => (clock.textContent = `Manila ${fmt(new Date(), { hour: "2-digit", minute: "2-digit", hour12: false })}`);
tickClock(); setInterval(tickClock, 15000);

await renderNav("events");
document.querySelector("#footer").innerHTML = footer();

const [events, categories] = await Promise.all([api("/api/events"), api("/api/categories")]);
const upcoming = events.filter((e) => new Date(e.endTime) > new Date());

// "Next up" shortcut to the soonest event
const next = upcoming[0];
if (next) {
  const d = daysUntil(next.startTime);
  const nu = document.querySelector("#next-up");
  nu.href = `/event.html?id=${next.id}`;
  nu.innerHTML = `<span>Next up · ${d <= 0 ? "now" : `in ${d}d`}</span><b>${esc(next.title)}</b>`;
  nu.hidden = false;
}

// Stats count up once the hero has settled
const seats = upcoming.reduce((s, e) => s + e.ticketTypes.reduce((a, t) => a + t.quantity, 0), 0);
setTimeout(() => {
  countTo(document.querySelector('[data-stat="events"]'), upcoming.length, { duration: 700 });
  countTo(document.querySelector('[data-stat="cats"]'), live.length, { duration: 700 });
  countTo(document.querySelector('[data-stat="seats"]'), seats, { duration: 1400 });
}, 700);

const words = [...upcoming.map((e) => `${e.title} · ${month(e.startTime)} ${day(e.startTime)}`), "Book with SEVS", "Mula sa Sinta"];
document.querySelector("#ticker").innerHTML = [...words, ...words].map((w) => `<span>${esc(w)}</span>`).join("");

// Category filter with a sliding thumb
let active = "All";
const chips = document.querySelector("#chips");
const live = categories.filter((c) => upcoming.some((e) => e.category.id === c.id));
chips.innerHTML = ["All", ...live.map((c) => c.name)]
  .map((n) => `<button type="button" aria-pressed="${n === active}">${esc(n)}</button>`).join("");
requestAnimationFrame(() => slideThumb(chips));
addEventListener("resize", () => slideThumb(chips));
chips.addEventListener("click", (e) => {
  const b = e.target.closest("button");
  if (!b || b.textContent === active) return;
  active = b.textContent;
  chips.querySelectorAll("button").forEach((x) => x.setAttribute("aria-pressed", x === b));
  slideThumb(chips);
  drawList();
});

function drawList() {
  const list = document.querySelector("#list");
  const shown = upcoming.filter((e) => active === "All" || e.category.name === active);
  list.setAttribute("aria-busy", "false");
  list.classList.remove("rows-in"); void list.offsetWidth; list.classList.add("rows-in");
  list.innerHTML = shown.length
    ? shown.map((e, i) => {
        const prices = e.ticketTypes.map((t) => Number(t.price));
        const from = Math.min(...prices);
        const d = daysUntil(e.startTime);
        const soon = d <= 0 ? `<span class="tag hot">Happening now</span>` : d <= 14 ? `<span class="tag hot">In ${d} day${d === 1 ? "" : "s"}</span>` : "";
        return `
        <a class="row" href="/event.html?id=${e.id}" style="--i:${i}" aria-label="${esc(e.title)}, ${esc(month(e.startTime))} ${day(e.startTime)}, ${esc(e.venue.name)}, from ${from === 0 ? "free" : peso(from)}">
          <span class="row-num">${String(i + 1).padStart(2, "0")}</span>
          <span class="row-date"><b>${day(e.startTime)}</b><span>${month(e.startTime)} · ${time(e.startTime)}</span></span>
          <span class="row-title"><span style="view-transition-name: event-${e.id}">${esc(e.title)}</span><small><span class="tag">${esc(e.category.name)}</span>${soon}${from === 0 ? '<span class="tag free">Free</span>' : ""}</small></span>
          <span class="row-venue">${esc(e.venue.name)}<br><span class="muted">${esc(e.venue.building)}</span></span>
          <span class="row-price">from<b>${from === 0 ? "Free" : peso(from)}</b></span>
          <span class="row-go" aria-hidden="true">→</span>
        </a>`;
      }).join("")
    : `<p class="empty">No ${esc(active)} events yet. Try another category.</p>`;
}

drawList();
reveal();

// Manifesto: words start scattered and settle into the sentence as it scrolls to the middle
const scatter = document.querySelector("#scatter");
scatter.innerHTML = scatter.innerHTML.replace(/(<em>.*?<\/em>|[^\s<]+)/g, '<span class="sw">$1</span>');
const seeds = [...scatter.querySelectorAll(".sw")].map((el) => ({ el, x: (Math.random() - .5) * 420, y: (Math.random() - .5) * 260, r: (Math.random() - .5) * 40 }));
const settle = () => {
  const box = scatter.getBoundingClientRect();
  const p = Math.min(1, Math.max(0, 1 - (box.top + box.height / 2 - innerHeight / 2) / (innerHeight * 0.7)));
  const k = 1 - p * p * (3 - 2 * p);
  for (const s of seeds) {
    s.el.style.transform = `translate(${s.x * k}px, ${s.y * k}px) rotate(${s.r * k}deg)`;
    s.el.style.opacity = 0.25 + 0.75 * (1 - k);
  }
};
if (!reduced) { settle(); addEventListener("scroll", () => requestAnimationFrame(settle), { passive: true }); }
