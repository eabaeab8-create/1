# Chat Application MVP

A real-time chat application built with modern web technologies.

## Tech Stack

### Backend
- **Runtime:** Node.js
- **Framework:** Express
- **Language:** TypeScript
- **Database:** PostgreSQL
- **Real-time:** Socket.io
- **Authentication:** JWT

### Frontend
- **Framework:** React 18
- **Language:** TypeScript
- **Build Tool:** Vite
- **Styling:** Tailwind CSS
- **Real-time:** Socket.io Client
- **State Management:** React Context API

## Project Structure

```
chat-app-mvp/
├── backend/                 # Backend application
│   ├── src/
│   │   ├── config/         # Configuration files
│   │   ├── controllers/    # Route controllers
│   │   ├── middlewares/    # Express middlewares
│   │   ├── models/         # Database models
│   │   ├── routes/         # API routes
│   │   ├── services/       # Business logic
│   │   ├── types/          # TypeScript types
│   │   ├── utils/          # Utility functions
│   │   ├── app.ts          # Express app setup
│   │   └── server.ts       # Server entry point
│   ├── package.json
│   └── tsconfig.json
├── frontend/                # Frontend application
│   ├── src/
│   │   ├── components/     # React components
│   │   ├── context/        # React context providers
│   │   ├── hooks/          # Custom React hooks
│   │   ├── pages/          # Page components
│   │   ├── services/       # API and Socket services
│   │   ├── types/          # TypeScript types
│   │   ├── utils/          # Utility functions
│   │   ├── App.tsx         # Root component
│   │   └── main.tsx        # Entry point
│   ├── package.json
│   ├── tsconfig.json
│   └── vite.config.ts
├── docker-compose.yml       # Docker configuration
├── package.json            # Root package.json (monorepo)
└── README.md              # This file
```

## Prerequisites

Before you begin, ensure you have the following installed:
- **Node.js** (v18 or higher)
- **npm** (v9 or higher)
- **Docker** and **Docker Compose** (for PostgreSQL)

## Getting Started

### 1. Clone the Repository

```bash
git clone <repository-url>
cd chat-app-mvp
```

### 2. Install Dependencies

Install dependencies for both backend and frontend:

```bash
npm install
```

This will install dependencies in the root, backend, and frontend workspaces.

### 3. Set Up Environment Variables

Create `.env` files in both backend and frontend directories based on the `.env.example` files:

**Backend (.env):**
```bash
cp backend/.env.example backend/.env
```

**Frontend (.env):**
```bash
cp frontend/.env.example frontend/.env
```

Update the environment variables as needed for your local setup.

### 4. Start PostgreSQL Database

Start the PostgreSQL database using Docker Compose:

```bash
npm run docker:up
```

This will start:
- PostgreSQL on `localhost:5432`
- pgAdmin on `localhost:5050` (optional, for database management)

**pgAdmin Credentials:**
- Email: `admin@chatapp.com`
- Password: `admin`

### 5. Start the Development Servers

Start both backend and frontend development servers concurrently:

```bash
npm run dev
```

Or start them individually:

```bash
# Backend only (runs on http://localhost:3001)
npm run dev:backend

# Frontend only (runs on http://localhost:5173)
npm run dev:frontend
```

### 6. Access the Application

- **Frontend:** http://localhost:5173
- **Backend API:** http://localhost:3001
- **pgAdmin:** http://localhost:5050

## Available Scripts

### Root Level

- `npm run dev` - Start both backend and frontend in development mode
- `npm run dev:backend` - Start backend only
- `npm run dev:frontend` - Start frontend only
- `npm run build` - Build both backend and frontend for production
- `npm run build:backend` - Build backend only
- `npm run build:frontend` - Build frontend only
- `npm run start` - Start production backend server
- `npm run docker:up` - Start Docker containers (PostgreSQL)
- `npm run docker:down` - Stop Docker containers
- `npm run docker:logs` - View Docker container logs

