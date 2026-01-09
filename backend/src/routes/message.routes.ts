import { Router } from 'express';
import { MessageController } from '../controllers/message.controller';
import { authenticateToken } from '../middlewares/auth';

const router = Router();

router.get('/:conversationId', authenticateToken, MessageController.getMessages);
router.post('/', authenticateToken, MessageController.sendMessage);

export default router;
