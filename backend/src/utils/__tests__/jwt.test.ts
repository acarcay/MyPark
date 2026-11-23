import { describe, expect, it, vi } from 'vitest';

vi.mock('../../config/env', () => ({
  env: {
    JWT_SECRET: 'super-secret-test-key-at-least-32-chars',
    JWT_EXPIRES_IN: '1h',
  },
}));

import { signToken, verifyToken } from '../jwt';

describe('JWT utilities', () => {
  it('signs and verifies a valid user payload', () => {
    const token = signToken({ userId: 'user-123', email: 'baller@myparkzone.app' });
    const decoded = verifyToken(token);
    expect(decoded.userId).toBe('user-123');
    expect(decoded.email).toBe('baller@myparkzone.app');
  });

  it('throws on tampered or invalid tokens', () => {
    expect(() => verifyToken('invalid.jwt.token')).toThrow();
  });
});
