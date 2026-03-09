FROM oven/bun:1.3-alpine

WORKDIR /app

# Install dependencies first (better layer caching)
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile

# Copy source code
COPY . .

EXPOSE 3000

CMD ["bun", "run", "index.ts"]
