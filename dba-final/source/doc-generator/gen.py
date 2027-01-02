import copy, json, os, re, subprocess, sys
import docx
from docx.shared import Pt, RGBColor, Inches, Emu
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.oxml.ns import qn
from docx.oxml import OxmlElement
from dictionary import DICT, ORDER

# Paths are relative to this script. template.docx, export.csv and new_venues.csv are not in the
# repository: put them next to this file before running it.
HERE = os.path.dirname(os.path.abspath(__file__))
DIAGRAMS = os.path.join(HERE, '..', '..', 'diagrams')
CFG = json.load(open(f'{HERE}/members.json'))
BUILD = os.path.join(HERE, '..')
Q = f'{HERE}/query-outputs'
MAROON = RGBColor(0x7a, 0x1f, 0x1f)

doc = docx.Document(f'{HERE}/template.docx')
P = doc.paragraphs
BUL0 = copy.deepcopy(P[25]._p.pPr)
BUL1 = copy.deepcopy(P[27]._p.pPr)
HEAD = copy.deepcopy(P[36]._p.pPr)
for ppr in (BUL0, BUL1, HEAD):
    for c in ppr.findall(qn('w:rPr')):
        for col in c.findall(qn('w:color')):
            c.remove(col)

# ---------------- cover page ----------------
def set_text(p, text, bold=None, color=None, highlight=False):
    r0 = p.runs[0]
    for r in p.runs[1:]:
        r._r.getparent().remove(r._r)
    r0.text = text
    if bold is not None: r0.bold = bold
    r0.font.color.rgb = color if color is not None else RGBColor(0, 0, 0)
    if highlight:
        r0.font.highlight_color = 7  # yellow

set_text(P[3], CFG['title'], bold=True, color=MAROON)
for i, name in enumerate(CFG['members']):
    set_text(P[16 + i], name, bold=True, highlight=name.startswith('['))
set_text(P[20], CFG['group'], bold=True, highlight='[' in CFG['group'])

# drop everything after the cover (keep final sectPr)
body = doc.element.body
cover_end = P[23]._p
remove = False
for el in list(body):
    if remove and el.tag != qn('w:sectPr'):
        body.remove(el)
    if el is cover_end:
        remove = True

# ---------------- helpers ----------------
def _font(run, size=None, bold=None, italic=None, color=None, mono=False):
    run.font.name = 'Consolas' if mono else 'Arial'
    rpr = run._r.get_or_add_rPr()
    rf = rpr.find(qn('w:rFonts'))
    if rf is None:
        rf = OxmlElement('w:rFonts'); rpr.insert(0, rf)
    for a in ('w:ascii', 'w:hAnsi', 'w:cs', 'w:eastAsia'):
        rf.set(qn(a), 'Consolas' if mono else 'Arial')
    if size: run.font.size = Pt(size)
    if bold is not None: run.bold = bold
    if italic is not None: run.italic = italic
    if color is not None: run.font.color.rgb = color
    return run

def para(text='', bold=False, italic=False, size=None, align=None, before=None, after=None, ppr=None, runs=None):
    p = doc.add_paragraph()
    if ppr is not None:
        p._p.insert(0, copy.deepcopy(ppr))
    if runs is None:
        runs = [(text, bold, italic)]
    for t, b, i in runs:
        _font(p.add_run(t), size=size, bold=b, italic=i)
    pf = p.paragraph_format
    if align: p.alignment = align
    if before is not None: pf.space_before = Pt(before)
    if after is not None: pf.space_after = Pt(after)
    if ppr is None:
        pf.line_spacing = 1.15
    return p

def heading(text, page_break=False):
    p = para(text, bold=True, ppr=HEAD, size=12)
    if page_break:
        p.paragraph_format.page_break_before = True
    return p

def sub(text):
    p = para(text, bold=True, before=10, after=2, size=11)
    p.paragraph_format.keep_with_next = True
    return p

def bullet(label, text='', level=0):
    runs = []
    if label: runs.append((label + (' ' if text else ''), True, False))
    if text: runs.append((text, False, False))
    p = para(runs=runs, ppr=BUL0 if level == 0 else BUL1)
    if level == 0 and label and not text:
        p.paragraph_format.keep_with_next = True
    return p

