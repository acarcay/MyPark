-- DropForeignKey
ALTER TABLE "Court" DROP CONSTRAINT "Court_createdById_fkey";

-- AlterTable: Court (nullable createdById so courts persist when a user deletes their account)
ALTER TABLE "Court" ALTER COLUMN "createdById" DROP NOT NULL;

-- AlterTable: Team (ELO rating & W/L record)
ALTER TABLE "Team"
  ADD COLUMN "eloRating" INTEGER NOT NULL DEFAULT 1000,
  ADD COLUMN "wins" INTEGER NOT NULL DEFAULT 0,
  ADD COLUMN "losses" INTEGER NOT NULL DEFAULT 0;

-- AlterTable: Match (final scores)
ALTER TABLE "Match"
  ADD COLUMN "hostScore" INTEGER,
  ADD COLUMN "guestScore" INTEGER;

-- CreateTable: CourtCheckIn
CREATE TABLE "CourtCheckIn" (
    "id" UUID NOT NULL,
    "courtId" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "checkedInAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expiresAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "CourtCheckIn_pkey" PRIMARY KEY ("id")
);

-- CreateTable: MatchPlayer (Solo / Pickup participants)
CREATE TABLE "MatchPlayer" (
    "id" UUID NOT NULL,
    "matchId" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "joinedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "MatchPlayer_pkey" PRIMARY KEY ("id")
);

-- CreateTable: MatchMessage (Match lobby chat)
CREATE TABLE "MatchMessage" (
    "id" UUID NOT NULL,
    "matchId" UUID NOT NULL,
    "userId" UUID NOT NULL,
    "content" VARCHAR(300) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "MatchMessage_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "CourtCheckIn_courtId_expiresAt_idx" ON "CourtCheckIn"("courtId", "expiresAt");
CREATE UNIQUE INDEX "CourtCheckIn_courtId_userId_key" ON "CourtCheckIn"("courtId", "userId");

CREATE UNIQUE INDEX "MatchPlayer_matchId_userId_key" ON "MatchPlayer"("matchId", "userId");

CREATE INDEX "MatchMessage_matchId_createdAt_idx" ON "MatchMessage"("matchId", "createdAt");

-- AddForeignKey
ALTER TABLE "Court" ADD CONSTRAINT "Court_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "User"("id") ON DELETE SET NULL ON UPDATE CASCADE;

ALTER TABLE "CourtCheckIn" ADD CONSTRAINT "CourtCheckIn_courtId_fkey" FOREIGN KEY ("courtId") REFERENCES "Court"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "CourtCheckIn" ADD CONSTRAINT "CourtCheckIn_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "MatchPlayer" ADD CONSTRAINT "MatchPlayer_matchId_fkey" FOREIGN KEY ("matchId") REFERENCES "Match"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "MatchPlayer" ADD CONSTRAINT "MatchPlayer_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE "MatchMessage" ADD CONSTRAINT "MatchMessage_matchId_fkey" FOREIGN KEY ("matchId") REFERENCES "Match"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "MatchMessage" ADD CONSTRAINT "MatchMessage_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;
