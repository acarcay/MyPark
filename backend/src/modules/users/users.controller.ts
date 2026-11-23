import { Request, Response } from 'express';
import { AppError } from '../../utils/AppError';
import { asyncHandler } from '../../utils/asyncHandler';
import { UpdateAvatarAndStatsInput, UpdateFcmTokenInput } from './users.schema';
import {
  deleteUserAccount,
  getUserById,
  updateAvatarAndStats,
  updateFcmToken,
} from './users.service';

export const getMe = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const user = await getUserById(req.user.userId);
  res.status(200).json({ success: true, data: user });
});

export const updateMeAvatar = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const user = await updateAvatarAndStats(req.user.userId, req.body as UpdateAvatarAndStatsInput);
  res.status(200).json({ success: true, data: user });
});

export const saveFcmToken = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const { fcmToken } = req.body as UpdateFcmTokenInput;
  const result = await updateFcmToken(req.user.userId, fcmToken);
  res.status(200).json({ success: true, data: result });
});

export const deleteMe = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const result = await deleteUserAccount(req.user.userId);
  res.status(200).json({ success: true, data: result });
});