def body_text(text, indent=0.5, after=4, italic=False):
    p = para(runs=[(text, False, italic)], before=2, after=after)
    p.paragraph_format.left_indent = Inches(indent)
    return p

def shade(cell, fill):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement('w:shd'); shd.set(qn('w:val'), 'clear'); shd.set(qn('w:color'), 'auto'); shd.set(qn('w:fill'), fill)
    tcPr.append(shd)

def cell_margins(table, top=40, bottom=40, left=80, right=80):
    tblPr = table._tbl.tblPr
    m = OxmlElement('w:tblCellMar')
    for k, v in (('top', top), ('left', left), ('bottom', bottom), ('right', right)):
        e = OxmlElement(f'w:{k}'); e.set(qn('w:w'), str(v)); e.set(qn('w:type'), 'dxa'); m.append(e)
    tblPr.append(m)

def set_cell(cell, text, bold=False, size=9, align=None, mono=False, color=None):
    cell.text = ''
    p = cell.paragraphs[0]
    p.paragraph_format.space_after = Pt(0); p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.line_spacing = 1.0
    if align: p.alignment = align
    _font(p.add_run(str(text)), size=size, bold=bold, mono=mono, color=color)

def table(rows, widths, header=True, size=9, indent=0.5, header_fill='D9D9D9'):
    t = doc.add_table(rows=len(rows), cols=len(widths))
    t.style = doc.styles['Table Grid']
    t.alignment = WD_TABLE_ALIGNMENT.LEFT
    cell_margins(t)
    tblPr = t._tbl.tblPr
    ind = OxmlElement('w:tblInd'); ind.set(qn('w:w'), str(int(indent * 1440))); ind.set(qn('w:type'), 'dxa'); tblPr.append(ind)
    for r, row in enumerate(rows):
        for c, val in enumerate(row):
            cell = t.cell(r, c)
            cell.width = Inches(widths[c])
            hb = header and r == 0
            set_cell(cell, val, bold=hb, size=size, align=WD_ALIGN_PARAGRAPH.CENTER if hb else None)
            if hb: shade(cell, header_fill)
    t.autofit = False
    for gc, wd in zip(t._tbl.tblGrid.findall(qn('w:gridCol')), widths):
        gc.set(qn('w:w'), str(int(wd * 1440)))
    if header:
        trPr = t.rows[0]._tr.get_or_add_trPr()
        h = OxmlElement('w:tblHeader'); h.set(qn('w:val'), 'true'); trPr.append(h)
    if len(rows) <= 16:
        for row in t.rows[:-1]:
            for c in row.cells:
                for pp in c.paragraphs: pp.paragraph_format.keep_with_next = True
    doc.add_paragraph().paragraph_format.space_after = Pt(0)
    return t

def code(sql, title=None, size=7.5, indent=0.5, fill='F4F1EC'):
    lines = sql.strip('\n').split('\n')
    t = doc.add_table(rows=1, cols=1)
    t.style = doc.styles['Table Grid']
    cell_margins(t, 80, 80, 120, 120)
    tblPr = t._tbl.tblPr
    ind = OxmlElement('w:tblInd'); ind.set(qn('w:w'), str(int(indent * 1440))); ind.set(qn('w:type'), 'dxa'); tblPr.append(ind)
    cell = t.cell(0, 0); cell.width = Inches(6.5 - indent)
    shade(cell, fill)
    first = True
    if title:
        p = cell.paragraphs[0]; first = False
        _font(p.add_run(title), size=size, bold=True, color=MAROON)
        p.paragraph_format.space_after = Pt(2)
    for ln in lines:
        p = cell.paragraphs[0] if first else cell.add_paragraph()
        first = False
        pf = p.paragraph_format; pf.space_after = Pt(0); pf.space_before = Pt(0); pf.line_spacing = 1.0
        _font(p.add_run(ln if ln else ' '), size=size, mono=True)
    sp = doc.add_paragraph(); sp.paragraph_format.space_after = Pt(2)
    return t

