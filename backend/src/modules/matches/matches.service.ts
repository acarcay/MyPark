import crypto from 'crypto';
import { MatchStatus, TeamRole } from '@prisma/client';
import { prisma } from '../../config/database';
import { AppError } from '../../utils/AppError';
import { sendPushToUsers } from '../../utils/pushNotifications';
import { CompleteMatchInput, CreateMatchInput } from './matches.schema';

const MATCH_OVERLAP_WINDOW_MS = 60 * 60 * 1000; // 60 minutes

async function assertNoOverlappingMatch(teamId: string, scheduledAt: Date, excludeMatchId?: string) {
  const windowStart = new Date(scheduledAt.getTime() - MATCH_OVERLAP_WINDOW_MS);
  const windowEnd = new Date(scheduledAt.getTime() + MATCH_OVERLAP_WINDOW_MS);

  const conflict = await prisma.match.findFirst({
    where: {
      ...(excludeMatchId ? { id: { not: excludeMatchId } } : {}),
      status: { in: [MatchStatus.OPEN, MatchStatus.FULL] },
      scheduledAt: {
        gte: windowStart,
        lte: windowEnd,
      },
      OR: [{ hostTeamId: teamId }, { guestTeamId: teamId }],
    },
  });

  if (conflict) {
    throw new AppError('Team already has a match scheduled at an overlapping time', 409);
  }
}

/**
 * Ensures a solo player without a team gets an automatic Solo Squad so they can host or challenge runs seamlessly.
 */
async function resolveOrCreateSoloTeam(userId: string) {
  const existingCaptainTeam = await prisma.team.findFirst({
    where: { captainId: userId },
  });
  if (existingCaptainTeam) {
    return existingCaptainTeam;
  }

  const user = await prisma.user.findUnique({ where: { id: userId } });
  if (!user) {
    throw new AppError('User not found', 404);
  }

  const cleanHandle = user.username.replace(/[^a-zA-Z0-9]/g, '').toUpperCase();
  const tag = (cleanHandle.slice(0, 4) || 'SOLO').padEnd(2, 'X');
  const inviteCode = crypto.randomBytes(3).toString('hex').toUpperCase();
  const baseName = `${user.username} Squad`;

  const existingByName = await prisma.team.findUnique({ where: { name: baseName } });
  const finalName = existingByName ? `${baseName} ${inviteCode.slice(0, 3)}` : baseName;

  return prisma.team.create({
    data: {
      name: finalName,
      tag,
      inviteCode,
      captainId: userId,
      logoConfig: {
        iconName: 'ball',
        primaryColor: '#FF5E1A',
        secondaryColor: '#00E5FF',
      },
      jerseyConfig: {
        pattern: 'gradient',
        primaryColor: '#FF5E1A',
        secondaryColor: '#161A23',
        accentColor: '#00E5FF',
      },
      members: {
        create: {
          userId,
          jerseyNumber: 1,
          role: TeamRole.CAPTAIN,
        },
      },
    },
  });
}

const matchInclude = {
  court: {
    select: {
      id: true,
      name: true,
      surfaceType: true,
      latitude: true,
      longitude: true,
    },
  },
  hostTeam: {
    select: {
      id: true,
      name: true,
      tag: true,
      captainId: true,
      logoConfig: true,
    },
  },
  guestTeam: {
    select: {
      id: true,
      name: true,
      tag: true,
      captainId: true,
      logoConfig: true,
    },
  },
  pickupPlayers: {
    include: {
      user: {
        select: {
          id: true,
          username: true,
          position: true,
          avatarConfig: true,
        },
      },
    },
  },
} as const;

export async function getMyUpcomingMatches(userId: string) {
  const memberships = await prisma.teamMember.findMany({
    where: { userId },
    select: { teamId: true },
  });

  const teamIds = memberships.map((m) => m.teamId);

  return prisma.match.findMany({
    where: {
      status: {
        in: [
          MatchStatus.OPEN,
          MatchStatus.FULL,
          MatchStatus.PENDING_CONFIRMATION,
          MatchStatus.COMPLETED,
        ],
      },
      OR: [
        ...(teamIds.length > 0
            ? [{ hostTeamId: { in: teamIds } }, { guestTeamId: { in: teamIds } }]
            : []),
        { pickupPlayers: { some: { userId } } },
      ],
    },
    include: matchInclude,
    orderBy: { scheduledAt: 'asc' },
  });
}

