import { MatchFormat } from '@prisma/client';
import { z } from 'zod';

export const createMatchSchema = z.object({
  courtId: z.string().uuid('Invalid courtId'),
  hostTeamId: z.string().uuid('Invalid hostTeamId').optional(),
  format: z.nativeEnum(MatchFormat),
  scheduledAt: z.coerce.date(),
});

export const matchIdParamSchema = z.object({
  matchId: z.string().uuid('Invalid matchId'),
});

export const acceptMatchSchema = z.object({
  guestTeamId: z.string().uuid('Invalid guestTeamId').optional(),
});

export const completeMatchSchema = z.object({
  hostScore: z.number().int().min(0).max(200),
  guestScore: z.number().int().min(0).max(200),
});

export const sendMatchMessageSchema = z.object({
  content: z.string().trim().min(1, 'Message cannot be empty').max(300, 'Max 300 characters'),
});

export type CreateMatchInput = z.infer<typeof createMatchSchema>;
export type AcceptMatchInput = z.infer<typeof acceptMatchSchema>;
export type CompleteMatchInput = z.infer<typeof completeMatchSchema>;
export type SendMatchMessageInput = z.infer<typeof sendMatchMessageSchema>;
