# Webstudio Builder - Production Dockerfile for Coolify
FROM node:20-alpine AS base

# Install pnpm
RUN corepack enable && corepack prepare pnpm@9.14.4 --activate

# Set working directory
WORKDIR /app

# Copy workspace configuration
COPY pnpm-workspace.yaml pnpm-lock.yaml package.json .npmrc ./

# ===== Dependencies Stage =====
FROM base AS dependencies
# Copy all package.json files for dependency installation
COPY packages/*/package.json ./packages/
COPY apps/builder/package.json ./apps/builder/

# Install all dependencies (including dev for build)
RUN pnpm install --frozen-lockfile

# ===== Build Stage =====
FROM base AS build
# Copy dependencies from previous stage
COPY --from=dependencies /app/node_modules ./node_modules
COPY --from=dependencies /app/packages ./packages
COPY --from=dependencies /app/apps ./apps

# Copy source code
COPY . .

# Build the project
RUN pnpm --filter=@webstudio-is/http-client build
RUN pnpm --filter=@webstudio-is/builder build

# ===== Production Stage =====
FROM node:20-alpine AS production

# Install pnpm
RUN corepack enable && corepack prepare pnpm@9.14.4 --activate

# Install dumb-init for proper signal handling
RUN apk add --no-cache dumb-init

WORKDIR /app

# Copy workspace configuration
COPY pnpm-workspace.yaml pnpm-lock.yaml package.json .npmrc ./

# Copy package.json files
COPY packages/*/package.json ./packages/
COPY apps/builder/package.json ./apps/builder/

# Install production dependencies only
RUN pnpm install --frozen-lockfile --prod

# Copy built artifacts from build stage
COPY --from=build /app/apps/builder/build ./apps/builder/build
COPY --from=build /app/apps/builder/public ./apps/builder/public
COPY --from=build /app/packages ./packages

# Copy prisma client for migrations
COPY --from=build /app/packages/prisma-client ./packages/prisma-client

# Set environment
ENV NODE_ENV=production
ENV PORT=3000

# Expose port
EXPOSE 3000

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=60s --retries=3 \
  CMD node -e "require('http').get('http://localhost:3000/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Use dumb-init to handle signals properly
ENTRYPOINT ["dumb-init", "--"]

# Start the application
CMD ["pnpm", "--filter=@webstudio-is/builder", "start"]