def output(text, title='Result'):
    return code(text, title=title, fill='FFFFFF', size=6.5)

def image(path, width, caption=None):
    p = doc.add_paragraph(); p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.add_run().add_picture(path, width=Inches(width))
    if caption:
        c = para(caption, italic=True, size=9, align=WD_ALIGN_PARAGRAPH.CENTER, after=8)

def sql_between(path, start, end=None):
    s = open(path).read()
    i = s.index(start)
    j = s.index(end, i + 1) if end else len(s)
    return s[i:j].rstrip()

def read(p):
    return open(p).read()

R = f'{BUILD}/03_routines.sql'
S = f'{BUILD}/01_schema.sql'

# =====================================================================
# I. PROJECT OVERVIEW
# =====================================================================
heading('I. Project Overview', page_break=True)
bullet('Project Name:', 'SEVS (Sinta Event Starter): Campus Event Booking System')
bullet('Project Objectives:')
bullet('', 'To give PUP student organizations one place to publish campus events, sell tiered tickets and track attendance and revenue, replacing scattered Google Forms and manual GCash checking.', 1)
bullet('', 'To guarantee that a seat is never sold twice and that every booking and payment is consistent, even when many students check out for the same event at the same time.', 1)
bullet('', 'To keep an auditable, recoverable record of bookings, payments and account changes, with reports organizers and administrators can trust.', 1)
bullet('System Description:')
body_text('SEVS is a web application for the Polytechnic University of the Philippines where students discover campus events (workshops, concerts, talks, competitions) and book tickets online. An event is hosted by a student organization and is managed by an organizer account. Each event has one or more ticket types (for example Student, Regular and VIP), each with its own price, number of seats and sales window. Students check out by creating a booking, pay through GCash, card or cash, receive an e-ticket, and can rate the event after attending.', 0.5)
body_text('The target users are PUP students (attendees), officers of student organizations (organizers) and the system administrator. This documentation covers the backend database: a MySQL 8.0 schema of 11 tables that enforces the business rules through constraints, stored procedures and triggers, and supports the reporting, auditing, backup and data import/export the operation of the system requires.', 0.5)
bullet('Proposed Features:')
for f in ['User registration and log-in with role-based access (attendee, organizer, admin)',
          'Event catalog with search by category, organization and venue',
          'Event and ticket-type management with venue-capacity validation',
          'Ticket booking with real-time seat availability and no overselling',
          'Payment processing (GCash, card, cash) with automatic booking confirmation, cancellation and refund',
          'E-ticket wallet ("My Tickets") showing each booking and its payment status',
          'Post-event ratings and reviews limited to actual attendees',
          'Organizer sales reports and attendee-list export (CSV)',
          'Audit log of password, role, booking, payment and event status changes']:
    bullet('', f, 1)
bullet('Project Roles:')
table([['Team Member', 'Role']] + [[m, r] for m, r in zip(CFG['members'], CFG['roles'])], [2.5, 2.5], indent=1.0)
bullet('Sprint Timeline:', 'Development schedule of the project.')
table([['Sprint', 'Start Date', 'End Date', 'Goals / Tasks', 'Status'],
       ['Sprint 1', 'Nov 15, 2026', 'Nov 21, 2026', 'Initial project planning, business requirements analysis, choice of the campus event booking scenario', 'Completed'],
       ['Sprint 2', 'Nov 22, 2026', 'Nov 28, 2026', 'Database design: entities, ERD, normalization to 3NF, data dictionary; initial project scaffolding', 'Completed'],
       ['Sprint 3', 'Nov 29, 2026', 'Dec 5, 2026', 'DDL with PK/FK/UNIQUE/CHECK constraints, sample data, multi-table queries and views', 'Completed'],
       ['Sprint 4', 'Dec 6, 2026', 'Dec 12, 2026', 'Stored procedures, transactions, triggers and error handling; web app connected to the database', 'Completed'],
       ['Sprint 5', 'Dec 13, 2026', 'Dec 15, 2026', 'Concurrency testing, backup/restore and import/export scripts, security roles, final dump and documentation', 'Completed']],
      [0.75, 0.95, 0.95, 2.45, 0.85], size=8.5, indent=0.0)

