import { Position } from '@prisma/client';
import { z } from 'zod';
import { avatarConfigSchema } from '../auth/auth.schema';

export const updateAvatarAndStatsSchema = z.object({
  avatarConfig: avatarConfigSchema.optional(),
  position: z.nativeEnum(Position).optional(),
  heightCm: z.number().int().min(120).max(250).optional(),
});

export const updateFcmTokenSchema = z.object({
  fcmToken: z.string().min(10, 'Invalid FCM token').max(512),
});

export type UpdateAvatarAndStatsInput = z.infer<typeof updateAvatarAndStatsSchema>;
export type UpdateFcmTokenInput = z.infer<typeof updateFcmTokenSchema>;
