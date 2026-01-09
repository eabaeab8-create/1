import { createServer } from 'http';
import dotenv from 'dotenv';
import app from './app';
import { initializeSocket } from './config/socket';
import pool from './config/database';
import logger from './utils/logger';
import fs from 'fs';
import path from 'path';

dotenv.config();

const PORT = process.env.PORT || 3001;

const logsDir = path.join(__dirname, '..', 'logs');
if (!fs.existsSync(logsDir)) {
  fs.mkdirSync(logsDir, { recursive: true });
}

const httpServer = createServer(app);

initializeSocket(httpServer);

const startServer = async () => {
  try {
    await pool.query('SELECT NOW()');
    logger.info('Database connection established');

    httpServer.listen(PORT, () => {
      logger.info(`Server is running on port ${PORT}`);
      logger.info(`Environment: ${process.env.NODE_ENV || 'development'}`);
    });
  } catch (error) {
    logger.error('Failed to start server', error);
    process.exit(1);
  }
};

startServer();

process.on('SIGTERM', () => {
  logger.info('SIGTERM signal received: closing HTTP server');
  httpServer.close(() => {
    logger.info('HTTP server closed');
    pool.end();
    process.exit(0);
  });
});
