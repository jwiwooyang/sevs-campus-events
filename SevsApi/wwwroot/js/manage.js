// Manage events: create (POST), edit (PUT), publish or cancel (PATCH) and delete (DELETE), all without a page reload.
import { api, renderNav, footer, splitChars, canManage, esc, peso, longDate, time, toast, reveal } from "./app.js";

const $ = (selector, root = document) => root.querySelector(selector);

splitChars($("#title"));
const me = await renderNav("manage");
$("#footer").innerHTML = footer();
reveal();
$("#whose").textContent = `Organizer · ${me.firstName} ${me.lastName}`;

const form = $("#event-form"), list = $("#events"), rows = $("#ticket-rows"), save = $("#save");
let events = [];     // what the server last told us: [{ event, ticketsSold, revenue }]
let venues = [];
let editing = null;  // the event being edited, or null while creating

if (canManage(me)) start();
else $("#not-allowed").hidden = false;

async function start() {
  $("#manage").hidden = false;
  try {
    const [organizations, categories, venueList, managed] = await Promise.all([
      api("/api/organizations"), api("/api/categories"), api("/api/venues"), api(`/api/users/${me.id}/events`),
    ]);
    venues = venueList;
    events = managed;
    fillSelect(form.organizationId, organizations, (o) => o.name);
    fillSelect(form.categoryId, categories, (c) => c.name);
    fillSelect(form.venueId, venues, (v) => `${v.name} (up to ${v.capacity})`);
    startCreating();
    drawList();
  } catch (x) {
    list.innerHTML = `<p class="empty">We couldn't load your events. ${esc(x.message)}</p>`;
  }
  list.setAttribute("aria-busy", "false");
}

const fillSelect = (select, items, label) =>
  (select.innerHTML = `<option value="">Choose…</option>${items.map((i) => `<option value="${i.id}">${esc(label(i))}</option>`).join("")}`);

// ---------- List ----------
function drawList(savedId) {
  list.innerHTML = events.length ? events.map(({ event: e, ticketsSold, revenue }) => {
    const over = new Date(e.endTime) <= new Date();
    const seats = e.ticketTypes.reduce((s, t) => s + t.quantity, 0);
    const live = e.status === "published" && !over;
    return `
      <article class="managed ${e.id === savedId ? "just-saved" : ""}" data-id="${e.id}">
        <div>
          <span class="tag ${e.status}">${over && e.status === "published" ? "ended" : e.status}</span>
          <h3>${esc(e.title)}</h3>
          <p>${longDate(e.startTime)} · ${time(e.startTime)} · ${esc(e.venue.name)}</p>
        </div>
        <div class="sales"><b>${ticketsSold} / ${seats}</b>sold · ${peso(revenue)}</div>
        <div class="actions">
          ${e.status === "draft" ? `<button class="btn btn-primary btn-sm" type="button" data-do="publish">Publish</button>` : ""}
          ${e.status === "draft" || live ? `<button class="btn btn-ghost btn-sm" type="button" data-do="edit">Edit</button>` : ""}
          ${e.status === "draft" ? `<button class="btn btn-ghost btn-sm" type="button" data-do="delete" data-ask="Yes, delete it">Delete</button>` : ""}
          ${live ? `<button class="btn btn-ghost btn-sm" type="button" data-do="cancel" data-ask="Yes, cancel it">Cancel event</button>` : ""}
          ${e.status === "published" ? `<a class="link-arrow" href="/event.html?id=${e.id}">View page</a>` : ""}
        </div>
      </article>`;
  }).join("") : `<p class="empty">No events yet. Fill in the form to create your first one.</p>`;
}

/** Puts one saved event into the list, keeping the newest date first. */
function upsert(event) {
  const old = events.find((m) => m.event.id === event.id);
  events = [...events.filter((m) => m !== old), { ticketsSold: 0, revenue: 0, ...old, event }]
    .sort((a, b) => new Date(b.event.startTime) - new Date(a.event.startTime));
  drawList(event.id);
}

