import { query, getClient } from '../config/database';
import { Conversation, ConversationParticipant } from '../types';

export class ConversationModel {
  static async create(participantIds: string[], name?: string, isGroup: boolean = false): Promise<Conversation> {
    const client = await getClient();
    
    try {
      await client.query('BEGIN');

      const conversationResult = await client.query(
        `INSERT INTO conversations (name, is_group) 
         VALUES ($1, $2) 
         RETURNING *`,
        [name || null, isGroup]
      );

      const conversation = conversationResult.rows[0];

      for (const userId of participantIds) {
        await client.query(
          `INSERT INTO conversation_participants (conversation_id, user_id) 
           VALUES ($1, $2)`,
          [conversation.id, userId]
        );
      }

      await client.query('COMMIT');
      return conversation;
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  static async findById(id: string): Promise<Conversation | null> {
    const result = await query(
      'SELECT * FROM conversations WHERE id = $1',
      [id]
    );

    return result.rows[0] || null;
  }

  static async findByUserId(userId: string): Promise<Conversation[]> {
    const result = await query(
      `SELECT DISTINCT c.* 
       FROM conversations c
       JOIN conversation_participants cp ON c.id = cp.conversation_id
       WHERE cp.user_id = $1
       ORDER BY c.updated_at DESC`,
      [userId]
    );

    return result.rows;
  }

  static async findParticipants(conversationId: string): Promise<ConversationParticipant[]> {
    const result = await query(
      `SELECT cp.*, u.username, u.email 
       FROM conversation_participants cp
       JOIN users u ON cp.user_id = u.id
       WHERE cp.conversation_id = $1`,
      [conversationId]
    );

    return result.rows;
  }

  static async isParticipant(conversationId: string, userId: string): Promise<boolean> {
    const result = await query(
      `SELECT 1 FROM conversation_participants 
       WHERE conversation_id = $1 AND user_id = $2`,
      [conversationId, userId]
    );

    return result.rows.length > 0;
  }
}
