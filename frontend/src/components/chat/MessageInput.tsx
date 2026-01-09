import { useState, KeyboardEvent } from 'react';
import { useChatContext } from '../../hooks/useChatContext';

export const MessageInput = () => {
  const [message, setMessage] = useState('');
  const [isTyping, setIsTyping] = useState(false);
  const { sendMessage, startTyping, stopTyping } = useChatContext();

  const handleSend = async () => {
    if (!message.trim()) return;

    try {
      await sendMessage(message);
      setMessage('');
      stopTyping();
      setIsTyping(false);
    } catch (error) {
      console.error('Failed to send message', error);
    }
  };

  const handleKeyPress = (e: KeyboardEvent<HTMLInputElement>) => {
    if (e.key === 'Enter') {
      handleSend();
    }
  };

  const handleInputChange = (value: string) => {
    setMessage(value);

    if (value && !isTyping) {
      startTyping();
      setIsTyping(true);
    } else if (!value && isTyping) {
      stopTyping();
      setIsTyping(false);
    }
  };

  return (
    <div className="border-t bg-white p-4">
      <div className="flex gap-2">
        <input
          type="text"
          value={message}
          onChange={(e) => handleInputChange(e.target.value)}
          onKeyPress={handleKeyPress}
          placeholder="Type a message..."
          className="flex-1 border border-gray-300 rounded-lg px-4 py-2 focus:outline-none focus:ring-2 focus:ring-blue-500"
        />
        <button
          onClick={handleSend}
          disabled={!message.trim()}
          className="bg-blue-500 hover:bg-blue-600 disabled:bg-gray-300 text-white px-6 py-2 rounded-lg transition"
        >
          Send
        </button>
      </div>
    </div>
  );
};