# =====================================================================
# II. DATABASE ARCHITECTURE AND DESIGN
# =====================================================================
heading('II. Database Architecture and Design', page_break=True)
bullet('Entity Relationship Diagram (ERD):', 'The ERD below shows all 11 tables with their primary keys (PK), foreign keys (FK) and cardinalities in crow\'s-foot notation.')
image(f'{DIAGRAMS}/erd.png', 6.5, 'Figure 1. Entity Relationship Diagram of the SEVS database')
body_text('Relationships and cardinalities:', 0.5)
table([['Relationship', 'Cardinality', 'Meaning'],
       ['users - events', '1 : M', 'An organizer account manages many events; each event has one organizer'],
       ['organizations - events', '1 : M', 'An organization hosts many events'],
       ['venues - events', '1 : M', 'A venue holds many events'],
       ['categories - events', '1 : M', 'A category groups many events'],
       ['events - ticket_types', '1 : M', 'An event has one or more ticket tiers'],
       ['users - bookings', '1 : M', 'A user makes many bookings'],
       ['bookings - ticket_types', 'M : N', 'Resolved by the bridge table booking_items (bookings 1:M booking_items M:1 ticket_types)'],
       ['bookings - payments', '1 : 1', 'A booking has at most one payment (payments.booking_id is UNIQUE)'],
       ['users - events (reviews)', 'M : N', 'Resolved by reviews; UNIQUE (user_id, event_id) allows one review per user per event'],
       ['audit_log', 'standalone', 'Filled by triggers; stores table name and record id of any audited row']],
      [1.8, 0.9, 3.3], size=8.5)
bullet('Data Flow Diagram (DFD):', 'The context diagram (Level 0) shows the external entities that exchange data with the system; the Level 1 diagram breaks the system into its six processes and the data stores (tables) they read and write.')
image(f'{DIAGRAMS}/dfd0.png', 6.3, 'Figure 2. DFD Level 0 (context diagram)')
image(f'{DIAGRAMS}/dfd1.png', 4.9, 'Figure 3. DFD Level 1: processes, data stores and flows (dashed lines are trigger writes to the audit log)')
bullet('Data Dictionary:', 'One table per database table. Sample data comes from the rows in the submitted dump.')

samples = json.load(open(f'{HERE}/samples.json'))
cols_info = json.load(open(f'{HERE}/columns.json'))
for tname in ORDER:
    desc, cols = DICT[tname]
    info = {c['col']: c for c in cols_info[tname]}
    rows = [['Table Name', tname, '', '', '', '', ''], ['Table Description', desc, '', '', '', '', ''],
            ['Key', 'Field Name', 'Data Type', 'Length', 'Field Validation', 'Description', 'Sample Data']]
    for cname, valid, cdesc in cols:
        ci = info[cname]
        key = 'PK' if ci['key'] == 'PRI' else ('FK' if cname in ci['fks'] else ('UQ' if ci['key'] == 'UNI' else ''))
        rows.append([key, cname, ci['type'], ci['len'], valid, cdesc, samples[tname].get(cname, '')])
    t = table(rows, [0.75, 1.0, 0.75, 0.5, 1.35, 1.25, 0.9], header=False, size=7.5, indent=0.0)
    for r in range(3):
        if r < 2:
            a = t.cell(r, 1).merge(t.cell(r, 6))
            set_cell(t.cell(r, 0), rows[r][0], bold=True, size=8)
            set_cell(a, rows[r][1], bold=(r == 0), size=8, color=MAROON if r == 0 else None)
            shade(t.cell(r, 0), 'D9D9D9')
        else:
            for c in range(7):
                set_cell(t.cell(r, c), rows[r][c], bold=True, size=7.5, align=WD_ALIGN_PARAGRAPH.CENTER)
                shade(t.cell(r, c), 'EFEFEF')