export async function createMatch(userId: string, input: CreateMatchInput) {
  const court = await prisma.court.findUnique({ where: { id: input.courtId } });
  if (!court) {
    throw new AppError('Court not found', 404);
  }

  const hostTeam = input.hostTeamId
    ? await prisma.team.findUnique({ where: { id: input.hostTeamId } })
    : await resolveOrCreateSoloTeam(userId);

  if (!hostTeam) {
    throw new AppError('Host team not found', 404);
  }
  if (hostTeam.captainId !== userId) {
    throw new AppError('Only the team captain can schedule a match', 403);
  }

  await assertNoOverlappingMatch(hostTeam.id, input.scheduledAt);

  return prisma.match.create({
    data: {
      courtId: input.courtId,
      hostTeamId: hostTeam.id,
      format: input.format,
      scheduledAt: input.scheduledAt,
      status: MatchStatus.OPEN,
    },
    include: matchInclude,
  });
}

export async function acceptMatch(matchId: string, userId: string, guestTeamId?: string) {
  const match = await prisma.match.findUnique({ where: { id: matchId } });
  if (!match) {
    throw new AppError('Match not found', 404);
  }
  if (match.status !== MatchStatus.OPEN || match.guestTeamId) {
    throw new AppError('Match is not open for accepting', 400);
  }

  const guestTeam = guestTeamId
    ? await prisma.team.findUnique({ where: { id: guestTeamId } })
    : await resolveOrCreateSoloTeam(userId);

  if (!guestTeam) {
    throw new AppError('Guest team not found', 404);
  }
  if (guestTeam.captainId !== userId) {
    throw new AppError('Only the team captain can accept a match', 403);
  }
  if (match.hostTeamId === guestTeam.id) {
    throw new AppError('Host team cannot accept its own match', 400);
  }

  await assertNoOverlappingMatch(guestTeam.id, match.scheduledAt, match.id);

  const updated = await prisma.match.update({
    where: { id: matchId },
    data: {
      guestTeamId: guestTeam.id,
      status: MatchStatus.FULL,
    },
    include: matchInclude,
  });

  sendPushToUsers(
    [updated.hostTeam.captainId],
    'Yeni Meydan Okuma! 🏀',
    `${guestTeam.name} [${guestTeam.tag}] maçını kabul etti!`,
    { matchId: updated.id, type: 'MATCH_ACCEPTED' }
  ).catch(() => {});

  return updated;
}

export async function joinMatchSolo(matchId: string, userId: string) {
  const match = await prisma.match.findUnique({
    where: { id: matchId },
    include: { _count: { select: { pickupPlayers: true } } },
  });

  if (!match) {
    throw new AppError('Match not found', 404);
  }
  if (match.status === MatchStatus.COMPLETED || match.status === MatchStatus.CANCELLED) {
    throw new AppError('This match is already finished or cancelled', 400);
  }

  const existing = await prisma.matchPlayer.findUnique({
    where: {
      matchId_userId: {
        matchId,
        userId,
      },
    },
  });

  if (existing) {
    throw new AppError('You have already joined this pickup run', 409);
  }

  await prisma.matchPlayer.create({
    data: {
      matchId,
      userId,
    },
  });

  return prisma.match.findUnique({
    where: { id: matchId },
    include: matchInclude,
  });
}

export function calculateEloRatings(
  ratingA: number,
  ratingB: number,
  scoreA: number,
  scoreB: number
): { newRatingA: number; newRatingB: number } {
  const K = 32;
  const expectedA = 1 / (1 + Math.pow(10, (ratingB - ratingA) / 400));
  const expectedB = 1 - expectedA;

  const actualA = scoreA > scoreB ? 1 : scoreA < scoreB ? 0 : 0.5;
  const actualB = 1 - actualA;

  return {
    newRatingA: Math.max(100, Math.round(ratingA + K * (actualA - expectedA))),
    newRatingB: Math.max(100, Math.round(ratingB + K * (actualB - expectedB))),
  };
}

/**
 * First captain submits the score:
 * - If a guest team participated, moves match to PENDING_CONFIRMATION awaiting opponent captain approval.
 * - If no guest team joined (solo/pickup run), immediately marks COMPLETED.
 */
