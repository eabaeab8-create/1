import { createContext, useState, useEffect, ReactNode } from 'react';
import { Message, User } from '../types';
import { API_ENDPOINTS } from '../utils/constants';
import api from '../services/api.service';
import socketService from '../services/socket.service';

interface ChatContextType {
  messages: Message[];
  users: User[];
  currentConversationId: string | null;
  typingUsers: Set<string>;
  setCurrentConversation: (conversationId: string) => void;
  sendMessage: (content: string) => Promise<void>;
  loadMessages: (conversationId: string) => Promise<void>;
  loadUsers: () => Promise<void>;
  startTyping: () => void;
  stopTyping: () => void;
}

export const ChatContext = createContext<ChatContextType | undefined>(undefined);

export const ChatProvider = ({ children }: { children: ReactNode }) => {
  const [messages, setMessages] = useState<Message[]>([]);
  const [users, setUsers] = useState<User[]>([]);
  const [currentConversationId, setCurrentConversationId] = useState<string | null>(null);
  const [typingUsers, setTypingUsers] = useState<Set<string>>(new Set());

  useEffect(() => {
    socketService.onMessageReceived((message: Message) => {
      setMessages((prev) => [...prev, message]);
    });

    socketService.onUserTyping((data) => {
      setTypingUsers((prev) => new Set(prev).add(data.userId));
    });

    socketService.onUserStoppedTyping((data) => {
      setTypingUsers((prev) => {
        const newSet = new Set(prev);
        newSet.delete(data.userId);
        return newSet;
      });
    });
  }, []);

  const setCurrentConversation = (conversationId: string) => {
    if (currentConversationId) {
      socketService.leaveConversation(currentConversationId);
    }
    setCurrentConversationId(conversationId);
    socketService.joinConversation(conversationId);
    loadMessages(conversationId);
  };

  const sendMessage = async (content: string) => {
    if (!currentConversationId) return;

    try {
      await api.post(API_ENDPOINTS.MESSAGES.SEND, {
        conversation_id: currentConversationId,
        content,
      });
    } catch (error) {
      console.error('Failed to send message', error);
      throw error;
    }
  };

  const loadMessages = async (conversationId: string) => {
    try {
      const response = await api.get(API_ENDPOINTS.MESSAGES.GET_BY_CONVERSATION(conversationId));
      setMessages(response.data.messages.reverse());
    } catch (error) {
      console.error('Failed to load messages', error);
    }
  };

  const loadUsers = async () => {
    try {
      const response = await api.get(API_ENDPOINTS.USERS.GET_ALL);
      setUsers(response.data.users);
    } catch (error) {
      console.error('Failed to load users', error);
    }
  };

  const startTyping = () => {
    if (currentConversationId) {
      socketService.sendTypingStart(currentConversationId);
    }
  };

  const stopTyping = () => {
    if (currentConversationId) {
      socketService.sendTypingStop(currentConversationId);
    }
  };

  return (
    <ChatContext.Provider
      value={{
        messages,
        users,
        currentConversationId,
        typingUsers,
        setCurrentConversation,
        sendMessage,
        loadMessages,
        loadUsers,
        startTyping,
        stopTyping,
      }}
    >
      {children}
    </ChatContext.Provider>
  );
};
