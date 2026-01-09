import { Response } from 'express';
import { MessageModel } from '../models/Message';
import { ConversationModel } from '../models/Conversation';
import { SocketService } from '../services/socket.service';
import { AuthRequest, SendMessageDTO } from '../types';
import logger from '../utils/logger';

export class MessageController {
  static async getMessages(req: AuthRequest, res: Response): Promise<void> {
    try {
      const { conversationId } = req.params;
      const limit = parseInt(req.query.limit as string) || 50;

      if (!req.user) {
        res.status(401).json({ error: 'Unauthorized' });
        return;
      }

      const isParticipant = await ConversationModel.isParticipant(conversationId, req.user.id);

      if (!isParticipant) {
        res.status(403).json({ error: 'Not a participant of this conversation' });
        return;
      }

      const messages = await MessageModel.findByConversationId(conversationId, limit);

      res.status(200).json({ messages });
    } catch (error) {
      logger.error('Get messages error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }

  static async sendMessage(req: AuthRequest, res: Response): Promise<void> {
    try {
      const { conversation_id, content }: SendMessageDTO = req.body;

      if (!req.user) {
        res.status(401).json({ error: 'Unauthorized' });
        return;
      }

      if (!conversation_id || !content) {
        res.status(400).json({ error: 'Conversation ID and content are required' });
        return;
      }

      const isParticipant = await ConversationModel.isParticipant(conversation_id, req.user.id);

      if (!isParticipant) {
        res.status(403).json({ error: 'Not a participant of this conversation' });
        return;
      }

      const message = await MessageModel.create(conversation_id, req.user.id, content);

      SocketService.emitNewMessage(conversation_id, message);

      res.status(201).json({
        message: 'Message sent successfully',
        data: message,
      });
    } catch (error) {
      logger.error('Send message error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }
}