# =====================================================================
# III. DATABASE IMPLEMENTATION
# =====================================================================
heading('III. Database Implementation (DDL & Integrity)', page_break=True)
bullet('Table Creation:', 'The database campus_events uses the InnoDB engine (needed for foreign keys, transactions and row-level locking) and the utf8mb4 character set. Every table has a surrogate AUTO_INCREMENT primary key; natural keys are protected with UNIQUE constraints; business rules are enforced with CHECK constraints (enforced since MySQL 8.0.16), ENUM domains and NOT NULL/DEFAULT. Foreign keys use ON DELETE RESTRICT where deleting the parent would destroy history (an event with bookings, a venue in use) and ON DELETE CASCADE where the child cannot exist without the parent (ticket types of an event, lines of a booking).')
ddl = read(S)
ddl = ddl[ddl.index('-- People who use'):]
code(ddl, 'campus_events.sql: CREATE TABLE scripts', size=7)
body_text('Constraint summary:', 0.5)
table([['Constraint', 'Where it is used'],
       ['PRIMARY KEY', 'All 11 tables (user_id, event_id, booking_id, ...)'],
       ['FOREIGN KEY', '11 foreign keys: events (4), ticket_types (1), bookings (1), booking_items (2), payments (1), reviews (2)'],
       ['UNIQUE', 'users.email, organizations.name/short_name, venues.name, categories.name, (event_id, name) in ticket_types, (booking_id, ticket_type_id) in booking_items, payments.booking_id and transaction_ref, (user_id, event_id) in reviews'],
       ['CHECK', 'capacity > 0, end_time > start_time, price >= 0, quantity > 0, sales_end > sales_start, booking quantity 1-10, amount >= 0, rating 1-5, paid payments need paid_at, e-mail format'],
       ['NOT NULL / DEFAULT', 'All required columns; status columns default to draft/pending, timestamps default to CURRENT_TIMESTAMP'],
       ['ENUM', 'users.role, events.status, bookings.status, payments.method and status, audit_log.action']],
      [1.3, 4.7], size=8.5)
bullet('Data Normalization:', 'The schema is in Third Normal Form (3NF).')
for lbl, txt in [
    ('1NF:', 'Every column holds one atomic value and every table has a primary key. A booking with several ticket tiers is not stored as a list in one column; each tier is a separate row in booking_items.'),
    ('2NF:', 'No non-key column depends on only part of a key. Tables with composite natural keys (booking_items, reviews, ticket_types) use a single surrogate primary key, and their columns (quantity, unit_price, rating, price) describe the whole row.'),
    ('3NF:', 'No non-key column depends on another non-key column. Venue name, building and capacity live only in venues; organization and category names live only in their own tables; events store only their foreign keys. Payment details are in payments rather than repeated in bookings. Totals and seats remaining are not stored; they are computed by the views v_booking_summary and v_ticket_availability, so they can never become inconsistent.'),
    ('Deliberate copy:', 'booking_items.unit_price copies the ticket price at the moment of booking. This is historical data, not redundancy: if an organizer later changes the price, old orders and receipts must still show what the attendee actually paid.')]:
    bullet(lbl, txt, 1)

# =====================================================================
# IV. ADVANCED SQL & BUSINESS LOGIC
# =====================================================================
heading('IV. Advanced SQL & Business Logic', page_break=True)
para('The scripts below were run against the submitted dump on MySQL 8.0; the results shown are the actual outputs.', after=4)
bullet('Multi-Table Queries')
bullet('', 'INNER JOIN (receipt / e-ticket): links bookings, users, booking_items, ticket_types, events and venues to build the receipt of booking 14. Only rows with a match in every table are returned.', 1)
code(read(f'{Q}/q1.sql')); output(read(f'{Q}/q1.out'))
bullet('', 'LEFT JOIN (event ratings): lists every event with its review count and average rating. The LEFT JOIN keeps events that have no reviews yet (shown as 0 / NULL), which an INNER JOIN would drop.', 1)
code(read(f'{Q}/q2.sql')); output(read(f'{Q}/q2.out'))
bullet('', 'RIGHT JOIN (venue utilization): the administrator sees every venue, including venues with no upcoming events, to plan room assignments.', 1)
code(read(f'{Q}/q3.sql')); output(read(f'{Q}/q3.out'))

