import { useEffect } from 'react';
import socketService from '../services/socket.service';
import { useAuth } from './useAuth';

export const useSocket = () => {
  const { isAuthenticated } = useAuth();

  useEffect(() => {
    if (isAuthenticated && !socketService.isConnected()) {
      socketService.connect();
    }

    return () => {
      if (socketService.isConnected()) {
        socketService.disconnect();
      }
    };
  }, [isAuthenticated]);

  return socketService;
};
