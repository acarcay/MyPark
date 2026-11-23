import { SurfaceType } from '@prisma/client';
import { prisma } from '../../config/database';

export interface NearbyCourtWithMatchCount {
  id: string;
  name: string;
  description: string | null;
  latitude: number;
  longitude: number;
  hoopCount: number;
  surfaceType: SurfaceType;
  hasLighting: boolean;
  hasNets: boolean;
  surfaceQuality: number;
  isVerified: boolean;
  createdById: string;
  createdAt: Date;
  distanceKm: number;
  upcomingOpenMatchesCount: number;
  activePlayersCount: number;
}

/**
 * Find courts within `radiusKm` of `(latitude, longitude)` using PostGIS `ST_DWithin`
 * and `ST_Distance`, ordered by distance ascending, including the count of upcoming OPEN matches
 * and currently checked-in players.
 */
export async function findNearbyCourtsWithOpenMatches(
  latitude: number,
  longitude: number,
  radiusKm: number
): Promise<NearbyCourtWithMatchCount[]> {
  const radiusMeters = radiusKm * 1000;

  return prisma.$queryRaw<NearbyCourtWithMatchCount[]>`
    SELECT
      c.id,
      c.name,
      c.description,
      c.latitude,
      c.longitude,
      c."hoopCount",
      c."surfaceType",
      c."hasLighting",
      c."hasNets",
      c."surfaceQuality",
      c."isVerified",
      c."createdById",
      c."createdAt",
      ROUND(
        (
          ST_Distance(
            c.location::geography,
            ST_SetSRID(ST_MakePoint(${longitude}, ${latitude}), 4326)::geography
          ) / 1000.0
        )::numeric,
        3
      )::float AS "distanceKm",
      COUNT(DISTINCT m.id)::int AS "upcomingOpenMatchesCount",
      COUNT(DISTINCT ci.id)::int AS "activePlayersCount"
    FROM "Court" c
    LEFT JOIN "Match" m
      ON m."courtId" = c.id
      AND m.status = 'OPEN'
      AND m."scheduledAt" > NOW()
    LEFT JOIN "CourtCheckIn" ci
      ON ci."courtId" = c.id
      AND ci."expiresAt" > NOW()
    WHERE c.location IS NOT NULL
      AND ST_DWithin(
        c.location::geography,
        ST_SetSRID(ST_MakePoint(${longitude}, ${latitude}), 4326)::geography,
        ${radiusMeters}
      )
    GROUP BY c.id
    ORDER BY "distanceKm" ASC
  `;
}
