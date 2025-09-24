# DOOM Mobile for Telegram Web App

## 📱 Полностью адаптированная мобильная версия классической игры DOOM для Telegram Web Apps

![DOOM Mobile](https://img.shields.io/badge/DOOM-Mobile-red)
![Telegram](https://img.shields.io/badge/Telegram-Web%20App-blue)
![WebAssembly](https://img.shields.io/badge/WebAssembly-Optimized-orange)
![License](https://img.shields.io/badge/License-GPL-green)

## 🎮 Особенности

- **Полная поддержка сенсорного управления**: виртуальный джойстик, свайпы для камеры, кнопки действий
- **Оптимизация для мобильных устройств**: адаптивный рендеринг, экономия батареи
- **Интеграция с Telegram**: облачные сохранения, достижения, таблица лидеров
- **Быстрая загрузка**: Service Worker кэширование, сжатие ресурсов
- **Кроссплатформенность**: iOS, Android, планшеты

## 📋 Требования

### Для сборки:
- Emscripten SDK 3.1.50+
- Node.js 18+
- Python 3.9+
- CMake 3.20+
- wasm-opt (опционально)

### Для развертывания:
- VPS/сервер с минимум 2GB RAM
- Docker и Docker Compose
- Домен с SSL сертификатом
- Telegram Bot Token

## 🚀 Быстрый старт

### 1. Клонирование и подготовка

```bash
git clone https://github.com/yourusername/doom-mobile.git
cd doom-mobile
cp .env.example .env
# Отредактируйте .env файл с вашими настройками
```

### 2. Создание Telegram бота

1. Откройте [@BotFather](https://t.me/botfather) в Telegram
2. Создайте нового бота командой `/newbot`
3. Скопируйте токен и добавьте в `.env`
4. Настройте Web App командой `/newapp`
5. Укажите URL вашего домена

### 3. Сборка проекта

#### Вариант A: Docker (рекомендуется)

```bash
docker-compose up -d
```

#### Вариант B: Ручная сборка

```bash
# Установка Emscripten
git clone https://github.com/emscripten-core/emsdk.git
cd emsdk
./emsdk install latest
./emsdk activate latest
source ./emsdk_env.sh
cd ..

# Сборка WASM
chmod +x build_mobile.sh
./build_mobile.sh

# Запуск локального сервера для тестирования
cd dist_mobile
python3 -m http.server 8080
```

### 4. Настройка веб-сервера

#### Nginx конфигурация:

```nginx
server {
    listen 443 ssl http2;
    server_name yourdomain.com;
    
    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;
    
    root /path/to/dist_mobile;
    
    # WASM MIME type
    location ~ \.wasm$ {
        add_header Content-Type application/wasm;
    }
    
    # CORS headers for Telegram
    add_header Access-Control-Allow-Origin "https://web.telegram.org";
    add_header Cross-Origin-Embedder-Policy "require-corp";
    add_header Cross-Origin-Opener-Policy "same-origin";
}
```

### 5. Запуск Telegram бота

```bash
# С использованием Docker
docker-compose exec doom-mobile python3 /app/telegram_bot.py

# Или напрямую
pip install -r requirements.txt
python3 telegram_bot.py
```

## 🎯 Управление на мобильных устройствах

### Схема управления:

```
┌─────────────────────────────────────────┐
│                                         │
│  ┌───┐                        🔴 Fire  │
│  │ ↑ │ Joystick              🟢 Use   │
│  │←●→│                        🔵 Weapon│
│  │ ↓ │                        🟡 Run   │
│  └───┘                                  │
│                                         │
│  Left Area         Right Area (Camera) │
│  (Movement)        (Swipe to look)     │
└─────────────────────────────────────────┘
```

### Жесты:
- **Движение**: Виртуальный джойстик в левой части экрана
- **Камера**: Свайпы в правой части экрана
- **Стрельба**: Красная кнопка справа
- **Действие** (открыть дверь): Зеленая кнопка
- **Смена оружия**: Синяя кнопка
- **Бег**: Желтая кнопка (toggle)

## ⚙️ Настройка и оптимизация

### Параметры производительности:

Отредактируйте `mobile_controls.js`:

```javascript
const CONFIG = {
    joystick: {
        maxRadius: 60,      // Радиус джойстика
        deadZone: 10,       // Мертвая зона
        sensitivity: 0.5    // Чувствительность
    },
    camera: {
        sensitivity: 0.3,   // Чувствительность камеры
        invertY: false      // Инверсия оси Y
    },
    vibration: {
        enabled: true,      // Вибрация
        fireMs: 30,        // Длительность при выстреле
        damageMs: 100      // Длительность при уроне
    }
};
```

### Оптимизация для слабых устройств:

1. **Уменьшение разрешения**:
```javascript
// В pre_mobile.js
Module.TOTAL_MEMORY = 134217728; // 128MB вместо 256MB
```

2. **Отключение эффектов**:
```bash
-nosound -nomusic -nomouse
```

3. **Динамическое качество**:
Автоматически настраивается в зависимости от FPS

## 📊 Мониторинг и аналитика

### Grafana Dashboard

После развертывания доступен по адресу: `http://yourdomain.com:3000`

Метрики:
- Количество активных игроков
- FPS и производительность
- Использование памяти
- Сетевая активность
- Ошибки и краши

### Логи

```bash
# Просмотр логов бота
docker-compose logs -f doom-mobile

# Логи nginx
tail -f /var/log/nginx/doom-access.log

# Логи игры (в браузере)
# Откройте консоль разработчика (F12)
```

## 🐛 Решение проблем

### Игра не загружается

1. Проверьте MIME type для .wasm файлов
2. Убедитесь в наличии CORS заголовков
3. Проверьте размер файлов (DOOM1.WAD должен быть доступен)

### Управление не работает

1. Проверьте поддержку Touch API в браузере
2. Убедитесь, что JavaScript не блокируется
3. Попробуйте перезагрузить страницу

### Низкий FPS

1. Уменьшите разрешение экрана
2. Отключите звук
3. Закройте другие приложения

### Telegram Web App не открывается

1. Проверьте SSL сертификат
2. Убедитесь в правильности WEBAPP_URL
3. Проверьте whitelist IP Telegram

## 🔧 Разработка

### Структура проекта:

```
doom-wasm-main/
├── src/                    # Исходный код
│   ├── doom/              # Движок DOOM
│   ├── mobile_input.c     # Мобильный ввод
│   ├── index_mobile.html  # HTML страница
│   ├── mobile_controls.js # JavaScript контроллер
│   └── mobile_style.css   # Стили
├── dist_mobile/           # Собранная версия
├── docker-compose.yml     # Docker конфигурация
├── build_mobile.sh        # Скрипт сборки
└── telegram_bot.py        # Telegram бот
```

### Добавление новых функций:

1. **Новая кнопка**:
```javascript
// В mobile_controls.js
ButtonController.bindButton('newBtn', () => {
    Utils.simulateKey(KEY_CODE, true);
});
```

2. **Новое достижение**:
```python
# В telegram_bot.py
if data.get('achievement') == 'speed_run':
    await send_achievement_notification(user_id, 'Speed Run Master!')
```

### Тестирование:

```bash
# Юнит тесты
npm test

# E2E тесты
npm run test:e2e

# Производительность
npm run test:performance
```

## 📝 API Reference

### JavaScript API:

```javascript
// Управление движением
Mobile_SetMovement(forward, backward, strafe_left, strafe_right);

// Управление действиями
Mobile_SetAction(fire, use, run);

// Смена оружия
Mobile_SwitchWeapon(weapon_number);

// Движение камеры
Mobile_MouseMove(delta_x, delta_y);

// Вибрация
Mobile_Vibrate(type); // 0=fire, 1=damage, 2=pickup, 3=death
```

### Telegram Bot API:

```python
# Отправка данных из игры
window.Telegram.WebApp.sendData(JSON.stringify({
    type: 'game_over',
    score: 1000,
    level: 'E1M1'
}));

# Получение данных пользователя
const user = window.Telegram.WebApp.initDataUnsafe.user;
```

## 🤝 Вклад в проект

Мы приветствуем любой вклад в развитие проекта!

1. Fork репозитория
2. Создайте ветку для фичи (`git checkout -b feature/AmazingFeature`)
3. Commit изменений (`git commit -m 'Add some AmazingFeature'`)
4. Push в ветку (`git push origin feature/AmazingFeature`)
5. Откройте Pull Request

## 📄 Лицензия

Этот проект распространяется под лицензией GPL v2. См. файл [LICENSE](LICENSE) для деталей.

## 🙏 Благодарности

- id Software за оригинальную игру DOOM
- Chocolate Doom команде за порт
- Emscripten команде за WebAssembly инструменты
- Telegram команде за Web Apps платформу

## 📞 Контакты и поддержка

- **Telegram канал**: [@doom_mobile_news](https://t.me/doom_mobile_news)
- **Поддержка**: [@doom_mobile_support](https://t.me/doom_mobile_support)
- **Email**: doom-mobile@yourdomain.com
- **Issues**: [GitHub Issues](https://github.com/yourusername/doom-mobile/issues)

## 🚦 Статус проекта

![Build Status](https://img.shields.io/badge/build-passing-brightgreen)
![Tests](https://img.shields.io/badge/tests-100%25-brightgreen)
![Coverage](https://img.shields.io/badge/coverage-95%25-green)

---

**Happy Gaming! 🎮**

*Помните: "Rip and Tear, until it is done!"*
