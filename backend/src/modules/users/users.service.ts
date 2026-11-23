import { prisma } from '../../config/database';
import { AppError } from '../../utils/AppError';
import { UpdateAvatarAndStatsInput } from './users.schema';

const userPublicSelect = {
  id: true,
  email: true,
  username: true,
  position: true,
  heightCm: true,
  avatarConfig: true,
  createdAt: true,
} as const;

export async function getUserById(userId: string) {
  const user = await prisma.user.findUnique({
    where: { id: userId },
    select: userPublicSelect,
  });

  if (!user) {
    throw new AppError('User not found', 404);
  }

  return user;
}

export async function updateAvatarAndStats(userId: string, input: UpdateAvatarAndStatsInput) {
  return prisma.user.update({
    where: { id: userId },
    data: {
      ...(input.avatarConfig !== undefined ? { avatarConfig: input.avatarConfig } : {}),
      ...(input.position !== undefined ? { position: input.position } : {}),
      ...(input.heightCm !== undefined ? { heightCm: input.heightCm } : {}),
    },
    select: userPublicSelect,
  });
}

export async function updateFcmToken(userId: string, fcmToken: string) {
  await prisma.user.update({
    where: { id: userId },
    data: { fcmToken },
  });
  return { saved: true };
}

export async function deleteUserAccount(userId: string) {
  await prisma.$transaction(async (tx) => {
    const captainedTeams = await tx.team.findMany({
      where: { captainId: userId },
      include: {
        members: {
          where: { userId: { not: userId } },
          orderBy: { joinedAt: 'asc' },
          take: 1,
        },
      },
    });

    for (const team of captainedTeams) {
      if (team.members.length > 0) {
        const nextCaptain = team.members[0];
        await tx.team.update({
          where: { id: team.id },
          data: { captainId: nextCaptain.userId },
        });
        await tx.teamMember.update({
          where: { id: nextCaptain.id },
          data: { role: 'CAPTAIN' },
        });
      } else {
        await tx.match.deleteMany({
          where: { OR: [{ hostTeamId: team.id }, { guestTeamId: team.id }] },
        });
        await tx.team.delete({ where: { id: team.id } });
      }
    }

    await tx.user.delete({ where: { id: userId } });
  });

  return { deleted: true };
}
