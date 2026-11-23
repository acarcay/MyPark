import bcrypt from 'bcryptjs';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const { mockPrisma } = vi.hoisted(() => ({
  mockPrisma: {
    user: {
      findUnique: vi.fn(),
      update: vi.fn(),
    },
  },
}));

vi.mock('../../../config/database', () => ({
  prisma: mockPrisma,
}));

import { requestPasswordReset, resetPassword } from '../auth.service';

describe('Auth Password Reset Service', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('returns generic success without revealing unregistered emails', async () => {
    mockPrisma.user.findUnique.mockResolvedValue(null);

    const res = await requestPasswordReset({ email: 'nobody@myparkzone.app' });

    expect(res.sent).toBe(true);
    expect(mockPrisma.user.update).not.toHaveBeenCalled();
  });

  it('generates and hashes a 6-digit reset code for existing users', async () => {
    mockPrisma.user.findUnique.mockResolvedValue({
      id: 'user-1',
      email: 'baller@myparkzone.app',
    });
    mockPrisma.user.update.mockResolvedValue({});

    const res = await requestPasswordReset({ email: 'baller@myparkzone.app' });

    expect(res.sent).toBe(true);
    expect(mockPrisma.user.update).toHaveBeenCalledTimes(1);
    const updateArg = mockPrisma.user.update.mock.calls[0][0];
    expect(updateArg.where).toEqual({ id: 'user-1' });
    expect(typeof updateArg.data.resetCodeHash).toBe('string');
    expect(updateArg.data.resetCodeExpiresAt).toBeInstanceOf(Date);
  });

  it('rejects expired or wrong reset codes', async () => {
    const hash = await bcrypt.hash('123456', 4);
    mockPrisma.user.findUnique.mockResolvedValue({
      id: 'user-1',
      email: 'baller@myparkzone.app',
      resetCodeHash: hash,
      resetCodeExpiresAt: new Date(Date.now() - 1000),
    });

    await expect(
      resetPassword({
        email: 'baller@myparkzone.app',
        code: '123456',
        newPassword: 'NewStrongPassword1',
      })
    ).rejects.toThrow('Invalid or expired reset code');
  });

  it('updates passwordHash and clears reset code when valid', async () => {
    const hash = await bcrypt.hash('654321', 4);
    mockPrisma.user.findUnique.mockResolvedValue({
      id: 'user-1',
      email: 'baller@myparkzone.app',
      resetCodeHash: hash,
      resetCodeExpiresAt: new Date(Date.now() + 60_000),
    });
    mockPrisma.user.update.mockResolvedValue({});

    const res = await resetPassword({
      email: 'baller@myparkzone.app',
      code: '654321',
      newPassword: 'NewStrongPassword1',
    });

    expect(res).toEqual({ reset: true });
    expect(mockPrisma.user.update).toHaveBeenCalledTimes(1);
    const updateData = mockPrisma.user.update.mock.calls[0][0].data;
    expect(updateData.resetCodeHash).toBeNull();
    expect(updateData.resetCodeExpiresAt).toBeNull();
    expect(await bcrypt.compare('NewStrongPassword1', updateData.passwordHash)).toBe(true);
  });
});
