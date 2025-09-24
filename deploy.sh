#!/bin/bash

# ============================================
# DOOM Mobile - Automated Deployment Script
# ============================================

set -e  # Exit on error

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Функция для вывода с цветом
print_color() {
    color=$1
    shift
    echo -e "${color}$@${NC}"
}

# Баннер
print_banner() {
    print_color "$RED" "
    ╔══════════════════════════════════════╗
    ║      DOOM MOBILE DEPLOYMENT          ║
    ║      Telegram Web App Edition        ║
    ╚══════════════════════════════════════╝
    "
}

# Проверка зависимостей
check_dependencies() {
    print_color "$BLUE" "\n📋 Checking dependencies..."
    
    dependencies=("docker" "docker-compose" "git" "openssl")
    missing_deps=()
    
    for dep in "${dependencies[@]}"; do
        if ! command -v $dep &> /dev/null; then
            missing_deps+=($dep)
            print_color "$RED" "  ❌ $dep not found"
        else
            print_color "$GREEN" "  ✅ $dep installed"
        fi
    done
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        print_color "$RED" "\n❌ Missing dependencies: ${missing_deps[*]}"
        print_color "$YELLOW" "Please install missing dependencies and try again."
        exit 1
    fi
}

# Настройка окружения
setup_environment() {
    print_color "$BLUE" "\n⚙️  Setting up environment..."
    
    # Проверка .env файла
    if [ ! -f .env ]; then
        if [ -f .env.example ]; then
            cp .env.example .env
            print_color "$YELLOW" "  📝 Created .env from .env.example"
            print_color "$YELLOW" "  ⚠️  Please edit .env file with your configuration!"
            
            # Интерактивная настройка
            read -p "Do you want to configure now? (y/n): " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                configure_env
            else
                print_color "$RED" "Please configure .env file manually and run again."
                exit 1
            fi
        else
            print_color "$RED" "  ❌ No .env or .env.example file found!"
            exit 1
        fi
    else
        print_color "$GREEN" "  ✅ .env file exists"
    fi
    
    # Загрузка переменных окружения
    source .env
}

# Интерактивная конфигурация
configure_env() {
    print_color "$BLUE" "\n🔧 Configuration Setup"
    
    # Bot Token
    read -p "Enter Telegram Bot Token: " bot_token
    sed -i "s/BOT_TOKEN=.*/BOT_TOKEN=$bot_token/" .env
    
    # Domain
    read -p "Enter your domain (e.g., doom.example.com): " domain
    sed -i "s/DOMAIN=.*/DOMAIN=$domain/" .env
    sed -i "s|WEBAPP_URL=.*|WEBAPP_URL=https://$domain|" .env
    
    # Admin ID
    read -p "Enter your Telegram User ID (admin): " admin_id
    sed -i "s/ADMIN_IDS=.*/ADMIN_IDS=$admin_id/" .env
    
    # Email for SSL
    read -p "Enter email for SSL certificate: " ssl_email
    sed -i "s/SSL_EMAIL=.*/SSL_EMAIL=$ssl_email/" .env
    
    # Generate secret key
    secret_key=$(openssl rand -hex 32)
    sed -i "s/SECRET_KEY=.*/SECRET_KEY=$secret_key/" .env
    
    print_color "$GREEN" "  ✅ Configuration saved to .env"
}

# Проверка файлов игры
check_game_files() {
    print_color "$BLUE" "\n📁 Checking game files..."
    
    if [ ! -f "DOOM1.WAD" ]; then
        print_color "$YELLOW" "  ⚠️  DOOM1.WAD not found!"
        print_color "$YELLOW" "  Attempting to download shareware version..."
        
        # Скачивание shareware версии
        wget -q https://distro.ibiblio.org/slitaz/sources/packages/d/doom1.wad -O DOOM1.WAD
        
        if [ -f "DOOM1.WAD" ]; then
            print_color "$GREEN" "  ✅ DOOM1.WAD downloaded successfully"
        else
            print_color "$RED" "  ❌ Failed to download DOOM1.WAD"
            print_color "$YELLOW" "  Please provide DOOM1.WAD file manually"
            exit 1
        fi
    else
        print_color "$GREEN" "  ✅ DOOM1.WAD found"
    fi
}

# Настройка SSL
setup_ssl() {
    print_color "$BLUE" "\n🔒 Setting up SSL..."
    
    source .env
    
    if [ -z "$DOMAIN" ]; then
        print_color "$RED" "  ❌ DOMAIN not set in .env"
        exit 1
    fi
    
    # Создание директории для SSL
    mkdir -p ssl
    
    # Проверка существования сертификата
    if [ ! -f "ssl/live/$DOMAIN/fullchain.pem" ]; then
        print_color "$YELLOW" "  📝 SSL certificate not found, will be created on first run"
        print_color "$YELLOW" "  Make sure ports 80 and 443 are open"
    else
        print_color "$GREEN" "  ✅ SSL certificate exists"
    fi
}

# Сборка Docker образов
build_docker() {
    print_color "$BLUE" "\n🐳 Building Docker images..."
    
    # Проверка Docker daemon
    if ! docker info &> /dev/null; then
        print_color "$RED" "  ❌ Docker daemon is not running"
        exit 1
    fi
    
    # Сборка образов
    docker-compose build --no-cache
    
    if [ $? -eq 0 ]; then
        print_color "$GREEN" "  ✅ Docker images built successfully"
    else
        print_color "$RED" "  ❌ Docker build failed"
        exit 1
    fi
}

