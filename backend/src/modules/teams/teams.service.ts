import crypto from 'crypto';
import { TeamRole } from '@prisma/client';
import { prisma } from '../../config/database';
import { AppError } from '../../utils/AppError';
import {
  CreateTeamInput,
  JoinTeamByInviteInput,
  UpdateTeamDesignInput,
} from './teams.schema';

function generateInviteCode(): string {
  return crypto.randomBytes(3).toString('hex').toUpperCase();
}

export async function createTeam(captainId: string, input: CreateTeamInput) {
  return prisma.team.create({
    data: {
      name: input.name,
      tag: input.tag,
      inviteCode: generateInviteCode(),
      captainId,
      logoConfig: input.logoConfig,
      jerseyConfig: input.jerseyConfig,
      members: {
        create: {
          userId: captainId,
          jerseyNumber: input.captainJerseyNumber,
          role: TeamRole.CAPTAIN,
        },
      },
    },
    include: {
      captain: {
        select: { id: true, username: true, position: true },
      },
      members: {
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
    },
  });
}

export async function joinTeamByInvite(userId: string, input: JoinTeamByInviteInput) {
  const team = await prisma.team.findUnique({
    where: { inviteCode: input.inviteCode },
  });

  if (!team) {
    throw new AppError('Invalid invite code', 404);
  }

  const existingMember = await prisma.teamMember.findUnique({
    where: {
      teamId_userId: {
        teamId: team.id,
        userId,
      },
    },
  });

  if (existingMember) {
    throw new AppError('You are already a member of this team', 409);
  }

  const takenJersey = await prisma.teamMember.findUnique({
    where: {
      teamId_jerseyNumber: {
        teamId: team.id,
        jerseyNumber: input.jerseyNumber,
      },
    },
  });

  if (takenJersey) {
    throw new AppError(`Jersey number ${input.jerseyNumber} is already taken on this team`, 409);
  }

  return prisma.teamMember.create({
    data: {
      teamId: team.id,
      userId,
      jerseyNumber: input.jerseyNumber,
      role: TeamRole.MEMBER,
    },
    include: {
      team: {
        select: {
          id: true,
          name: true,
          tag: true,
          inviteCode: true,
          logoConfig: true,
          jerseyConfig: true,
        },
      },
    },
  });
}

export async function updateTeamDesign(
  teamId: string,
  userId: string,
  input: UpdateTeamDesignInput
) {
  const team = await prisma.team.findUnique({
    where: { id: teamId },
  });

  if (!team) {
    throw new AppError('Team not found', 404);
  }

  if (team.captainId !== userId) {
    throw new AppError('Only the team captain can update team design', 403);
  }

  return prisma.team.update({
    where: { id: teamId },
    data: {
      ...(input.logoConfig !== undefined ? { logoConfig: input.logoConfig } : {}),
      ...(input.jerseyConfig !== undefined ? { jerseyConfig: input.jerseyConfig } : {}),
    },
  });
}

export async function getMyTeams(userId: string) {
  return prisma.team.findMany({
    where: {
      members: {
        some: { userId },
      },
    },
    include: {
      captain: {
        select: { id: true, username: true, position: true },
      },
      members: {
        orderBy: { joinedAt: 'asc' },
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
    },
    orderBy: { createdAt: 'desc' },
  });
}

export async function getTeamLeaderboard(limit = 20) {
  return prisma.team.findMany({
    take: limit,
    orderBy: [{ eloRating: 'desc' }, { wins: 'desc' }, { createdAt: 'asc' }],
    select: {
      id: true,
      name: true,
      tag: true,
      eloRating: true,
      wins: true,
      losses: true,
      logoConfig: true,
      captain: {
        select: {
          id: true,
          username: true,
        },
      },
      _count: {
        select: { members: true },
      },
    },
  });
}
