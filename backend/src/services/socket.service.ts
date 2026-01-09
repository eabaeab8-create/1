import { getIO } from '../config/socket';
import { Message } from '../types';
import logger from '../utils/logger';

export class SocketService {
  static emitNewMessage(conversationId: string, message: Message): void {
    try {
      const io = getIO();
      io.to(`conversation:${conversationId}`).emit('message_received', message);
      logger.debug(`Message emitted to conversation ${conversationId}`);
    } catch (error) {
      logger.error('Error emitting message', error);
    }
  }

  static emitError(socketId: string, error: string): void {
    try {
      const io = getIO();
      io.to(socketId).emit('error', { message: error });
    } catch (err) {
      logger.error('Error emitting error message', err);
    }
  }
}
