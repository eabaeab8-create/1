import { Router } from 'express';
import { ConversationController } from '../controllers/conversation.controller';
import { authenticateToken } from '../middlewares/auth';

const router = Router();

router.post('/', authenticateToken, ConversationController.createConversation);
router.get('/', authenticateToken, ConversationController.getUserConversations);
router.get('/:conversationId/participants', authenticateToken, ConversationController.getConversationParticipants);

export default router;