bullet('Subqueries and Transactions')
bullet('', 'Single-row subquery: ticket tiers priced above the average paid ticket price (the inner query returns one value). Used to tag "premium" tiers on the catalog.', 1)
code(read(f'{Q}/s1.sql')); output(read(f'{Q}/s1.out'))
bullet('', 'Multi-row subquery (IN): attendees with a confirmed booking for any event of the Iskolar Developers Society, used by the organization to send event announcements to past attendees.', 1)
code(read(f'{Q}/s2.sql')); output(read(f'{Q}/s2.out'))
bullet('', 'Transaction with COMMIT (ticket upgrade): moving one ticket from Student to Regular touches three tables. Either every step is saved or none is, so the booking lines and the payment amount always agree.', 1)
code(read(f'{Q}/t1.sql')); output(read(f'{Q}/t1.out'), 'Result after COMMIT (booking 14)')
bullet('', 'Transaction with ROLLBACK (failed checkout): the booking header is inserted, but the ticket line is rejected by a trigger (the event is cancelled). ROLLBACK removes the header too, so no empty booking is left behind.', 1)
code(read(f'{Q}/t2.sql')); output(read(f'{Q}/t2.out'))
bullet('', 'The same pattern runs inside every stored procedure below: START TRANSACTION, the steps, COMMIT, and a DECLARE EXIT HANDLER FOR SQLEXCEPTION that issues ROLLBACK and re-raises the error.', 1)

bullet('Views and Stored Procedures')
bullet('', 'Security view v_user_directory: exposes users without password_hash. The web app account (sevs_web) is granted this view and not the users table, so a bug or SQL injection in the app cannot read password hashes.', 1)
code(sql_between(R, 'CREATE OR REPLACE VIEW v_user_directory', '-- Live seat count'))
output(read(f'{Q}/v_sec.out'), 'Result: the app account can read the view but not the table')
bullet('', 'Reporting views: v_ticket_availability (seats sold and remaining per ticket type), v_event_catalog (published events for the home page), v_event_sales_report (confirmed tickets and revenue per event) and v_booking_summary (the "My Tickets" wallet).', 1)
code(sql_between(R, 'CREATE OR REPLACE VIEW v_event_sales_report', '-- One row per booking'))
output(read(f'{Q}/v_sales.out'))
bullet('', 'Parameterized stored procedure sp_book_tickets(user_id, ticket_type_id, quantity, OUT booking_id): the backend checkout. It validates the input, locks the ticket type row, checks that the event is published, that tickets are on sale and that enough seats are left, then creates the booking and its line in one transaction. The price is taken from the database, never from the browser.', 1)
code(sql_between(R, 'DELIMITER $$', '-- ---------------------------------------------------------------------\n-- STORED PROCEDURE: pay a booking').replace('DELIMITER $$', 'DELIMITER $$\n', 1))
bullet('', 'sp_process_payment(booking_id, method, transaction_ref): records the payment and confirms the booking in a single transaction. sp_cancel_booking(booking_id) cancels and refunds. sp_organization_report(organization_id) returns an organization\'s events with tickets sold, revenue and average rating.', 1)
code(sql_between(R, 'CREATE PROCEDURE sp_process_payment', '-- ---------------------------------------------------------------------\n-- STORED PROCEDURE: cancel') + '\n\nDELIMITER ;')
output(read(f'{Q}/sp.out'), 'Result: a full checkout through the procedures')

bullet('Triggers and Error Handling')
bullet('', 'BEFORE triggers (data validation). Each one stops an invalid operation with SIGNAL SQLSTATE \'45000\' and a readable message the web app shows to the user:', 1)
table([['Trigger', 'Business rule enforced'],
       ['trg_booking_items_before_insert', 'Tickets can only be sold for published events and never beyond the seats of the ticket type (no overselling, even for inserts that bypass the procedure)'],
       ['trg_ticket_types_before_insert', 'The seats of all ticket types of an event cannot exceed the capacity of its venue'],
       ['trg_ticket_types_before_update', 'An organizer cannot lower the number of seats below the tickets already sold'],
       ['trg_reviews_before_insert', 'Only attendees with a confirmed booking can review, and only after the event has ended']],
      [2.1, 3.9], size=8.5, indent=0.5)
