import { beforeEach, describe, expect, it, vi } from 'vitest';

const { mockPrisma } = vi.hoisted(() => ({
  mockPrisma: {
    court: {
      findUnique: vi.fn(),
      update: vi.fn(),
    },
  },
}));

vi.mock('../../../config/database', () => ({
  prisma: mockPrisma,
}));

import { updateCourtConditions } from '../courts.service';

describe('Courts Condition Reporting Service', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('throws 404 when court does not exist', async () => {
    mockPrisma.court.findUnique.mockResolvedValue(null);

    await expect(
      updateCourtConditions('court-missing', { hasLighting: true })
    ).rejects.toThrow('Court not found');
  });

  it('updates lighting, nets, surfaceQuality, and timestamp', async () => {
    mockPrisma.court.findUnique.mockResolvedValue({ id: 'court-1' });
    mockPrisma.court.update.mockResolvedValue({
      id: 'court-1',
      hasLighting: true,
      hasNets: false,
      surfaceQuality: 5,
    });

    const updated = await updateCourtConditions('court-1', {
      hasLighting: true,
      hasNets: false,
      surfaceQuality: 5,
    });

    expect(updated.hasLighting).toBe(true);
    expect(updated.hasNets).toBe(false);
    expect(updated.surfaceQuality).toBe(5);
    expect(mockPrisma.court.update).toHaveBeenCalledTimes(1);
    const updateArgs = mockPrisma.court.update.mock.calls[0][0];
    expect(updateArgs.data.conditionUpdatedAt).toBeInstanceOf(Date);
  });
});