# Запуск сервисов
start_services() {
    print_color "$BLUE" "\n🚀 Starting services..."
    
    # Остановка старых контейнеров если есть
    docker-compose down 2>/dev/null || true
    
    # Запуск новых контейнеров
    docker-compose up -d
    
    if [ $? -eq 0 ]; then
        print_color "$GREEN" "  ✅ Services started successfully"
        
        # Ждем запуска
        print_color "$YELLOW" "  ⏳ Waiting for services to be ready..."
        sleep 10
        
        # Проверка статуса
        check_services_status
    else
        print_color "$RED" "  ❌ Failed to start services"
        exit 1
    fi
}

# Проверка статуса сервисов
check_services_status() {
    print_color "$BLUE" "\n📊 Checking services status..."
    
    services=("doom-mobile-app" "doom-redis" "doom-monitoring")
    all_running=true
    
    for service in "${services[@]}"; do
        if docker ps | grep -q $service; then
            print_color "$GREEN" "  ✅ $service is running"
        else
            print_color "$RED" "  ❌ $service is not running"
            all_running=false
        fi
    done
    
    if [ "$all_running" = true ]; then
        print_color "$GREEN" "\n✅ All services are running!"
    else
        print_color "$RED" "\n❌ Some services failed to start"
        print_color "$YELLOW" "Check logs with: docker-compose logs"
    fi
}

# Настройка Telegram Webhook
setup_webhook() {
    print_color "$BLUE" "\n🔗 Setting up Telegram webhook..."
    
    source .env
    
    if [ -z "$BOT_TOKEN" ] || [ -z "$WEBAPP_URL" ]; then
        print_color "$YELLOW" "  ⚠️  Bot token or webapp URL not configured"
        return
    fi
    
    webhook_url="${WEBAPP_URL}/webhook"
    
    # Установка webhook
    response=$(curl -s "https://api.telegram.org/bot${BOT_TOKEN}/setWebhook?url=${webhook_url}")
    
    if echo "$response" | grep -q '"ok":true'; then
        print_color "$GREEN" "  ✅ Webhook set successfully"
    else
        print_color "$YELLOW" "  ⚠️  Failed to set webhook: $response"
    fi
}

# Финальная информация
show_info() {
    source .env
    
    print_color "$GREEN" "\n
    ╔══════════════════════════════════════════════╗
    ║         DEPLOYMENT COMPLETED!                ║
    ╚══════════════════════════════════════════════╝
    "
    
    print_color "$BLUE" "📌 Access URLs:"
    print_color "$NC" "  Web App:    https://$DOMAIN"
    print_color "$NC" "  Monitoring: http://$DOMAIN:3000"
    print_color "$NC" "  Bot:        https://t.me/$(echo $BOT_TOKEN | cut -d: -f1)"
    
    print_color "$BLUE" "\n📝 Useful commands:"
    print_color "$NC" "  View logs:        docker-compose logs -f"
    print_color "$NC" "  Stop services:    docker-compose down"
    print_color "$NC" "  Restart services: docker-compose restart"
    print_color "$NC" "  Update:          git pull && ./deploy.sh"
    
    print_color "$BLUE" "\n🎮 Next steps:"
    print_color "$NC" "  1. Open your Telegram bot"
    print_color "$NC" "  2. Send /start command"
    print_color "$NC" "  3. Click 'Play DOOM' button"
    print_color "$NC" "  4. Enjoy the game!"
    
    print_color "$YELLOW" "\n⚠️  Important:"
    print_color "$NC" "  - Make sure ports 80 and 443 are open"
    print_color "$NC" "  - DNS should point to this server"
    print_color "$NC" "  - Check logs if something doesn't work"
    
    print_color "$GREEN" "\n🎉 Happy gaming! Rip and Tear! 🎉"
}

# Функция очистки
cleanup() {
    print_color "$YELLOW" "\n🧹 Cleaning up..."
    docker-compose down
    rm -f .env.tmp
}

# Обработка прерывания
trap cleanup EXIT INT TERM

# Главная функция
main() {
    print_banner
    check_dependencies
    setup_environment
    check_game_files
    setup_ssl
    build_docker
    start_services
    setup_webhook
    show_info
}

# Обработка аргументов
case "${1:-}" in
    --clean)
        print_color "$YELLOW" "Cleaning deployment..."
        docker-compose down -v
        rm -rf ssl/ logs/ data/
        print_color "$GREEN" "Cleanup completed"
        ;;
    --update)
        print_color "$YELLOW" "Updating deployment..."
        git pull
        docker-compose build
        docker-compose up -d
        print_color "$GREEN" "Update completed"
        ;;
    --status)
        check_services_status
        ;;
    --help)
        print_color "$BLUE" "Usage: ./deploy.sh [OPTION]"
        print_color "$NC" "  --clean   Clean deployment"
        print_color "$NC" "  --update  Update and restart"
        print_color "$NC" "  --status  Check services status"
        print_color "$NC" "  --help    Show this help"
        ;;
    *)
        main
        ;;
esac