const actions = {
  edit: (event) => startEditing(event),
  async publish(event) {
    upsert(await api(`/api/events/${event.id}/status`, { method: "PATCH", body: JSON.stringify({ status: "published" }) }));
    toast(`${event.title} is live`);
  },
  async cancel(event) {
    upsert(await api(`/api/events/${event.id}/status`, { method: "PATCH", body: JSON.stringify({ status: "cancelled" }) }));
    if (editing?.id === event.id) startCreating();
    toast(`${event.title} was cancelled`);
  },
  async delete(event) {
    await api(`/api/events/${event.id}`, { method: "DELETE" });
    events = events.filter((m) => m.event.id !== event.id);
    if (editing?.id === event.id) startCreating();
    drawList();
    toast(`${event.title} was deleted`);
  },
};

list.addEventListener("click", async (e) => {
  const btn = e.target.closest("[data-do]");
  if (!btn) return;
  if (btn.dataset.ask && !btn.dataset.sure) { // first click asks, second click does it
    const label = btn.textContent;
    btn.dataset.sure = "1";
    btn.textContent = btn.dataset.ask;
    btn.classList.add("btn-danger");
    setTimeout(() => { delete btn.dataset.sure; btn.textContent = label; btn.classList.remove("btn-danger"); }, 5000);
    return;
  }
  const { event } = events.find((m) => m.event.id === Number(btn.closest("[data-id]").dataset.id));
  btn.disabled = true;
  try { await actions[btn.dataset.do](event); }
  catch (x) { toast(x.message, { error: true, ms: 5000 }); }
  btn.disabled = false;
});

// ---------- Form ----------
function startCreating() {
  editing = null;
  form.reset();
  clearErrors();
  rows.innerHTML = "";
  addTicketRow({ name: "Student" });
  $("#tickets-set").hidden = false;
  $("#stop-edit").hidden = true;
  $("#form-title").textContent = "New event";
  save.textContent = "Save draft";
}

function startEditing(event) {
  editing = event;
  clearErrors();
  form.title.value = event.title;
  form.description.value = event.description ?? "";
  form.organizationId.value = event.organization.id;
  form.categoryId.value = event.category.id;
  form.venueId.value = event.venue.id;
  form.startTime.value = event.startTime.slice(0, 16); // the API sends Manila time, so cut off the seconds and +08:00
  form.endTime.value = event.endTime.slice(0, 16);
  $("#tickets-set").hidden = true; // tickets are set when the event is created
  $("#stop-edit").hidden = false;
  $("#form-title").textContent = "Edit event";
  save.textContent = "Save changes";
  form.scrollIntoView({ block: "center", behavior: "smooth" });
  form.title.focus({ preventScroll: true });
}

let rowNumber = 0;
function addTicketRow({ name = "" } = {}) {
  const n = rowNumber++;
  const field = (key, label, attrs) => `
    <div class="field">
      <label for="t${n}-${key}">${label}</label>
      <input id="t${n}-${key}" data-ticket="${key}" required aria-describedby="t${n}-${key}-e" ${attrs}>
      <p class="field-error" id="t${n}-${key}-e"></p>
    </div>`;
  const row = document.createElement("div");
  row.className = "ticket-row";
  row.innerHTML = `
    ${field("name", "Name", `type="text" maxlength="50" value="${esc(name)}"`)}
    ${field("price", "Price ₱", 'type="number" min="0" max="100000" step="0.01" inputmode="decimal"')}
    ${field("quantity", "Seats", 'type="number" min="1" max="100000" step="1" inputmode="numeric"')}
    <button class="remove" type="button" aria-label="Remove this ticket type">×</button>`;
  rows.append(row);
  updateRowButtons();
}

function updateRowButtons() {
  rows.querySelectorAll(".remove").forEach((b) => (b.hidden = rows.children.length === 1));
  $("#add-ticket").disabled = rows.children.length >= 5;
}
$("#add-ticket").addEventListener("click", () => { addTicketRow(); rows.lastElementChild.querySelector("input").focus(); });
rows.addEventListener("click", (e) => {
  if (!e.target.closest(".remove")) return;
  e.target.closest(".ticket-row").remove();
  updateRowButtons();
});
$("#stop-edit").addEventListener("click", startCreating);

// ---------- Client-side validation ----------
function setError(input, message = "") {
  input.setAttribute("aria-invalid", String(Boolean(message)));
  document.getElementById(input.getAttribute("aria-describedby")).textContent = message;
}
const inputs = () => [...form.querySelectorAll("[aria-describedby]")].filter((i) => !i.closest("[hidden]"));
function clearErrors() {
  form.querySelectorAll("[aria-describedby]").forEach((i) => setError(i));
  $("#e-ticketTypes").textContent = "";
}

