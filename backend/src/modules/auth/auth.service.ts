import crypto from 'crypto';
import bcrypt from 'bcryptjs';
import { prisma } from '../../config/database';
import { AppError } from '../../utils/AppError';
import { signToken } from '../../utils/jwt';
import {
  ForgotPasswordInput,
  LoginInput,
  RegisterInput,
  ResetPasswordInput,
} from './auth.schema';

const SALT_ROUNDS = 10;
const RESET_CODE_TTL_MS = 15 * 60 * 1000; // 15 minutes

export async function registerUser(input: RegisterInput) {
  const existingUser = await prisma.user.findFirst({
    where: {
      OR: [{ email: input.email }, { username: input.username }],
    },
  });

  if (existingUser) {
    throw new AppError('Email or username is already in use', 409);
  }

  const passwordHash = await bcrypt.hash(input.password, SALT_ROUNDS);

  const user = await prisma.user.create({
    data: {
      email: input.email,
      username: input.username,
      passwordHash,
      position: input.position,
      heightCm: input.heightCm,
      avatarConfig: input.avatarConfig,
    },
    select: {
      id: true,
      email: true,
      username: true,
      position: true,
      heightCm: true,
      avatarConfig: true,
      createdAt: true,
    },
  });

  const token = signToken({ userId: user.id, email: user.email });
  return { user, token };
}

export async function loginUser(input: LoginInput) {
  const user = await prisma.user.findUnique({
    where: { email: input.email },
  });

  if (!user) {
    throw new AppError('Invalid email or password', 401);
  }

  const isPasswordValid = await bcrypt.compare(input.password, user.passwordHash);
  if (!isPasswordValid) {
    throw new AppError('Invalid email or password', 401);
  }

  const token = signToken({ userId: user.id, email: user.email });

  return {
    user: {
      id: user.id,
      email: user.email,
      username: user.username,
      position: user.position,
      heightCm: user.heightCm,
      avatarConfig: user.avatarConfig,
      createdAt: user.createdAt,
    },
    token,
  };
}

export async function requestPasswordReset(input: ForgotPasswordInput) {
  const email = input.email.trim().toLowerCase();
  const user = await prisma.user.findUnique({ where: { email } });

  // Always return a generic response so we don't leak registered emails
  if (!user) {
    return {
      sent: true,
      message: 'If this email is registered, a 6-digit reset code has been sent.',
    };
  }

  const code = String(crypto.randomInt(100000, 1000000));
  const resetCodeHash = await bcrypt.hash(code, SALT_ROUNDS);
  const resetCodeExpiresAt = new Date(Date.now() + RESET_CODE_TTL_MS);

  await prisma.user.update({
    where: { id: user.id },
    data: { resetCodeHash, resetCodeExpiresAt },
  });

  if (process.env.NODE_ENV !== 'production') {
    console.log(`[MyParkZone Password Reset] ${email} -> code: ${code}`);
  }

  return {
    sent: true,
    message: 'If this email is registered, a 6-digit reset code has been sent.',
    ...(process.env.NODE_ENV === 'development' ? { devResetCode: code } : {}),
  };
}

export async function resetPassword(input: ResetPasswordInput) {
  const email = input.email.trim().toLowerCase();
  const user = await prisma.user.findUnique({ where: { email } });

  if (
    !user ||
    !user.resetCodeHash ||
    !user.resetCodeExpiresAt ||
    user.resetCodeExpiresAt.getTime() < Date.now()
  ) {
    throw new AppError('Invalid or expired reset code', 400);
  }

  const isCodeValid = await bcrypt.compare(input.code, user.resetCodeHash);
  if (!isCodeValid) {
    throw new AppError('Invalid or expired reset code', 400);
  }

  const passwordHash = await bcrypt.hash(input.newPassword, SALT_ROUNDS);

  await prisma.user.update({
    where: { id: user.id },
    data: {
      passwordHash,
      resetCodeHash: null,
      resetCodeExpiresAt: null,
    },
  });

  return { reset: true };
}
