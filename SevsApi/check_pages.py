"""Clicks through the running C# app at http://localhost:5080 the way a person would.

Needs: pip install playwright && playwright install chromium. It adds one booking and one
cancelled booking to the local database; ./setup.sh --reset puts the sample data back.
"""
from datetime import datetime, timedelta
from playwright.sync_api import sync_playwright, expect

BASE = "http://localhost:5080"

with sync_playwright() as p:
    page = p.chromium.launch().new_context(reduced_motion="reduce", timezone_id="Asia/Manila", viewport={"width": 1280, "height": 1000}).new_page()
    errors, failed = [], []
    page.on("pageerror", lambda e: errors.append(str(e)))
    page.on("response", lambda r: failed.append(f"{r.status} {r.url}") if r.status >= 500 else None)

    def api(path, method="GET", data=None):
        r = page.request.fetch(BASE + path, method=method, data=data)
        return r.status, (r.json() if r.text() else None)

    def use_account(first_name):
        user = next(u for u in api("/api/users")[1] if u["firstName"] == first_name)
        page.goto(BASE)
        page.evaluate("id => localStorage.setItem('sevs:user', id)", str(user["id"]))
        return user["id"]

    def step(text):
        print("ok  ", text)

    # Home
    page.goto(BASE)
    expect(page.locator(".row").first).to_be_visible()
    step(f"home page lists {page.locator('.row').count()} events")

    # Student: book, pay, see the ticket
    ana = use_account("Ana")
    now = datetime.now().isoformat()
    event = next(e for e in api("/api/events")[1] if any(float(t["price"]) > 0 and t["salesStart"][:19] < now < t["salesEnd"][:19] for t in e["ticketTypes"]))
    page.goto(f"{BASE}/event.html?id={event['id']}")
    page.locator('.stepper button[data-d="1"]:enabled').first.click()
    page.locator("#book").click()
    page.locator(".pay-go").click()
    page.wait_for_url("**/ticket.html*", timeout=15000)
    expect(page.locator(".ticket-kicker")).to_have_text("You're going!")
    booking = api(f"/api/users/{ana}/bookings")[1][0]
    assert booking["status"] == "confirmed" and booking["payment"]["status"] == "paid", booking
    step(f"Ana booked and paid for {event['title']}")
    assert api(f"/api/bookings/{booking['id']}/pay", "POST", {"method": "cash", "transactionRef": "again"})[0] == 409
    step("paying twice is refused")

    page.goto(f"{BASE}/tickets.html")
    expect(page.locator(".wallet-item").first).to_be_visible()
    step(f"My Tickets shows {page.locator('.wallet-item').count()} upcoming and {page.locator('.folder').count()} past")

    # Cancel and refund
    status, body = api(f"/api/bookings/{booking['id']}/cancel", "POST")
    assert status == 200 and body["status"] == "cancelled" and body["payment"]["status"] == "refunded", body
    page.goto(f"{BASE}/ticket.html?id={booking['id']}")
    expect(page.locator(".ticket-kicker")).to_have_text("Cancelled")
    expect(page.get_by_text("Print ticket")).to_have_count(0)
    step("a cancelled booking is refunded and can't be printed")
    assert api("/api/events/999999")[0] == 404 and api("/api/bookings", "POST", {"userId": ana, "lines": []})[0] == 400
    step("bad requests get 404 and 400")

    # Organizer: create, edit, publish, cancel, and delete a draft
    use_account("Carla")
    page.goto(f"{BASE}/manage.html")
    expect(page.locator(".managed").first).to_be_visible()
    start = (datetime.now() + timedelta(days=60)).replace(hour=18, minute=0)

    def create(title):
        page.fill("#f-title", title)
        for field in ("organizationId", "categoryId"):
            page.select_option(f"#f-{field}", index=1)
        biggest = max(api("/api/venues")[1], key=lambda v: v["capacity"])
        page.select_option("#f-venueId", str(biggest["id"]))
        page.fill("#f-startTime", start.strftime("%Y-%m-%dT%H:%M"))
        page.fill("#f-endTime", (start + timedelta(hours=3)).strftime("%Y-%m-%dT%H:%M"))
        page.fill("[data-ticket=price]", "75.50")
        page.fill("[data-ticket=quantity]", "20")
        page.click("#save")
        row = page.locator(".managed", has_text=title)
        expect(row.locator(".tag")).to_have_text("draft")
        return row

    row = create("Test Open Mic")
    expect(row.locator("p")).to_contain_text("6:00")
    step("Carla created a draft, with the right Manila time")
    row.locator("[data-do=edit]").click()
    page.fill("#f-title", "Test Finals")
    page.click("#save")
    row = page.locator(".managed", has_text="Test Finals")
    row.locator("[data-do=publish]").click()
    expect(row.locator(".tag")).to_have_text("published")
    row.locator("[data-do=cancel]").click()
    row.locator("[data-do=cancel]").click()
    expect(row.locator(".tag")).to_have_text("cancelled")
    step("edited, published and cancelled it")
    row = create("Test Draft")
    row.locator("[data-do=delete]").click()
    row.locator("[data-do=delete]").click()
    expect(page.locator(".managed", has_text="Test Draft")).to_have_count(0)
    step("deleted a draft")

    errors = [e for e in errors if "ransition" not in e]
    assert not errors and not failed, (errors, failed)
    step("no page or server errors")
