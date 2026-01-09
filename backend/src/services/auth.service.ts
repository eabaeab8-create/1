import jwt from 'jsonwebtoken';
import { UserModel } from '../models/User';
import { JWTPayload, User } from '../types';
import logger from '../utils/logger';

export class AuthService {
  static generateToken(user: User): string {
    const payload: JWTPayload = {
      id: user.id,
      username: user.username,
      email: user.email,
    };

    return jwt.sign(payload, process.env.JWT_SECRET || 'secret', {
      expiresIn: process.env.JWT_EXPIRES_IN || '7d',
    } as jwt.SignOptions);
  }

  static async register(username: string, email: string, password: string): Promise<{ user: User; token: string }> {
    const existingUser = await UserModel.findByEmail(email);
    
    if (existingUser) {
      throw new Error('Email already registered');
    }

    const user = await UserModel.create(username, email, password);
    const token = this.generateToken(user);

    logger.info(`New user registered: ${username}`);

    return { user, token };
  }

  static async login(email: string, password: string): Promise<{ user: User; token: string }> {
    const user = await UserModel.findByEmail(email);

    if (!user) {
      throw new Error('Invalid email or password');
    }

    const isPasswordValid = await UserModel.verifyPassword(password, user.password_hash!);

    if (!isPasswordValid) {
      throw new Error('Invalid email or password');
    }

    const token = this.generateToken(user);

    logger.info(`User logged in: ${user.username}`);

    delete user.password_hash;

    return { user, token };
  }
}
