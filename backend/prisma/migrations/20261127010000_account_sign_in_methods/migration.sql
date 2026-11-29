ALTER TABLE "User"
  ADD COLUMN "googleSubject" TEXT,
  ADD COLUMN "appleSubject" TEXT,
  ADD COLUMN "appleRevocationCredential" TEXT,
  ADD COLUMN "loginEmail" TEXT;

CREATE UNIQUE INDEX "User_googleSubject_key" ON "User"("googleSubject");
CREATE UNIQUE INDEX "User_appleSubject_key" ON "User"("appleSubject");
CREATE UNIQUE INDEX "User_loginEmail_key" ON "User"("loginEmail");

ALTER TABLE "RefreshToken" ADD COLUMN "authenticatedAt" TIMESTAMP(3);

CREATE TABLE "EmailAuthChallenge" (
  "key" CHAR(64) NOT NULL,
  "digest" CHAR(64) NOT NULL,
  "issuedAt" TIMESTAMP(3) NOT NULL,
  "expiresAt" TIMESTAMP(3) NOT NULL,
  "attempts" INTEGER NOT NULL DEFAULT 0,
  "consumedAt" TIMESTAMP(3),
  CONSTRAINT "EmailAuthChallenge_pkey" PRIMARY KEY ("key")
);

CREATE INDEX "EmailAuthChallenge_expiresAt_idx" ON "EmailAuthChallenge"("expiresAt");
