import { useEffect } from 'react';
import { Layout } from '../components/layout/Layout';
import { MessageList } from '../components/chat/MessageList';
import { MessageInput } from '../components/chat/MessageInput';
import { useChatContext } from '../hooks/useChatContext';

export const ChatPage = () => {
  const { loadUsers } = useChatContext();

  useEffect(() => {
    loadUsers();
  }, [loadUsers]);

  return (
    <Layout>
      <div className="bg-white rounded-lg shadow-md h-[calc(100vh-200px)] flex flex-col">
        <div className="p-4 border-b">
          <h2 className="text-xl font-semibold">Chat Room</h2>
          <p className="text-sm text-gray-500">Welcome to the global chat</p>
        </div>
        <MessageList />
        <MessageInput />
      </div>
    </Layout>
  );
};
