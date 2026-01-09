import { Request } from 'express';

export interface User {
  id: string;
  username: string;
  email: string;
  password_hash?: string;
  created_at: Date;
  updated_at: Date;
}

export interface Message {
  id: string;
  conversation_id: string;
  sender_id: string;
  content: string;
  created_at: Date;
  updated_at: Date;
}

export interface Conversation {
  id: string;
  name?: string;
  is_group: boolean;
  created_at: Date;
  updated_at: Date;
}

export interface ConversationParticipant {
  id: string;
  conversation_id: string;
  user_id: string;
  joined_at: Date;
}

export interface AuthRequest extends Request {
  user?: {
    id: string;
    username: string;
    email: string;
  };
}

export interface JWTPayload {
  id: string;
  username: string;
  email: string;
}

export interface RegisterDTO {
  username: string;
  email: string;
  password: string;
}

export interface LoginDTO {
  email: string;
  password: string;
}

export interface SendMessageDTO {
  conversation_id: string;
  content: string;
}

export interface CreateConversationDTO {
  participant_ids: string[];
  name?: string;
  is_group?: boolean;
}