/** The browser's own checks (required, minlength, min, max ...) in plain words. */
function problemWith(input) {
  const v = input.validity;
  if (v.valueMissing || (input.required && !input.value.trim())) return input.tagName === "SELECT" ? "Choose one" : "Fill this in";
  if (v.tooShort || (input.minLength > 0 && input.value.trim().length < input.minLength)) return `Use at least ${input.minLength} characters`;
  if (v.badInput) return "Enter a valid value";
  if (v.rangeUnderflow) return `Must be ${input.min} or more`;
  if (v.rangeOverflow) return `Must be ${Number(input.max).toLocaleString()} or less`;
  if (v.stepMismatch) return input.step === "1" ? "Use a whole number" : "Use at most 2 decimals";
  return "";
}

const readTickets = () => [...rows.children].map((row) => ({
  name: $('[data-ticket="name"]', row).value.trim(),
  price: Number($('[data-ticket="price"]', row).value),
  quantity: Number($('[data-ticket="quantity"]', row).value),
}));
const manilaTime = (localValue) => new Date(`${localValue}:00+08:00`);

function validate() {
  clearErrors();
  for (const input of inputs()) setError(input, problemWith(input));

  const { startTime, endTime, venueId } = form;
  if (startTime.value && manilaTime(startTime.value) <= new Date()) setError(startTime, "The start must be in the future");
  if (startTime.value && endTime.value && endTime.value <= startTime.value) setError(endTime, "The end must be after the start");

  const tickets = editing ? editing.ticketTypes : readTickets();
  const seats = tickets.reduce((s, t) => s + t.quantity, 0);
  const venue = venues.find((v) => v.id === Number(venueId.value));
  if (venue && seats > venue.capacity) setError(venueId, `${venue.name} holds ${venue.capacity} people, but this event has ${seats} seats`);

  const names = tickets.map((t) => t.name.toLowerCase());
  const repeated = !editing && new Set(names).size < names.length;
  if (repeated) $("#e-ticketTypes").textContent = "Each ticket type needs its own name";

  const firstBad = inputs().find((i) => i.getAttribute("aria-invalid") === "true");
  firstBad?.focus();
  return !firstBad && !repeated;
}
// After an error shows, re-check that field while the person fixes it
form.addEventListener("input", (e) => {
  if (e.target.getAttribute("aria-invalid") === "true") setError(e.target, problemWith(e.target));
});

/** Shows the messages of a 400 answer beside the fields they belong to. */
function showServerErrors(fields) {
  for (const [name, message] of Object.entries(fields)) {
    const [, index, key] = name.match(/^ticketTypes\[(\d+)\]\.(\w+)$/) ?? [];
    const input = key ? rows.children[index]?.querySelector(`[data-ticket="${key}"]`) : form.elements[name];
    if (input?.getAttribute?.("aria-describedby")) setError(input, message);
    else if (name === "ticketTypes") $("#e-ticketTypes").textContent = message;
  }
}

form.addEventListener("submit", async (e) => {
  e.preventDefault();
  if (!validate()) return;

  const body = {
    title: form.title.value.trim(),
    description: form.description.value.trim() || null,
    organizationId: Number(form.organizationId.value),
    categoryId: Number(form.categoryId.value),
    venueId: Number(form.venueId.value),
    startTime: form.startTime.value,
    endTime: form.endTime.value,
  };
  const label = save.textContent;
  save.disabled = true;
  save.innerHTML = `<span class="spinner" aria-hidden="true"></span>Saving`;
  try {
    const wasEditing = editing;
    const saved = wasEditing
      ? await api(`/api/events/${wasEditing.id}`, { method: "PUT", body: JSON.stringify(body) })
      : await api("/api/events", { method: "POST", body: JSON.stringify({ ...body, organizerId: me.id, ticketTypes: readTickets() }) });
    upsert(saved);
    startCreating();
    toast(wasEditing ? "Changes saved" : "Draft saved. Publish it when you're ready.");
  } catch (x) {
    showServerErrors(x.fields ?? {});
    toast(x.message, { error: true });
    save.textContent = label;
  }
  save.disabled = false;
});