code('DELIMITER $$\n' + sql_between(R, 'CREATE TRIGGER trg_booking_items_before_insert', '-- BEFORE INSERT: the seats') + '\n\n' +
     sql_between(R, 'CREATE TRIGGER trg_reviews_before_insert', '-- AFTER UPDATE: log password') + '\nDELIMITER ;')
bullet('', 'AFTER triggers (audit log). trg_users_after_update records password and role changes (never the hash itself), trg_bookings_after_update and trg_payments_after_insert / _after_update record every status change and money movement, and trg_events_after_update records publishing and cancellation of events.', 1)
code('DELIMITER $$\n' + sql_between(R, 'CREATE TRIGGER trg_users_after_update', '-- AFTER UPDATE: log every booking') + '\nDELIMITER ;')
code("UPDATE users SET password_hash = '$2b$10$...new hash...' WHERE user_id = 2;\nSELECT * FROM audit_log;")
output(read(f'{Q}/audit.out'))
bullet('', 'Error handling in action: every invalid operation below was attempted and rejected; nothing was written to the database.', 1)
output(read(f'{Q}/errors.out'), 'Result of invalid operations')

# =====================================================================
# V. DATABASE ADMINISTRATION & MAINTENANCE
# =====================================================================
heading('V. Database Administration & Maintenance', page_break=True)
para('Operational protocols for the campus_events database.', after=4)
bullet('Backup and Recovery Strategy')
bullet('', 'Full logical backup every night at 1:00 AM and before every deployment, kept for 14 days (daily) and 8 weeks (weekly copy). --single-transaction takes a consistent snapshot of the InnoDB tables without locking the site; --routines, --triggers and --events include the stored procedures, functions and triggers that plain mysqldump would leave out.', 1)
code('mysqldump -u root -p --databases campus_events --routines --triggers --events \\\n'
     '  --single-transaction --set-gtid-purged=OFF > campus_events_2026-12-15.sql', 'Backup (mysqldump)')
bullet('', 'Recovery: restore the latest dump with the mysql client. Because the dump was made with --databases, it re-creates the database itself. The restore was tested on a clean MySQL 8.0 server: all 11 tables, 5 views, 5 routines and 9 triggers were re-created and the procedures ran.', 1)
code('mysql -u root -p < campus_events_2026-12-15.sql\n\n'
     '-- verify after restoring\n'
     'mysql -u root -p -e "USE campus_events; SHOW FULL TABLES; SHOW TRIGGERS; SHOW PROCEDURE STATUS WHERE Db = \'campus_events\';"', 'Restore (mysql client)')
bullet('', 'Access control: the web app never connects as root. It uses the account sevs_web with the role sevs_app, which can only read the views and execute the booking procedures; organizers\' dashboards use the role sevs_report (included at the end of the dump).', 1)
code(read(f'{BUILD}/06_security.sql').strip().split('\n', 3)[3], 'Least-privilege roles')

bullet('Concurrency Control')
bullet('', 'Scenario: the last seats of a popular ticket tier (e.g. the 20 VIP seats of the Web Dev Summit). Without locking, two students checking out at the same moment would both read "10 seats left", both insert a booking, and the event would be oversold. sp_book_tickets therefore reads the ticket type with SELECT ... FOR UPDATE inside its transaction: the first session locks the row, and any other session that wants to book the same tier waits until the first one commits, then sees the updated seat count.', 1)
code("START TRANSACTION;\n"
     "SELECT t.price, t.quantity, t.sales_start, t.sales_end, e.status\n"
     "  INTO v_price, v_capacity, v_start, v_end, v_status\n"
     "FROM ticket_types t\nJOIN events e ON e.event_id = t.event_id\n"
     "WHERE t.ticket_type_id = p_ticket_type_id\nFOR UPDATE;          -- exclusive row lock until COMMIT / ROLLBACK\n"
     "-- count seats sold, check, INSERT booking + booking_item ...\nCOMMIT;", 'Locking read inside sp_book_tickets')
