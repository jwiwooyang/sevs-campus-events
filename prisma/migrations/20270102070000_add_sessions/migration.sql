-- CreateTable
CREATE TABLE "sessions" (
    "token_hash" CHAR(64) NOT NULL,
    "user_id" INTEGER NOT NULL,
    "expires_at" TIMESTAMPTZ NOT NULL,

    CONSTRAINT "sessions_pkey" PRIMARY KEY ("token_hash")
);

-- CreateIndex
CREATE INDEX "sessions_user_id_idx" ON "sessions"("user_id");

-- AddForeignKey
ALTER TABLE "sessions" ADD CONSTRAINT "sessions_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("user_id") ON DELETE CASCADE ON UPDATE CASCADE;

-- The two demo attendees get the public demo password. The demo organizer stays locked
-- until someone with database access runs: npm run set-password -- carla@school.edu
UPDATE "users" SET "password_hash" = 'scrypt$c76339c7ee0b8588ecededdff7512cfe$d849b0dd9404ddacbe848da75e96fde07d10250cf67cf91e8dfb19ae490ea7b4be5ede1c18dfde25a1aed7046baef00f16dfd3f1d2878b96e615abd1d197fa9f'
WHERE "email" IN ('ana@school.edu', 'ben@school.edu') AND "password_hash" = 'demo-hash';
