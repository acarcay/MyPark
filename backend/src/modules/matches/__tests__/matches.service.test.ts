import { beforeEach, describe, expect, it, vi } from 'vitest';
import { MatchStatus } from '@prisma/client';

const { mockTx, mockPrisma } = vi.hoisted(() => {
  const tx = {
    match: {
      update: vi.fn(),
    },
    team: {
      update: vi.fn(),
    },
  };

  const prisma = {
    court: { findUnique: vi.fn() },
    team: { findUnique: vi.fn(), findFirst: vi.fn(), create: vi.fn(), update: vi.fn() },
    match: {
      findUnique: vi.fn(),
      findFirst: vi.fn(),
      create: vi.fn(),
      update: vi.fn(),
      findMany: vi.fn(),
    },
    $transaction: vi.fn(async (cb: (client: typeof tx) => Promise<unknown>) => cb(tx)),
  };

  return { mockTx: tx, mockPrisma: prisma };
});

vi.mock('../../../config/database', () => ({
  prisma: mockPrisma,
}));

import {
  calculateEloRatings,
  completeMatch,
  confirmMatchScore,
  createMatch,
} from '../matches.service';

describe('calculateEloRatings', () => {
  it('awards +16 / -16 when equal-rated teams play and host wins', () => {
    const result = calculateEloRatings(1000, 1000, 21, 15);
    expect(result).toEqual({ newRatingA: 1016, newRatingB: 984 });
  });

  it('awards more ELO when an underdog upsets a higher-rated team', () => {
    const result = calculateEloRatings(1000, 1200, 21, 19);
    expect(result.newRatingA).toBeGreaterThan(1020);
    expect(result.newRatingB).toBeLessThan(1180);
  });

  it('keeps ratings equal on a tie between equal-rated teams', () => {
    const result = calculateEloRatings(1100, 1100, 15, 15);
    expect(result).toEqual({ newRatingA: 1100, newRatingB: 1100 });
  });

  it('enforces a minimum ELO floor of 100', () => {
    const result = calculateEloRatings(105, 1000, 5, 21);
    expect(result.newRatingA).toBeGreaterThanOrEqual(100);
  });
});

describe('Dual-captain score confirmation & overlap prevention', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('prevents double-booking a team within 60 minutes of an existing match', async () => {
    mockPrisma.court.findUnique.mockResolvedValue({ id: 'court-1' });
    mockPrisma.team.findUnique.mockResolvedValue({ id: 'team-1', captainId: 'cap-1' });
    mockPrisma.match.findFirst.mockResolvedValue({ id: 'existing-match' });

    await expect(
      createMatch('cap-1', {
        courtId: 'court-1',
        hostTeamId: 'team-1',
        format: 'THREE_V_THREE',
        scheduledAt: new Date(Date.now() + 3600_000),
      })
    ).rejects.toThrow('Team already has a match scheduled at an overlapping time');
  });

  it('sets status to PENDING_CONFIRMATION when host captain submits score with a guest team', async () => {
    mockPrisma.match.findUnique.mockResolvedValue({
      id: 'match-1',
      status: MatchStatus.FULL,
      hostTeam: { id: 'team-host', captainId: 'cap-host', eloRating: 1000 },
      guestTeam: { id: 'team-guest', captainId: 'cap-guest', eloRating: 1000 },
    });
    mockPrisma.match.update.mockResolvedValue({
      id: 'match-1',
      status: MatchStatus.PENDING_CONFIRMATION,
      hostScore: 21,
      guestScore: 17,
      scoreSubmittedById: 'cap-host',
    });

    const updated = await completeMatch('match-1', 'cap-host', {
      hostScore: 21,
      guestScore: 17,
    });

    expect(updated.status).toBe(MatchStatus.PENDING_CONFIRMATION);
    expect(mockPrisma.$transaction).not.toHaveBeenCalled();
  });

  it('blocks the submitting captain from confirming their own score', async () => {
    mockPrisma.match.findUnique.mockResolvedValue({
      id: 'match-1',
      status: MatchStatus.PENDING_CONFIRMATION,
      hostScore: 21,
      guestScore: 17,
      scoreSubmittedById: 'cap-host',
      hostTeam: { id: 'team-host', captainId: 'cap-host', eloRating: 1000 },
      guestTeam: { id: 'team-guest', captainId: 'cap-guest', eloRating: 1000 },
    });

    await expect(confirmMatchScore('match-1', 'cap-host')).rejects.toThrow(
      'Opponent team captain must confirm the submitted score'
    );
  });

  it('completes match and updates ELO + W/L when opposing captain confirms', async () => {
    mockPrisma.match.findUnique.mockResolvedValue({
      id: 'match-1',
      status: MatchStatus.PENDING_CONFIRMATION,
      hostScore: 21,
      guestScore: 17,
      scoreSubmittedById: 'cap-host',
      hostTeam: { id: 'team-host', captainId: 'cap-host', eloRating: 1000 },
      guestTeam: { id: 'team-guest', captainId: 'cap-guest', eloRating: 1000 },
    });
    mockTx.match.update.mockResolvedValue({
      id: 'match-1',
      status: MatchStatus.COMPLETED,
      hostScore: 21,
      guestScore: 17,
    });

    const finalized = await confirmMatchScore('match-1', 'cap-guest');

    expect(finalized.status).toBe(MatchStatus.COMPLETED);
    expect(mockTx.team.update).toHaveBeenCalledWith({
      where: { id: 'team-host' },
      data: {
        eloRating: 1016,
        wins: { increment: 1 },
        losses: { increment: 0 },
      },
    });
    expect(mockTx.team.update).toHaveBeenCalledWith({
      where: { id: 'team-guest' },
      data: {
        eloRating: 984,
        wins: { increment: 0 },
        losses: { increment: 1 },
      },
    });
  });
});
