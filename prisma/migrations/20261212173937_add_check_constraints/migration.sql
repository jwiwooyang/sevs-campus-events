-- Business rules Prisma's schema language cannot express
ALTER TABLE "venues"        ADD CONSTRAINT venues_capacity_chk   CHECK (capacity > 0);
ALTER TABLE "events"        ADD CONSTRAINT events_time_chk       CHECK (end_time > start_time);
ALTER TABLE "ticket_types"  ADD CONSTRAINT tt_price_chk          CHECK (price >= 0);
ALTER TABLE "ticket_types"  ADD CONSTRAINT tt_quantity_chk       CHECK (quantity > 0);
ALTER TABLE "ticket_types"  ADD CONSTRAINT tt_sales_window_chk   CHECK (sales_end > sales_start);
ALTER TABLE "booking_items" ADD CONSTRAINT bi_quantity_chk       CHECK (quantity > 0);
ALTER TABLE "booking_items" ADD CONSTRAINT bi_unit_price_chk     CHECK (unit_price >= 0);
ALTER TABLE "payments"      ADD CONSTRAINT payments_amount_chk   CHECK (amount >= 0);
ALTER TABLE "reviews"       ADD CONSTRAINT reviews_rating_chk    CHECK (rating BETWEEN 1 AND 5);
