import { Request, Response } from 'express';
import { AppError } from '../../utils/AppError';
import { asyncHandler } from '../../utils/asyncHandler';
import {
  CreateCourtInput,
  NearbyCourtsQuery,
  UpdateCourtConditionsInput,
} from './courts.schema';
import {
  checkInToCourt,
  checkOutFromCourt,
  createCourt,
  findNearbyCourts,
  getCourtById,
  updateCourtConditions,
} from './courts.service';

export const getNearbyCourts = asyncHandler(async (req: Request, res: Response) => {
  const courts = await findNearbyCourts(req.query as unknown as NearbyCourtsQuery);
  res.status(200).json({ success: true, data: courts });
});

export const getCourt = asyncHandler(async (req: Request, res: Response) => {
  const court = await getCourtById(String(req.params.courtId));
  res.status(200).json({ success: true, data: court });
});

export const create = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const court = await createCourt(req.user.userId, req.body as CreateCourtInput);
  res.status(201).json({ success: true, data: court });
});

export const checkIn = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const result = await checkInToCourt(String(req.params.courtId), req.user.userId);
  res.status(200).json({ success: true, data: result });
});

export const checkOut = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const result = await checkOutFromCourt(String(req.params.courtId), req.user.userId);
  res.status(200).json({ success: true, data: result });
});

export const patchConditions = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const updated = await updateCourtConditions(
    String(req.params.courtId),
    req.body as UpdateCourtConditionsInput
  );
  res.status(200).json({ success: true, data: updated });
});
