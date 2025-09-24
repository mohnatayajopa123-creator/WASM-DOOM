# Multi-stage build для оптимизации размера образа
FROM emscripten/emsdk:3.1.50 AS builder

WORKDIR /app

# Копируем исходники
COPY src/ ./src/
COPY textscreen/ ./textscreen/
COPY pcsound/ ./pcsound/
COPY opl/ ./opl/
COPY CMakeLists.txt ./
COPY build_mobile.sh ./
COPY pre_mobile.js ./
COPY shell_mobile.html ./

# Установка дополнительных инструментов
RUN apt-get update && apt-get install -y \
    cmake \
    build-essential \
    python3 \
    && rm -rf /var/lib/apt/lists/*

# Сборка WASM модуля
RUN chmod +x build_mobile.sh && ./build_mobile.sh

# Оптимизация WASM
RUN npm install -g wasm-opt terser cssnano-cli && \
    wasm-opt -Os dist_mobile/doom-mobile.wasm -o dist_mobile/doom-mobile.wasm && \
    terser dist_mobile/*.js -c -m -o dist_mobile/app.min.js && \
    if ls dist_mobile/*.css 1> /dev/null 2>&1; then \
        cssnano dist_mobile/*.css -o dist_mobile/style.min.css; \
    else \
        echo "No CSS files found, skipping CSS optimization"; \
    fi

# Финальный образ с nginx
FROM nginx:alpine

# Установка необходимых пакетов
RUN apk update && apk add --no-cache \
    python3 \
    py3-pip \
    py3-setuptools \
    py3-wheel \
    openssl \
    openssl-dev \
    && pip3 install --no-cache-dir --break-system-packages supervisor certbot certbot-nginx

# Копируем собранные файлы
COPY --from=builder /app/dist_mobile /usr/share/nginx/html
COPY DOOM1.WAD /usr/share/nginx/html/
COPY src/default.cfg /usr/share/nginx/html/

# Копируем конфигурацию nginx
COPY nginx-site.conf /etc/nginx/conf.d/default.conf

# Копируем файлы бота
COPY telegram_bot.py /app/
COPY requirements.txt /app/

# Устанавливаем зависимости Python
RUN pip3 install --no-cache-dir --break-system-packages -r /app/requirements.txt

# Копируем supervisord конфигурацию
COPY supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Создаем директории для логов
RUN mkdir -p /var/log/supervisor /var/log/nginx /var/log/telegram-bot

# Порты
EXPOSE 80 443

# Запуск через supervisor
CMD mkdir -p /var/log/supervisor /var/log/nginx /var/log/telegram-bot && \
    /usr/bin/supervisord -c /etc/supervisor/conf.d/supervisord.conf
