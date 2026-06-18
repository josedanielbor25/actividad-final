FROM php:8.3-cli

WORKDIR /app

# Instalar dependencias del sistema
RUN apt-get update && apt-get install -y \
    git \
    unzip \
    libsqlite3-dev \
    curl \
    gnupg \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Instalar Node.js 20 y npm
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - \
    && apt-get install -y nodejs \
    && rm -rf /var/lib/apt/lists/*

# Instalar extensiones PHP
RUN docker-php-ext-install pdo pdo_sqlite bcmath

# Instalar Composer
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

# Copiar archivos del proyecto
COPY . .

# Instalar dependencias de Node y compilar assets
RUN npm install && npm run build

# Instalar dependencias de PHP
RUN composer install --no-dev --prefer-dist --no-interaction

# Configurar .env para producción y generar key
RUN cp .env.example .env \
    && sed -i 's/APP_ENV=.*/APP_ENV=production/' .env \
    && sed -i 's/APP_DEBUG=.*/APP_DEBUG=false/' .env \
    && sed -i 's|APP_URL=.*|APP_URL=https://actividad-final-ridr.onrender.com|' .env \
    && sed -i 's/SESSION_DRIVER=.*/SESSION_DRIVER=file/' .env \
    && sed -i 's/CACHE_STORE=.*/CACHE_STORE=file/' .env \
    && sed -i 's/SESSION_DOMAIN=.*/SESSION_DOMAIN=null/' .env \
    && echo "SESSION_SECURE_COOKIE=true" >> .env \
    && php artisan key:generate --force

# Crear base de datos SQLite
RUN touch database/database.sqlite && php artisan migrate --force

# Verificar que los assets existen
RUN ls -la public/build/ && cat public/build/manifest.json

EXPOSE 8000

CMD php artisan serve --host=0.0.0.0 --port=$PORT
