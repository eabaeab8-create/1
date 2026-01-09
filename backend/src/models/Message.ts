import { query } from '../config/database';
import { Message } from '../types';

export class MessageModel {
  static async create(conversationId: string, senderId: string, content: string): Promise<Message> {
    const result = await query(
      `INSERT INTO messages (conversation_id, sender_id, content) 
       VALUES ($1, $2, $3) 
       RETURNING *`,
      [conversationId, senderId, content]
    );

    return result.rows[0];
  }

  static async findByConversationId(conversationId: string, limit: number = 50): Promise<Message[]> {
    const result = await query(
      `SELECT m.*, u.username as sender_username 
       FROM messages m
       JOIN users u ON m.sender_id = u.id
       WHERE m.conversation_id = $1 
       ORDER BY m.created_at DESC 
       LIMIT $2`,
      [conversationId, limit]
    );

    return result.rows;
  }

  static async findById(id: string): Promise<Message | null> {
    const result = await query(
      'SELECT * FROM messages WHERE id = $1',
      [id]
    );

    return result.rows[0] || null;
  }
}
