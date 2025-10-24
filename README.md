# Simple Drive API

A Rails 8.0 REST API application built for file storage and management.

## Features

- Rails 8.0 API-only application
- PostgreSQL database
- Solid Cache for caching
- Solid Queue for background jobs
- Solid Cable for WebSocket support
- CORS enabled for frontend integration
- Comprehensive error handling
- Health check endpoints

## Getting Started

### Prerequisites

- Ruby 3.3.0+
- PostgreSQL
- Bundler

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd simple_drive
```

2. Install dependencies:
```bash
bundle install
```

3. Set up environment variables:
```bash
cp .env.example .env
# Edit .env with your local configuration
```

4. Set up the database:
```bash
rails db:create
rails db:migrate
```

5. Start the server:
```bash
rails server
```

The API will be available at `http://localhost:3000`

## API Endpoints

### Health Check

- `GET /api/v1/health` - Returns application health status
- `GET /up` - Rails health check endpoint
- `GET /` - Root endpoint (redirects to health check)

### Example Response

```json
{
  "status": "ok",
  "timestamp": "2024-01-01T12:00:00Z",
  "version": "1.0.0",
  "environment": "development"
}
```

## Development

### Running Tests

```bash
rails test
```

### Code Quality

```bash
bundle exec rubocop
```

### Database Console

```bash
rails dbconsole
```

## Deployment

This application is configured with Kamal for deployment. See `config/deploy.yml` for deployment configuration.

## Environment Variables

This application uses `.env` files for environment variable management in development and test environments.

### Setting Up Environment Variables

1. Copy the example environment file:
```bash
cp .env.example .env
```

2. Edit `.env` with your local configuration:
```bash
# Database Configuration
DATABASE_URL=postgresql://username:password@localhost:5432/simple_drive_development

# Rails Configuration
RAILS_ENV=development
SECRET_KEY_BASE=your_secret_key_base_here

# Application Configuration
RAILS_HOST=localhost
RAILS_PORT=3000

# CORS Configuration
ALLOWED_ORIGINS=http://localhost:3000,http://localhost:3001
```

### Available Environment Variables

- `ALLOWED_ORIGINS` - Comma-separated list of allowed CORS origins
- `DATABASE_URL` - PostgreSQL database URL
- `RAILS_MASTER_KEY` - Rails master key for credentials
- `SECRET_KEY_BASE` - Rails secret key base for session encryption
- `RAILS_HOST` - Host for the Rails application
- `RAILS_PORT` - Port for the Rails application
- `LOG_LEVEL` - Logging level (debug, info, warn, error)

### Security Note

- Never commit `.env` files to version control
- Use `.env.example` as a template for required variables
- In production, set environment variables directly on your server or through your deployment platform

## License

This project is licensed under the MIT License.
