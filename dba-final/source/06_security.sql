
-- =====================================================================
--  Security: least-privilege accounts for the SEVS web app (run as root)
-- =====================================================================
CREATE ROLE IF NOT EXISTS 'sevs_app', 'sevs_report';
-- The web app books and pays only through the stored procedures and reads the views.
GRANT SELECT ON campus_events.v_event_catalog       TO 'sevs_app';
GRANT SELECT ON campus_events.v_ticket_availability TO 'sevs_app';
GRANT SELECT ON campus_events.v_booking_summary     TO 'sevs_app';
GRANT SELECT ON campus_events.v_user_directory      TO 'sevs_app';
GRANT EXECUTE ON PROCEDURE campus_events.sp_book_tickets    TO 'sevs_app';
GRANT EXECUTE ON PROCEDURE campus_events.sp_process_payment TO 'sevs_app';
GRANT EXECUTE ON PROCEDURE campus_events.sp_cancel_booking  TO 'sevs_app';
-- Organizers' dashboard: reporting only.
GRANT SELECT ON campus_events.v_event_sales_report TO 'sevs_report';
GRANT EXECUTE ON PROCEDURE campus_events.sp_organization_report TO 'sevs_report';

CREATE USER IF NOT EXISTS 'sevs_web'@'localhost' IDENTIFIED BY 'ChangeMe!2026';
GRANT 'sevs_app' TO 'sevs_web'@'localhost';
SET DEFAULT ROLE 'sevs_app' TO 'sevs_web'@'localhost';
