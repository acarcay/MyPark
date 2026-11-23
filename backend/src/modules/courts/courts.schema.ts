import { SurfaceType } from '@prisma/client';
import { z } from 'zod';

export const createCourtSchema = z.object({
  name: z.string().min(2, 'Court name must be at least 2 characters').max(100),
  description: z.string().max(500).optional(),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  hoopCount: z.number().int().min(1).max(20).default(2),
  surfaceType: z.nativeEnum(SurfaceType).default(SurfaceType.ASPHALT),
});

export const nearbyCourtsQuerySchema = z.object({
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
  radiusKm: z.coerce.number().positive().max(100).default(10),
});

export const courtIdParamSchema = z.object({
  courtId: z.string().uuid('Invalid courtId'),
});

export const updateCourtConditionsSchema = z
  .object({
    hasLighting: z.boolean().optional(),
    hasNets: z.boolean().optional(),
    surfaceQuality: z.number().int().min(1).max(5).optional(),
  })
  .refine(
    (d) =>
      d.hasLighting !== undefined ||
      d.hasNets !== undefined ||
      d.surfaceQuality !== undefined,
    { message: 'At least one condition field must be provided' }
  );

export type CreateCourtInput = z.infer<typeof createCourtSchema>;
export type NearbyCourtsQuery = z.infer<typeof nearbyCourtsQuerySchema>;
export type UpdateCourtConditionsInput = z.infer<typeof updateCourtConditionsSchema>;
