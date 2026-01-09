export const API_URL = import.meta.env.VITE_API_URL || 'http://localhost:3001';
export const SOCKET_URL = import.meta.env.VITE_SOCKET_URL || 'http://localhost:3001';

export const API_ENDPOINTS = {
  AUTH: {
    REGISTER: '/api/auth/register',
    LOGIN: '/api/auth/login',
    ME: '/api/auth/me',
  },
  USERS: {
    GET_ALL: '/api/users',
    GET_BY_ID: (id: string) => `/api/users/${id}`,
  },
  MESSAGES: {
    GET_BY_CONVERSATION: (conversationId: string) => `/api/messages/${conversationId}`,
    SEND: '/api/messages',
  },
};

export const STORAGE_KEYS = {
  TOKEN: 'auth_token',
  USER: 'user',
};