### Backend

```bash
cd backend
npm run dev          # Start development server with hot reload
npm run build        # Build for production
npm start            # Start production server
npm run typecheck    # Run TypeScript type checking
```

### Frontend

```bash
cd frontend
npm run dev          # Start Vite dev server
npm run build        # Build for production
npm run preview      # Preview production build
npm run typecheck    # Run TypeScript type checking
npm run lint         # Run ESLint
```

## Database Schema

The application uses PostgreSQL with the following main tables:

### Users Table
- `id` - UUID (Primary Key)
- `username` - VARCHAR(50) UNIQUE
- `email` - VARCHAR(255) UNIQUE
- `password_hash` - VARCHAR(255)
- `created_at` - TIMESTAMP
- `updated_at` - TIMESTAMP

### Conversations Table
- `id` - UUID (Primary Key)
- `name` - VARCHAR(100) (optional, for group chats)
- `is_group` - BOOLEAN
- `created_at` - TIMESTAMP
- `updated_at` - TIMESTAMP

### Conversation Participants Table
- `id` - UUID (Primary Key)
- `conversation_id` - UUID (Foreign Key)
- `user_id` - UUID (Foreign Key)
- `joined_at` - TIMESTAMP

### Messages Table
- `id` - UUID (Primary Key)
- `conversation_id` - UUID (Foreign Key)
- `sender_id` - UUID (Foreign Key)
- `content` - TEXT
- `created_at` - TIMESTAMP
- `updated_at` - TIMESTAMP

## API Endpoints

### Authentication
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login user
- `GET /api/auth/me` - Get current user (protected)

### Users
- `GET /api/users` - Get all users (protected)
- `GET /api/users/:id` - Get user by ID (protected)

### Messages
- `GET /api/messages/:conversationId` - Get messages for conversation (protected)
- `POST /api/messages` - Send message (protected)

### Conversations
- `POST /api/conversations` - Create new conversation (protected)
- `GET /api/conversations` - Get user's conversations (protected)
- `GET /api/conversations/:conversationId/participants` - Get conversation participants (protected)

## Socket.io Events

### Client to Server
- `join_conversation` - Join a conversation room
- `leave_conversation` - Leave a conversation room
- `send_message` - Send a message
- `typing_start` - Start typing indicator
- `typing_stop` - Stop typing indicator

### Server to Client
- `message_received` - New message received
- `user_typing` - User is typing
- `user_stopped_typing` - User stopped typing
- `error` - Error message

## Development Guidelines

### Code Style
- Use TypeScript for type safety
- Follow ESLint configuration
- Use async/await for asynchronous operations
- Write descriptive variable and function names

### Git Workflow
- Create feature branches from `main`
- Use descriptive commit messages
- Keep commits atomic and focused

### Error Handling
- Use try-catch blocks for async operations
- Return appropriate HTTP status codes
- Log errors using the logger utility

## Production Deployment

### Build for Production

```bash
npm run build
```

### Environment Variables

Ensure all production environment variables are set:
- Database credentials
- JWT secret
- CORS origins
- API URLs

### Database Migration

Run the initialization script on your production database:

```bash
psql -U <user> -d <database> -f backend/init.sql
```

## Troubleshooting

### Database Connection Issues

1. Ensure Docker containers are running:
   ```bash
   docker ps
   ```

2. Check container logs:
   ```bash
   npm run docker:logs
   ```

3. Verify environment variables in `.env` files

### Port Already in Use

If ports 3001 or 5173 are already in use:
1. Stop the conflicting process
2. Or change the ports in `.env` and `vite.config.ts`

### TypeScript Errors

Run type checking to identify issues:
```bash
npm run typecheck --workspace=backend
npm run typecheck --workspace=frontend
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## License

MIT License - feel free to use this project for learning and development.

## Support

For issues and questions, please open an issue in the repository.
