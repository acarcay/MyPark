# MyParkZone

Location-based street basketball application monorepo (İstanbul & İzmir streetball radar, squads, live court check-ins, ELO leaderboard, and animated 2D avatar/jersey studio).

## Repository Structure

```text
.
├── backend/             # Node.js + TypeScript + Express + Prisma (PostgreSQL/PostGIS)
├── mobile/              # Flutter iOS & Android app (com.myparkzone.app)
├── docker-compose.yml   # PostgreSQL 16 + PostGIS 3.4 container
└── README.md
```

## Prerequisites

- [Node.js](https://nodejs.org/) (v22+ recommended)
- [Flutter SDK](https://flutter.dev/) (`>=3.3.0`)
- [Docker](https://www.docker.com/) & Docker Compose

## Local Development

### 1. Start PostgreSQL + PostGIS

```bash
docker compose up -d
```

### 2. Setup & Run Backend

```bash
cd backend
cp .env.example .env
npm install
npx prisma migrate deploy
npx tsx prisma/seed.ts
npm run dev
```

Health check: `GET http://localhost:4000/health`

### 3. Setup & Run Mobile App

```bash
cd mobile
cp .env.example .env
# Add your Mapbox public token (pk....) to mobile/.env
flutter pub get
flutter run
```

## Production Deployment (Backend Docker)

```bash
cd backend
docker build -t myparkzone-backend .
docker run -p 4000:4000 \
  -e DATABASE_URL="postgresql://..." \
  -e JWT_SECRET="your-32-char-production-secret" \
  -e CORS_ORIGIN="https://myparkzone.app" \
  myparkzone-backend
```

The container automatically runs `npx prisma migrate deploy` on startup before launching `node dist/src/server.js`.
