import { api, renderNav, currentUserId, esc, ticketHTML, tilt, footer, peso, bookingTotal, paySheet, reveal, splitChars, longDate, time, fmt, code, methodName, pixel, toast, updateTicketBadge } from "./app.js";

splitChars(document.querySelector("#title"));
const me = await renderNav("tickets");
document.querySelector("#footer").innerHTML = footer();
document.querySelector("#whose").textContent = `Wallet · ${me.firstName} ${me.lastName}`;
let bookings = await api(`/api/users/${currentUserId()}/bookings`);
const now = new Date();
const eventOf = (b) => b.items[0].ticketType.event;
const endOf = (b) => new Date(eventOf(b).endTime);

/** Draws the whole wallet from `bookings`. Runs again after a cancellation, so no page reload is needed. */
function draw() {
  // Live tickets stay as ticket cards
  const groups = [
    { title: "Waiting on you", items: bookings.filter((b) => b.status === "pending" && endOf(b) > now) },
    { title: "Upcoming", items: bookings.filter((b) => b.status === "confirmed" && endOf(b) > now) },
  ].filter((g) => g.items.length);
  const past = bookings
    .filter((b) => b.status === "cancelled" || endOf(b) <= now)
    .sort((a, b) => new Date(eventOf(b).startTime) - new Date(eventOf(a).startTime));

  let i = 0;
  document.querySelector("#groups").innerHTML = groups.length
    ? groups.map((g) => `
      <section class="wallet-group" aria-label="${g.title}">
        <h2>${g.title}<span class="count">${g.items.length}</span></h2>
        <div class="wallet">
          ${g.items.map((b) => `
            <div class="wallet-item" style="--i:${i++}">
              <a href="/ticket.html?id=${b.id}" aria-label="Open ticket ${b.id}">${ticketHTML(b, { small: true })}</a>
              <div class="wallet-meta">
                <span>${b.status === "pending" ? "Not confirmed yet" : bookingTotal(b) ? "Paid" : "Confirmed"} · ${bookingTotal(b) ? peso(bookingTotal(b)) : "Free"}</span>
                ${b.status === "pending"
                  ? `<button class="btn btn-primary btn-sm" type="button" data-pay="${b.id}">${bookingTotal(b) ? "Pay now" : "Confirm"}</button>`
                  : `<a class="link-arrow" href="/ticket.html?id=${b.id}">View ticket</a>`}
                ${new Date(eventOf(b).startTime) > now ? `<button class="btn btn-ghost btn-sm" type="button" data-cancel="${b.id}">Cancel booking</button>` : ""}
              </div>
            </div>`).join("")}
        </div>
      </section>`).join("")
    : `<div class="archive-empty">No upcoming tickets, ${esc(me.firstName)}. <a class="link-arrow" href="/#events">Find an event</a></div>`;

  // Past and cancelled bookings become a stack of file folders; the front one starts open
  const archive = document.querySelector("#archive");
  archive.hidden = past.length === 0;
  if (past.length) {
    document.querySelector("#archive-count").textContent = `${past.length} file${past.length === 1 ? "" : "s"} · newest at the front`;
    const order = [...past].reverse(); // oldest at the back (top), newest at the front (bottom)
    document.querySelector("#folders").innerHTML = order.map((b, n) => {
      const ev = eventOf(b), total = bookingTotal(b), qty = b.items.reduce((s, x) => s + x.quantity, 0);
      const slot = [0, 2, 1][n % 3];
      const cancelled = b.status === "cancelled", unpaid = b.status === "pending"; // never confirmed before the event ended
      const last = n === order.length - 1;
      return `
      <article class="folder ${cancelled ? "cancelled" : ""} ${last ? "open" : ""} ${slot === 0 ? "slot0" : ""}" style="--slot:${slot};--i:${n}">
        <button class="folder-tab" type="button" aria-expanded="${last}" aria-controls="f-${b.id}">
          <span class="n">${String(n + 1).padStart(2, "0")}</span><span>${esc(ev.title)}</span>
        </button>
        <div class="folder-body">
          <div class="folder-strip"><span>${cancelled ? "Cancelled · " : unpaid ? "Not confirmed · " : ""}${esc(ev.category.name)} · <span class="when">${fmt(ev.startTime, { month: "short", day: "2-digit", year: "numeric" })}</span></span></div>
          <div class="folder-inner" id="f-${b.id}">
            <div class="folder-content">
              <div>
                <h3>${esc(ev.title)}</h3>
                <p>${cancelled ? "This booking was cancelled, so the seats went back on sale." : unpaid ? "This booking was never confirmed before the event ended." : `You were there with ${qty} ${esc(b.items[0].ticketType.name)} ticket${qty === 1 ? "" : "s"}. This file keeps the receipt and ticket for your records.`}</p>
              </div>
              <dl>
                <dt>Date</dt><dd>${longDate(ev.startTime)}</dd>
                <dt>Time</dt><dd>${time(ev.startTime)} – ${time(ev.endTime)}</dd>
                <dt>Venue</dt><dd>${esc(ev.venue.name)}, ${esc(ev.venue.building)}</dd>
                <dt>Ticket</dt><dd>${code(b.id)}</dd>
                <dt>Paid</dt><dd>${!total ? "Free" : b.payment?.status === "refunded" ? `${peso(total)} · Refunded` : b.payment?.status === "paid" ? `${peso(total)} · ${methodName(b.payment.method)}` : "Not paid"}</dd>
              </dl>
              <div class="folder-actions">
                <span class="stamp">${cancelled ? "Cancelled" : unpaid ? "Unconfirmed" : "Attended"}</span>
                <a class="btn btn-sm" href="/ticket.html?id=${b.id}">Open ticket ${pixel("ticket")}</a>
              </div>
            </div>
          </div>
        </div>
      </article>`;
    }).join("");

  }
  tilt();
}

