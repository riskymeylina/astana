# =====================================================
# Astana Backend Production Dockerfile
# =====================================================
FROM node:20-alpine AS builder

WORKDIR /app

# Build tools may be needed for native modules like bcrypt on Alpine
COPY package*.json ./
RUN npm ci --omit=dev && npm cache clean --force

FROM node:20-alpine

ENV NODE_ENV=production

WORKDIR /app

# Copy production dependencies and application source
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --chown=node:node . .

# Ensure entrypoint uses LF line endings and is executable, and prepare upload dirs
RUN sed -i 's/\r$//' docker-entrypoint.sh \
  && chmod +x docker-entrypoint.sh \
  && mkdir -p /app/uploads/profile-photos /app/uploads/properties /app/uploads/payment-proofs /app/uploads/consultations \
  && chown -R node:node /app/uploads

USER node

EXPOSE 3000

HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:' + (process.env.PORT || 3000) + '/api/health').then((r) => process.exit(r.ok ? 0 : 1)).catch(() => process.exit(1))"

ENTRYPOINT ["sh", "/app/docker-entrypoint.sh"]
