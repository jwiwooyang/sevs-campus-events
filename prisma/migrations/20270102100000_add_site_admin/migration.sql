-- Makes the project owner's account on the live site an admin, so it can manage every event.
-- The name check keeps this from promoting whoever has the same id in another database.
UPDATE "users" SET "role" = 'admin'
WHERE "user_id" = 4 AND "first_name" = 'Viviene' AND "role" = 'attendee';
