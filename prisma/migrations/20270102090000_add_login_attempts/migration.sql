-- CreateTable
CREATE TABLE "login_attempts" (
    "login_attempt_id" SERIAL NOT NULL,
    "key_hash" CHAR(64) NOT NULL,
    "attempted_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "login_attempts_pkey" PRIMARY KEY ("login_attempt_id")
);

-- CreateIndex
CREATE INDEX "login_attempts_key_hash_attempted_at_idx" ON "login_attempts"("key_hash", "attempted_at");
