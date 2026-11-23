import { Request, Response } from 'express';
import { emitMatchMessage } from '../../config/socket';
import { AppError } from '../../utils/AppError';
import { asyncHandler } from '../../utils/asyncHandler';
import {
  AcceptMatchInput,
  CompleteMatchInput,
  CreateMatchInput,
  SendMatchMessageInput,
} from './matches.schema';
import {
  acceptMatch,
  cancelMatch,
  completeMatch,
  confirmMatchScore,
  createMatch,
  getMatchMessages,
  getMyUpcomingMatches,
  joinMatchSolo,
  sendMatchMessage,
} from './matches.service';

export const myMatches = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const matches = await getMyUpcomingMatches(req.user.userId);
  res.status(200).json({ success: true, data: matches });
});

export const create = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const match = await createMatch(req.user.userId, req.body as CreateMatchInput);
  res.status(201).json({ success: true, data: match });
});

export const accept = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const { guestTeamId } = req.body as AcceptMatchInput;
  const match = await acceptMatch(String(req.params.matchId), req.user.userId, guestTeamId);
  res.status(200).json({ success: true, data: match });
});

export const joinSolo = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const match = await joinMatchSolo(String(req.params.matchId), req.user.userId);
  res.status(200).json({ success: true, data: match });
});

export const complete = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const match = await completeMatch(
    String(req.params.matchId),
    req.user.userId,
    req.body as CompleteMatchInput
  );
  res.status(200).json({ success: true, data: match });
});

export const confirmScore = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const match = await confirmMatchScore(String(req.params.matchId), req.user.userId);
  res.status(200).json({ success: true, data: match });
});

export const cancel = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const match = await cancelMatch(String(req.params.matchId), req.user.userId);
  res.status(200).json({ success: true, data: match });
});

export const getMessages = asyncHandler(async (req: Request, res: Response) => {
  const messages = await getMatchMessages(String(req.params.matchId));
  res.status(200).json({ success: true, data: messages });
});

export const postMessage = asyncHandler(async (req: Request, res: Response) => {
  if (!req.user) {
    throw new AppError('Unauthorized', 401);
  }
  const { content } = req.body as SendMatchMessageInput;
  const message = await sendMatchMessage(String(req.params.matchId), req.user.userId, content);
  emitMatchMessage(String(req.params.matchId), message);
  res.status(201).json({ success: true, data: message });
});
