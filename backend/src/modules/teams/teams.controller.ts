import { Request, Response } from 'express';
import { AppError } from '../../utils/AppError';
import { asyncHandler } from '../../utils/asyncHandler';
import {
  CreateTeamInput,
  JoinTeamByInviteInput,
  UpdateTeamDesignInput,
} from './teams.schema';
import {
  createTeam,
  getMyTeams,
  getTeamLeaderboard,
  joinTeamByInvite,
  updateTeamDesign,
} from './teams.service';

export const create = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const team = await createTeam(req.user.userId, req.body as CreateTeamInput);
  res.status(201).json({ success: true, data: team });
});

export const join = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const membership = await joinTeamByInvite(req.user.userId, req.body as JoinTeamByInviteInput);
  res.status(201).json({ success: true, data: membership });
});

export const updateDesign = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const team = await updateTeamDesign(
    String(req.params.teamId),
    req.user.userId,
    req.body as UpdateTeamDesignInput
  );
  res.status(200).json({ success: true, data: team });
});

export const myTeams = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const teams = await getMyTeams(req.user.userId);
  res.status(200).json({ success: true, data: teams });
});

export const leaderboard = asyncHandler(async (_req: Request, res: Response) => {
  const teams = await getTeamLeaderboard();
  res.status(200).json({ success: true, data: teams });
});
