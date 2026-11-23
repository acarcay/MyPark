import http from 'http';
import { Server as SocketIOServer, Socket } from 'socket.io';
import { sendMatchMessage } from '../modules/matches/matches.service';
import { verifyToken } from '../utils/jwt';
import { env } from './env';

let ioInstance: SocketIOServer | null = null;

interface AuthenticatedSocket extends Socket {
  data: {
    userId?: string;
    email?: string;
  };
}

export function initSocketServer(httpServer: http.Server): SocketIOServer {
  const allowedOrigins =
    env.CORS_ORIGIN === '*'
      ? '*'
      : env.CORS_ORIGIN.split(',')
          .map((o) => o.trim())
          .filter(Boolean);

  const io = new SocketIOServer(httpServer, {
    cors: {
      origin: allowedOrigins,
      methods: ['GET', 'POST'],
    },
  });

  io.use((socket: AuthenticatedSocket, next) => {
    const token =
      (socket.handshake.auth?.token as string | undefined) ??
      socket.handshake.headers.authorization?.replace(/^Bearer\s+/i, '');

    if (!token) {
      return next(new Error('Authentication token is required'));
    }

    try {
      const payload = verifyToken(token);
      socket.data.userId = payload.userId;
      socket.data.email = payload.email;
      next();
    } catch {
      next(new Error('Invalid authentication token'));
    }
  });

  io.on('connection', (socket: AuthenticatedSocket) => {
    socket.on('match:join', (matchId: string) => {
      if (typeof matchId === 'string' && matchId.trim().length > 0) {
        socket.join(`match:${matchId}`);
      }
    });

    socket.on('match:leave', (matchId: string) => {
      if (typeof matchId === 'string' && matchId.trim().length > 0) {
        socket.leave(`match:${matchId}`);
      }
    });

    socket.on(
      'match:message',
      async (
        payload: { matchId?: string; content?: string },
        ack?: (res: { success: boolean; error?: string }) => void
      ) => {
        try {
          const userId = socket.data.userId;
          const matchId = payload?.matchId?.trim();
          const content = payload?.content?.trim();

          if (!userId || !matchId || !content || content.length > 300) {
            ack?.({ success: false, error: 'Invalid message payload' });
            return;
          }

          const message = await sendMatchMessage(matchId, userId, content);
          io.to(`match:${matchId}`).emit('match:new_message', message);
          ack?.({ success: true });
        } catch (err) {
          ack?.({
            success: false,
            error: err instanceof Error ? err.message : 'Failed to send message',
          });
        }
      }
    );
  });

  ioInstance = io;
  return io;
}

export function emitMatchMessage(matchId: string, message: unknown): void {
  ioInstance?.to(`match:${matchId}`).emit('match:new_message', message);
}