bullet('', 'Test with two sessions (VIP tier, 19 seats left): Session A locks the row and books 10 seats; Session B tries to book 10 seats one second later. B is blocked for 3 seconds until A commits, then correctly gets "Not enough seats left" because only 9 remain.', 1)
output(read(f'{Q}/conc.out'), 'Actual two-session test')
bullet('', 'FOR SHARE is used where data only needs to stay unchanged while it is read, e.g. an organizer\'s report that must not see a ticket price change mid-way:', 1)
code("START TRANSACTION;\nSELECT ticket_type_id, name, price FROM ticket_types WHERE event_id = 6 FOR SHARE;\n-- other sessions can still read, but cannot UPDATE these rows until COMMIT\nCOMMIT;")

bullet('Data Import/Export')
bullet('', 'Export scenario: on event day the registration desk needs the confirmed attendee list of the Web Dev Summit as a CSV file it can open in Excel or Google Sheets. A header row is added with UNION ALL; fields are comma-separated and quoted.', 1)
code(read(f'{BUILD}/05_import_export.sql').split('-- Import:')[0].split('\n', 2)[2].strip(), 'Export (SELECT ... INTO OUTFILE)')
output(read(f'{HERE}/export.csv'), 'web_dev_summit_attendees.csv')
bullet('', 'Import scenario: the university facilities office sends a CSV of newly available venues. LOAD DATA INFILE loads it in one statement; IGNORE 1 LINES skips the header, and NULLIF turns empty room numbers into NULL. Rows that break a constraint (duplicate name, capacity 0) are rejected.', 1)
code(read(f'{HERE}/new_venues.csv').strip(), 'new_venues.csv')
code("LOAD DATA INFILE '/var/lib/mysql-files/new_venues.csv'\n" + read(f'{BUILD}/05_import_export.sql').split("LOAD DATA INFILE '/var/lib/mysql-files/new_venues.csv'\n")[1].split('SELECT * FROM venues;')[0].strip(), 'Import (LOAD DATA INFILE)')
output(read(f'{Q}/import.out'), 'Result: venues 7-9 were imported')
bullet('', 'Both statements read and write only inside the folder set by secure_file_priv (/var/lib/mysql-files/ on Linux; C:\\ProgramData\\MySQL\\MySQL Server 8.0\\Uploads\\ on Windows), and the account needs the FILE privilege.', 1)

# =====================================================================
# VI. CONCLUSION
# =====================================================================
heading('VI. Conclusion', page_break=True)
for t_ in [
    'The SEVS database supports every backend requirement of the campus event booking application. Its 11 tables, normalized to 3NF, store each fact once: users, organizations, venues, categories, events and ticket types describe what is offered, while bookings, booking_items, payments and reviews record what students actually did. Primary keys, 11 foreign keys, UNIQUE and CHECK constraints reject invalid data at the database level, so the rules hold no matter which program writes to it.',
    'The business logic that matters most, selling tickets and taking payments, lives in stored procedures that run as transactions with error handlers, so a booking is either fully saved or not saved at all. Row locking with SELECT ... FOR UPDATE prevents overselling when many students book the last seats at once, and BEFORE triggers apply the same seat, capacity and review rules even to statements that bypass the procedures. AFTER triggers keep an audit trail of password, role, booking, payment and event changes.',
    'Views give the web app and organizers exactly the data they need, from the public catalog to sales reports, while hiding sensitive columns, and least-privilege roles keep the application account away from the base tables. Finally, the tested mysqldump/mysql backup and restore commands and the CSV import/export scripts make the database maintainable in day-to-day operation. Together these measures ensure that the data behind SEVS stays accurate, consistent, secure and recoverable.']:
    para(t_, after=8, align=WD_ALIGN_PARAGRAPH.JUSTIFY)

out = sys.argv[1]
doc.save(out)
print('saved', out)
