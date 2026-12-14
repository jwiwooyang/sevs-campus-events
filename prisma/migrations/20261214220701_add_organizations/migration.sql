-- Hosting organizations (10th table): events.organization_id -> organizations
-- CreateTable
CREATE TABLE "organizations" (
    "organization_id" SERIAL NOT NULL,
    "name" VARCHAR(120) NOT NULL,
    "short_name" VARCHAR(20) NOT NULL,
    "description" TEXT,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "organizations_pkey" PRIMARY KEY ("organization_id")
);

-- CreateIndex
CREATE UNIQUE INDEX "organizations_name_key" ON "organizations"("name");

-- CreateIndex
CREATE UNIQUE INDEX "organizations_short_name_key" ON "organizations"("short_name");

-- Events are hosted by an organization. Existing rows are moved to a placeholder
-- org first so the column can be NOT NULL (re-seed to get the real demo orgs).
ALTER TABLE "events" ADD COLUMN "organization_id" INTEGER;
INSERT INTO "organizations" ("name", "short_name", "description")
  SELECT 'Student Council', 'SC', 'Placeholder host for events created before organizations existed'
  WHERE EXISTS (SELECT 1 FROM "events");
UPDATE "events" SET "organization_id" = (SELECT "organization_id" FROM "organizations" ORDER BY "organization_id" LIMIT 1);
ALTER TABLE "events" ALTER COLUMN "organization_id" SET NOT NULL;

-- CreateIndex
CREATE INDEX "events_organization_id_idx" ON "events"("organization_id");

-- AddForeignKey
ALTER TABLE "events" ADD CONSTRAINT "events_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organizations"("organization_id") ON DELETE RESTRICT ON UPDATE CASCADE;
