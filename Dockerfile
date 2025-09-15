# Use a imagem oficial do Node.js Alpine (mais leve)
FROM node:22-alpine AS base

# Instalar pnpm globalmente
RUN corepack enable && corepack prepare pnpm@latest --activate

# Definir diretório de trabalho
WORKDIR /app

# Copiar arquivos de configuração do workspace
COPY pnpm-workspace.yaml pnpm-lock.yaml package.json* ./

# Copiar package.json do app específico
COPY apps/server/package.json ./apps/server/

# Stage de dependências de produção
FROM base AS deps
# Instalar apenas dependências de produção para o workspace específico
RUN pnpm install --prod --frozen-lockfile --filter=server

# Stage de dependências de desenvolvimento
FROM base AS deps-dev
# Instalar todas as dependências do workspace
RUN pnpm install --frozen-lockfile

# Stage de build (se necessário)
FROM deps-dev AS build
# Copiar código fonte completo
COPY . .
# Executar build se houver (typescript, etc) apenas para o app server
# RUN pnpm --filter=server run build

# Stage de produção final
FROM base AS production

# Criar usuário não-root para segurança
RUN addgroup -g 1001 -S nodejs && \
    adduser -S fastify -u 1001

# Copiar arquivos de configuração do workspace
COPY --chown=fastify:nodejs pnpm-workspace.yaml pnpm-lock.yaml package.json* ./
COPY --chown=fastify:nodejs apps/server/package.json ./apps/server/

# Copiar dependências de produção (node_modules do workspace)
COPY --from=deps --chown=fastify:nodejs /app/node_modules ./node_modules

# Copiar código fonte do app server
COPY --chown=fastify:nodejs apps/server ./apps/server

# Se houver build, copiar os arquivos compilados
# COPY --from=build --chown=fastify:nodejs /app/apps/server/dist ./apps/server/dist

# Definir o diretório de trabalho para o app específico
WORKDIR /app/apps/server

# Mudar para usuário não-root
USER fastify

# Expor a porta da aplicação (ajuste conforme necessário)
EXPOSE 3000

# Definir variáveis de ambiente
ENV NODE_ENV=production
ENV PORT=3000

# Comando de inicialização usando pnpm do workspace
CMD ["pnpm", "--filter=server", "start"]
