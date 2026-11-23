import { z } from 'zod';

export const logoConfigSchema = z.object({
  iconName: z.string().min(1),
  primaryColor: z.string().min(1),
  secondaryColor: z.string().min(1),
});

export const jerseyConfigSchema = z.object({
  pattern: z.string().min(1),
  primaryColor: z.string().min(1),
  secondaryColor: z.string().min(1),
  accentColor: z.string().min(1),
});

export const createTeamSchema = z.object({
  name: z.string().min(2, 'Team name must be at least 2 characters').max(50),
  tag: z.string().min(2).max(4).toUpperCase(),
  captainJerseyNumber: z.number().int().min(0).max(99).default(1),
  logoConfig: logoConfigSchema,
  jerseyConfig: jerseyConfigSchema,
});

export const joinTeamByInviteSchema = z.object({
  inviteCode: z.string().length(6, 'Invite code must be 6 characters').toUpperCase(),
  jerseyNumber: z.number().int().min(0).max(99),
});

export const teamIdParamSchema = z.object({
  teamId: z.string().uuid('Invalid teamId'),
});

export const updateTeamDesignSchema = z
  .object({
    logoConfig: logoConfigSchema.optional(),
    jerseyConfig: jerseyConfigSchema.optional(),
  })
  .refine((data) => data.logoConfig !== undefined || data.jerseyConfig !== undefined, {
    message: 'At least one of logoConfig or jerseyConfig must be provided',
  });

export type CreateTeamInput = z.infer<typeof createTeamSchema>;
export type JoinTeamByInviteInput = z.infer<typeof joinTeamByInviteSchema>;
export type UpdateTeamDesignInput = z.infer<typeof updateTeamDesignSchema>;
