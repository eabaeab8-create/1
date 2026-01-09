import { Request, Response } from 'express';
import { UserModel } from '../models/User';
import logger from '../utils/logger';

export class UserController {
  static async getAllUsers(_req: Request, res: Response): Promise<void> {
    try {
      const users = await UserModel.findAll();

      res.status(200).json({
        users: users.map((user) => ({
          id: user.id,
          username: user.username,
          email: user.email,
          created_at: user.created_at,
        })),
      });
    } catch (error) {
      logger.error('Get all users error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }

  static async getUserById(req: Request, res: Response): Promise<void> {
    try {
      const { id } = req.params;

      const user = await UserModel.findById(id);

      if (!user) {
        res.status(404).json({ error: 'User not found' });
        return;
      }

      res.status(200).json({
        user: {
          id: user.id,
          username: user.username,
          email: user.email,
          created_at: user.created_at,
        },
      });
    } catch (error) {
      logger.error('Get user by ID error', error);
      res.status(500).json({ error: 'Internal server error' });
    }
  }
}
