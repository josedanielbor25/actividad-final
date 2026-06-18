# Stage 1: Build assets con Node
FROM node:20-alpine AS node-build
WORKDIR /app
COPY package.json package-lock.json .npmrc postcss.config.js tailwind.config.js vite.config.js ./
RUN npm install
COPY resources/ ./resources/
RUN npm run build

# Stage 2: PHP runtime
FROM php:8.3-cli

WORKDIR /app

# Instalar dependencias del sistema
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    libsqlite3-dev \
    && rm -rf /var/lib/apt/lists/*

# Instalar extensiones PHP
RUN docker-php-ext-install pdo pdo_sqlite bcmath

# Instalar Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Copiar archivos del proyecto
COPY . .

# Copiar assets compilados desde stage 1
COPY --from=node-build /app/public/build ./public/build

# Instalar dependencias de PHP
RUN composer install --no-dev --prefer-dist --no-interaction

# Configurar .env para producción y generar key
RUN cp .env.example .env \
    && sed -i 's/APP_ENV=.*/APP_ENV=production/' .env \
    && sed -i 's/APP_DEBUG=.*/APP_DEBUG=false/' .env \
    && php artisan key:generate --force

# Crear base de datos SQLite
RUN touch database/database.sqlite && php artisan migrate --force

EXPOSE 8000

CMD php artisan serve --host=0.0.0.0 --port=$PORT
