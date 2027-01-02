import { api, renderNav, peso, esc, param, toast, ticketHTML, tilt, longDate, time, methodName, bookingTotal, paySheet, confetti, reduced } from "./app.js";

await renderNav("tickets", { required: true });
const page = document.querySelector("#main");
let b;
try { b = await api(`/api/bookings/${param("id")}`); }
catch {
  page.innerHTML = `<div class="empty"><h1 class="h2">We couldn't find that ticket</h1><p><a class="link-arrow" href="/tickets.html">Go to My tickets</a></p></div>`;
  throw new Error("not found");
}

const ev = b.items[0].ticketType.event;
const total = bookingTotal(b);
const payable = b.status === "pending" && ev.status === "published" && new Date(ev.endTime) > new Date();
const fresh = param("new") === "1" && b.status === "confirmed";
document.title = `${ev.title} ticket · SEVS`;
const heading = fresh ? "You're going!" : payable ? "Almost there" : b.status === "pending" ? "Not confirmed" : b.status === "cancelled" ? "Cancelled" : "Your ticket";

page.innerHTML = `
  <div style="width:100%">
    <div class="print-only print-head"><b>SEVS</b><span>Sinta Event Starter · Show this ticket and your PUP ID at the door</span></div>
    ${fresh ? `<div class="check" aria-hidden="true"><svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg></div>` : ""}
    <p class="bracket fade-up ticket-kicker">${heading}</p>
    <h1 class="ticket-h fade-up" style="--d:80">${esc(ev.title)}</h1>
    <p class="ticket-sub fade-up" style="--d:140">${longDate(ev.startTime)} · ${time(ev.startTime)} · ${esc(ev.venue.name)} · Hosted by ${esc(ev.organization.name)}</p>
    <div class="${fresh && !reduced ? "slot" : ""}" id="slot"><div class="clip">${ticketHTML(b, { flippable: true })}</div></div>
    <p class="hint">${b.status === "pending" && !payable ? "This event is no longer open, so this booking can't be confirmed." : b.status === "cancelled" ? "This booking was cancelled, so it can't be used for entry." : payable ? (total ? "Pay to confirm your seats." : "Confirm to lock in your seats.") : "Tap the ticket to flip it for door info."}</p>
    <ul class="lines fade-up" style="--d:200">
      ${b.items.map((i) => `<li><span>${i.quantity}× ${esc(i.ticketType.name)}</span><span>${peso(i.quantity * Number(i.unitPrice))}</span></li>`).join("")}
      <li><b>Total${b.payment ? ` · ${total ? `paid with ${methodName(b.payment.method)}` : "confirmed"}` : b.status === "cancelled" ? " · cancelled" : " · not confirmed yet"}</b><b>${peso(total)}</b></li>
    </ul>
    <div class="ticket-actions fade-up" style="--d:260">
      ${payable
        ? `<button class="btn btn-primary" id="pay-now" type="button">${total ? `Pay ${peso(total)}` : "Confirm free tickets"}</button><button class="btn btn-ghost" id="cancel" type="button">Cancel booking</button>`
        : b.status === "confirmed" ? `<button class="btn btn-primary" type="button" onclick="print()">Print ticket</button>` : ""}
      <a class="btn btn-ghost" href="/tickets.html">All my tickets</a>
    </div>
  </div>`;

// Flip to the back (door info) on click or Enter/Space
const card = page.querySelector(".ticket-3d");
const wrap = page.querySelector(".ticket-wrap");
wrap.tabIndex = 0;
wrap.setAttribute("role", "button");
wrap.setAttribute("aria-label", "Flip ticket");
const flip = () => card.classList.toggle("flipped");
wrap.addEventListener("click", flip);
wrap.addEventListener("keydown", (e) => { if (e.key === "Enter" || e.key === " ") { e.preventDefault(); flip(); } });

if (fresh) {
  setTimeout(confetti, reduced ? 0 : 1500);
  setTimeout(() => page.querySelector("#slot")?.classList.add("done"), 2000);
  history.replaceState(null, "", `/ticket.html?id=${b.id}`); // no confetti again on refresh
}
page.querySelector("#pay-now")?.addEventListener("click", () =>
  paySheet(b, { onPaid: () => (location.href = `/ticket.html?id=${b.id}&new=1`) }));

// First click asks, second click cancels
const cancel = page.querySelector("#cancel");
cancel?.addEventListener("click", async () => {
  if (!cancel.dataset.sure) {
    cancel.dataset.sure = "1";
    cancel.textContent = "Yes, give up my seats";
    cancel.classList.add("btn-danger");
    setTimeout(() => { delete cancel.dataset.sure; cancel.textContent = "Cancel booking"; cancel.classList.remove("btn-danger"); }, 5000);
    return;
  }
  cancel.disabled = true;
  try { await api(`/api/bookings/${b.id}/cancel`, { method: "POST" }); location.reload(); }
  catch (x) { toast(x.message, { error: true }); cancel.disabled = false; }
});
tilt();
