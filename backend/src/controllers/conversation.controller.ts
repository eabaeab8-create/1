import { Response } from 'express';
import { ConversationModel } from '../models/Conversation';
import { AuthRequest, CreateConversationDTO } from '../types';
import logger from '../utils/logger';

export class ConversationController {
  static async createConversation(req: AuthRequest, res: Response): Promise<void> {
    try {
      const { participant_ids, name, is_group }: CreateConversationDTO = req.body;

      if (!req.user) {
        res.status(401).json({ error: 'Unauthorized' });
        return;
      }

      if (!participant_ids || !Array.isArray(participant_ids) || participant_ids.length === 0) {
        res.status(400).json({ error: 'Participant IDs are required' });
        return;
      }

      const allParticipants = [...new Set([req.user.id, ...participant_ids])];

      const conversation = await ConversationModel.create(
        allParticipants,
        name,
        is_group || allParticipants.length > 2
      );

      res.status(201).json({
        message: 'Conversation created successfully',
        conversation,
      });
    } catch (error) {
      logger.error('Create conversation error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }

  static async getUserConversations(req: AuthRequest, res: Response): Promise<void> {
    try {
      if (!req.user) {
        res.status(401).json({ error: 'Unauthorized' });
        return;
      }

      const conversations = await ConversationModel.findByUserId(req.user.id);

      res.status(200).json({ conversations });
    } catch (error) {
      logger.error('Get user conversations error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }

  static async getConversationParticipants(req: AuthRequest, res: Response): Promise<void> {
    try {
      const { conversationId } = req.params;

      if (!req.user) {
        res.status(401).json({ error: 'Unauthorized' });
        return;
      }

      const isParticipant = await ConversationModel.isParticipant(conversationId, req.user.id);

      if (!isParticipant) {
        res.status(403).json({ error: 'Not a participant of this conversation' });
        return;
      }

      const participants = await ConversationModel.findParticipants(conversationId);

      res.status(200).json({ participants });
    } catch (error) {
      logger.error('Get conversation participants error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }
}
