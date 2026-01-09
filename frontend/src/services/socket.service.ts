import { io, Socket } from 'socket.io-client';
import { SOCKET_URL, STORAGE_KEYS } from '../utils/constants';
import { Message, TypingIndicator } from '../types';

class SocketService {
  private socket: Socket | null = null;

  connect(): void {
    const token = localStorage.getItem(STORAGE_KEYS.TOKEN);

    if (!token) {
      console.error('No token found for socket connection');
      return;
    }

    this.socket = io(SOCKET_URL, {
      auth: {
        token,
      },
    });

    this.socket.on('connect', () => {
      console.log('Socket connected');
    });

    this.socket.on('disconnect', () => {
      console.log('Socket disconnected');
    });

    this.socket.on('error', (error: { message: string }) => {
      console.error('Socket error:', error);
    });
  }

  disconnect(): void {
    if (this.socket) {
      this.socket.disconnect();
      this.socket = null;
    }
  }

  joinConversation(conversationId: string): void {
    if (this.socket) {
      this.socket.emit('join_conversation', conversationId);
    }
  }

  leaveConversation(conversationId: string): void {
    if (this.socket) {
      this.socket.emit('leave_conversation', conversationId);
    }
  }

  sendTypingStart(conversationId: string): void {
    if (this.socket) {
      this.socket.emit('typing_start', conversationId);
    }
  }

  sendTypingStop(conversationId: string): void {
    if (this.socket) {
      this.socket.emit('typing_stop', conversationId);
    }
  }

  onMessageReceived(callback: (message: Message) => void): void {
    if (this.socket) {
      this.socket.on('message_received', callback);
    }
  }

  onUserTyping(callback: (data: TypingIndicator) => void): void {
    if (this.socket) {
      this.socket.on('user_typing', callback);
    }
  }

  onUserStoppedTyping(callback: (data: { userId: string }) => void): void {
    if (this.socket) {
      this.socket.on('user_stopped_typing', callback);
    }
  }

  isConnected(): boolean {
    return this.socket?.connected || false;
  }
}

export default new SocketService();