export async function completeMatch(
  matchId: string,
  userId: string,
  input: CompleteMatchInput
) {
  const match = await prisma.match.findUnique({
    where: { id: matchId },
    include: { hostTeam: true, guestTeam: true },
  });

  if (!match) {
    throw new AppError('Match not found', 404);
  }
  if (match.status === MatchStatus.CANCELLED) {
    throw new AppError('Cannot complete a cancelled match', 400);
  }
  if (match.status === MatchStatus.COMPLETED) {
    throw new AppError('Match is already completed', 400);
  }

  const isCaptain =
    match.hostTeam.captainId === userId || match.guestTeam?.captainId === userId;
  if (!isCaptain) {
    throw new AppError('Only a participating team captain can record the final score', 403);
  }

  const nextStatus = match.guestTeam
    ? MatchStatus.PENDING_CONFIRMATION
    : MatchStatus.COMPLETED;

  const updated = await prisma.match.update({
    where: { id: matchId },
    data: {
      hostScore: input.hostScore,
      guestScore: input.guestScore,
      scoreSubmittedById: userId,
      status: nextStatus,
    },
    include: matchInclude,
  });

  if (nextStatus === MatchStatus.PENDING_CONFIRMATION && match.guestTeam) {
    const opponentCaptainId =
      match.hostTeam.captainId === userId
        ? match.guestTeam.captainId
        : match.hostTeam.captainId;
    sendPushToUsers(
      [opponentCaptainId],
      'Skor Onayı Bekleniyor 🏆',
      `Maç skoru girildi (${input.hostScore}-${input.guestScore}). Onaylamak için dokun!`,
      { matchId: updated.id, type: 'SCORE_PENDING' }
    ).catch(() => {});
  }

  return updated;
}

/**
 * Opposing team captain confirms the submitted score, finalizing COMPLETED status and updating ELO/W-L.
 */
export async function confirmMatchScore(matchId: string, userId: string) {
  const match = await prisma.match.findUnique({
    where: { id: matchId },
    include: { hostTeam: true, guestTeam: true },
  });

  if (!match) {
    throw new AppError('Match not found', 404);
  }
  if (match.status !== MatchStatus.PENDING_CONFIRMATION) {
    throw new AppError('Match is not awaiting score confirmation', 400);
  }
  if (!match.guestTeam || match.hostScore === null || match.guestScore === null) {
    throw new AppError('Match score data is incomplete', 400);
  }

  const isCaptain =
    match.hostTeam.captainId === userId || match.guestTeam.captainId === userId;
  if (!isCaptain) {
    throw new AppError('Only a participating team captain can confirm the score', 403);
  }
  if (match.scoreSubmittedById === userId) {
    throw new AppError('Opponent team captain must confirm the submitted score', 403);
  }

  const hostScore = match.hostScore;
  const guestScore = match.guestScore;

  return prisma.$transaction(async (tx) => {
    const updatedMatch = await tx.match.update({
      where: { id: matchId },
      data: {
        status: MatchStatus.COMPLETED,
      },
      include: matchInclude,
    });

    const { newRatingA, newRatingB } = calculateEloRatings(
      match.hostTeam.eloRating,
      match.guestTeam!.eloRating,
      hostScore,
      guestScore
    );

    const hostWon = hostScore > guestScore;
    const guestWon = guestScore > hostScore;

    await tx.team.update({
      where: { id: match.hostTeam.id },
      data: {
        eloRating: newRatingA,
        wins: { increment: hostWon ? 1 : 0 },
        losses: { increment: guestWon ? 1 : 0 },
      },
    });

    await tx.team.update({
      where: { id: match.guestTeam!.id },
      data: {
        eloRating: newRatingB,
        wins: { increment: guestWon ? 1 : 0 },
        losses: { increment: hostWon ? 1 : 0 },
      },
    });

    return updatedMatch;
  });
}

export async function cancelMatch(matchId: string, userId: string) {
  const match = await prisma.match.findUnique({
    where: { id: matchId },
    include: { hostTeam: true, guestTeam: true },
  });

  if (!match) {
    throw new AppError('Match not found', 404);
  }
  if (match.status === MatchStatus.COMPLETED) {
    throw new AppError('Completed match cannot be cancelled', 400);
  }

  const isCaptain =
    match.hostTeam.captainId === userId || match.guestTeam?.captainId === userId;
  if (!isCaptain) {
    throw new AppError('Only a participating team captain can cancel this match', 403);
  }

  return prisma.match.update({
    where: { id: matchId },
    data: {
      status: MatchStatus.CANCELLED,
    },
    include: matchInclude,
  });
}

export async function getMatchMessages(matchId: string) {
  const match = await prisma.match.findUnique({ where: { id: matchId } });
  if (!match) {
    throw new AppError('Match not found', 404);
  }

  return prisma.matchMessage.findMany({
    where: { matchId },
    orderBy: { createdAt: 'asc' },
    take: 100,
    include: {
      user: {
        select: {
          id: true,
          username: true,
          position: true,
          avatarConfig: true,
        },
      },
    },
  });
}

export async function sendMatchMessage(matchId: string, userId: string, content: string) {
  const match = await prisma.match.findUnique({ where: { id: matchId } });
  if (!match) {
    throw new AppError('Match not found', 404);
  }

  return prisma.matchMessage.create({
    data: {
      matchId,
      userId,
      content,
    },
    include: {
      user: {
        select: {
          id: true,
          username: true,
          position: true,
          avatarConfig: true,
        },
      },
    },
  });
}
