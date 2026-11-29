ALTER TYPE "OtpPurpose" ADD VALUE 'ADMIN_ACCOUNT_METHOD';

ALTER TABLE "User"
  ADD COLUMN "adminGoogleSubject" TEXT,
  ADD COLUMN "adminAppleSubject" TEXT,
  ADD COLUMN "adminLoginEmail" TEXT;

CREATE UNIQUE INDEX "User_adminGoogleSubject_key" ON "User"("adminGoogleSubject");
CREATE UNIQUE INDEX "User_adminAppleSubject_key" ON "User"("adminAppleSubject");
CREATE UNIQUE INDEX "User_adminLoginEmail_key" ON "User"("adminLoginEmail");