const folders = document.querySelector("#folders");
folders.addEventListener("click", (e) => {
  const tab = e.target.closest(".folder-tab");
  const folder = e.target.closest(".folder");
  if (!folder || (!tab && folder.classList.contains("open")) || e.target.closest("a")) return;
  const opening = !folder.classList.contains("open");
  folders.querySelectorAll(".folder").forEach((f) => {
    const on = f === folder && opening;
    f.classList.toggle("open", on);
    f.querySelector(".folder-tab").setAttribute("aria-expanded", on);
  });
});

document.querySelector("#groups").addEventListener("click", (e) => {
  const cancelBtn = e.target.closest("[data-cancel]");
  if (cancelBtn) return cancelBooking(cancelBtn);
  const btn = e.target.closest("[data-pay]");
  if (!btn) return;
  const b = bookings.find((x) => x.id === Number(btn.dataset.pay));
  paySheet(b, { onPaid: () => (location.href = `/ticket.html?id=${b.id}&new=1`) });
});

/** First click asks, second click cancels. The seats go back on sale and a payment is refunded. */
async function cancelBooking(btn) {
  if (!btn.dataset.sure) {
    btn.dataset.sure = "1";
    btn.textContent = "Yes, cancel it";
    btn.classList.add("btn-danger");
    setTimeout(() => { delete btn.dataset.sure; btn.textContent = "Cancel booking"; btn.classList.remove("btn-danger"); }, 5000);
    return;
  }
  btn.disabled = true;
  try {
    const updated = await api(`/api/bookings/${btn.dataset.cancel}/cancel`, { method: "POST" });
    bookings = bookings.map((b) => (b.id === updated.id ? updated : b));
    draw();
    updateTicketBadge(bookings);
    toast(updated.payment ? "Booking cancelled and refunded. It's now in Past events." : "Booking cancelled. It's now in Past events.");
  } catch (x) {
    toast(x.message, { error: true });
    btn.disabled = false;
  }
}

draw();
reveal();
