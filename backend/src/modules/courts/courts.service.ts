import { prisma } from '../../config/database';
import { AppError } from '../../utils/AppError';
import { findNearbyCourtsWithOpenMatches, NearbyCourtWithMatchCount } from './court.repository';
import {
  CreateCourtInput,
  NearbyCourtsQuery,
  UpdateCourtConditionsInput,
} from './courts.schema';

const CHECK_IN_DURATION_MS = 2 * 60 * 60 * 1000; // 2 hours

export async function getCourtById(courtId: string) {
  const now = new Date();
  const court = await prisma.court.findUnique({
    where: { id: courtId },
    include: {
      checkIns: {
        where: {
          expiresAt: { gt: now },
        },
        orderBy: { checkedInAt: 'desc' },
        include: {
          user: {
            select: {
              id: true,
              username: true,
              position: true,
              heightCm: true,
              avatarConfig: true,
            },
          },
        },
      },
      matches: {
        where: {
          scheduledAt: {
            gte: now,
          },
        },
        orderBy: { scheduledAt: 'asc' },
        include: {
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
        },
      },
    },
  });

  if (!court) {
    throw new AppError('Court not found', 404);
  }

  return court;
}

export async function createCourt(createdById: string, input: CreateCourtInput) {
  const court = await prisma.court.create({
    data: {
      name: input.name,
      description: input.description,
      latitude: input.latitude,
      longitude: input.longitude,
      hoopCount: input.hoopCount,
      surfaceType: input.surfaceType,
      createdById,
    },
  });

  await prisma.$executeRaw`
    UPDATE "Court"
    SET location = ST_SetSRID(ST_MakePoint(${input.longitude}, ${input.latitude}), 4326)
    WHERE id = ${court.id}::uuid
  `;

  return court;
}

export async function findNearbyCourts(
  query: NearbyCourtsQuery
): Promise<NearbyCourtWithMatchCount[]> {
  return findNearbyCourtsWithOpenMatches(query.lat, query.lng, query.radiusKm);
}

export async function checkInToCourt(courtId: string, userId: string) {
  const court = await prisma.court.findUnique({ where: { id: courtId } });
  if (!court) {
    throw new AppError('Court not found', 404);
  }

  const now = new Date();
  const expiresAt = new Date(now.getTime() + CHECK_IN_DURATION_MS);

  // Remove any active check-in at other courts so a player is only at one court at a time
  await prisma.courtCheckIn.deleteMany({
    where: {
      userId,
      courtId: { not: courtId },
    },
  });

  return prisma.courtCheckIn.upsert({
    where: {
      courtId_userId: {
        courtId,
        userId,
      },
    },
    update: {
      checkedInAt: now,
      expiresAt,
    },
    create: {
      courtId,
      userId,
      checkedInAt: now,
      expiresAt,
    },
    include: {
      user: {
        select: {
          id: true,
          username: true,
          position: true,
          heightCm: true,
          avatarConfig: true,
        },
      },
    },
  });
}

export async function checkOutFromCourt(courtId: string, userId: string) {
  await prisma.courtCheckIn.deleteMany({
    where: {
      courtId,
      userId,
    },
  });
  return { checkedOut: true };
}

export async function updateCourtConditions(
  courtId: string,
  input: UpdateCourtConditionsInput
) {
  const existing = await prisma.court.findUnique({ where: { id: courtId } });
  if (!existing) {
    throw new AppError('Court not found', 404);
  }

  return prisma.court.update({
    where: { id: courtId },
    data: {
      ...(input.hasLighting !== undefined ? { hasLighting: input.hasLighting } : {}),
      ...(input.hasNets !== undefined ? { hasNets: input.hasNets } : {}),
      ...(input.surfaceQuality !== undefined
        ? { surfaceQuality: input.surfaceQuality }
        : {}),
      conditionUpdatedAt: new Date(),
    },
  });
}
