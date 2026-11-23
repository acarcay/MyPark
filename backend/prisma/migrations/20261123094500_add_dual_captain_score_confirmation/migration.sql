-- AlterEnum
ALTER TYPE "MatchStatus" ADD VALUE 'PENDING_CONFIRMATION';

-- AlterTable
ALTER TABLE "Match" ADD COLUMN "scoreSubmittedById" UUID;
