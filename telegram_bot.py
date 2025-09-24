#!/usr/bin/env python3
"""
Telegram Bot для запуска DOOM Mobile в Telegram Web App
"""

import os
import json
import logging
from typing import Optional
from telegram import (
    Update, 
    InlineKeyboardButton, 
    InlineKeyboardMarkup,
    WebAppInfo,
    MenuButton,
    MenuButtonWebApp
)
from telegram.ext import (
    Application,
    CommandHandler,
    CallbackQueryHandler,
    MessageHandler,
    ContextTypes,
    filters
)
from telegram.constants import ParseMode

# Настройка логирования
logging.basicConfig(
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
    level=logging.INFO
)
logger = logging.getLogger(__name__)

# Конфигурация
BOT_TOKEN = os.environ.get('BOT_TOKEN', 'YOUR_BOT_TOKEN_HERE')
WEBAPP_URL = os.environ.get('WEBAPP_URL', 'https://yourdomain.com/doom/')
ADMIN_IDS = [int(id) for id in os.environ.get('ADMIN_IDS', '').split(',') if id]

# База данных пользователей (в продакшене использовать реальную БД)
user_data = {}

class DoomBot:
    """Основной класс бота"""
    
    def __init__(self):
        self.app = None
        
    async def start(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Обработчик команды /start"""
        user_id = update.effective_user.id
        user_name = update.effective_user.first_name
        
        # Сохраняем пользователя
        if user_id not in user_data:
            user_data[user_id] = {
                'name': user_name,
                'games_played': 0,
                'high_score': 0,
                'achievements': []
            }
        
        # Создаем кнопку для запуска Web App
        keyboard = [
            [InlineKeyboardButton(
                text="🎮 Play DOOM", 
                web_app=WebAppInfo(url=WEBAPP_URL)
            )],
            [
                InlineKeyboardButton("📊 Stats", callback_data='stats'),
                InlineKeyboardButton("🏆 Leaderboard", callback_data='leaderboard')
            ],
            [
                InlineKeyboardButton("ℹ️ Help", callback_data='help'),
                InlineKeyboardButton("⚙️ Settings", callback_data='settings')
            ]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        welcome_text = f"""
🔥 **Welcome to DOOM Mobile, {user_name}!** 🔥

The classic game is now available right in Telegram!

🎮 **Features:**
• Full touch control support
• Optimized for mobile devices
• Cloud save support
• Achievements and leaderboards
• Play anywhere, anytime!

👇 **Click "Play DOOM" to start playing!**
        """
        
        await update.message.reply_text(
            welcome_text,
            reply_markup=reply_markup,
            parse_mode=ParseMode.MARKDOWN
        )
        
        # Устанавливаем кнопку меню
        await context.bot.set_chat_menu_button(
            chat_id=user_id,
            menu_button=MenuButtonWebApp(
                text="🎮 DOOM",
                web_app=WebAppInfo(url=WEBAPP_URL)
            )
        )
        
        logger.info(f"User {user_name} ({user_id}) started the bot")
    
    async def stats(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Показать статистику пользователя"""
        query = update.callback_query
        await query.answer()
        
        user_id = query.from_user.id
        data = user_data.get(user_id, {})
        
        stats_text = f"""
📊 **Your Statistics**

🎮 Games Played: {data.get('games_played', 0)}
🏆 High Score: {data.get('high_score', 0)}
🎯 Achievements: {len(data.get('achievements', []))}/50

📈 **Progress:**
Level Record: E1M{data.get('max_level', 1)}
Kills: {data.get('total_kills', 0)}
Deaths: {data.get('total_deaths', 0)}
Play Time: {data.get('play_time', 0)} hours
        """
        
        keyboard = [[InlineKeyboardButton("🔙 Back", callback_data='back_to_menu')]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            stats_text,
            reply_markup=reply_markup,
            parse_mode=ParseMode.MARKDOWN
        )
    
    async def leaderboard(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Показать таблицу лидеров"""
        query = update.callback_query
        await query.answer()
        
        # Сортируем пользователей по очкам
        sorted_users = sorted(
            user_data.items(), 
            key=lambda x: x[1].get('high_score', 0), 
            reverse=True
        )[:10]
        
        leaderboard_text = "🏆 **TOP 10 PLAYERS**\n\n"
        
        medals = ["🥇", "🥈", "🥉"]
        for i, (user_id, data) in enumerate(sorted_users):
            medal = medals[i] if i < 3 else f"{i+1}."
            name = data.get('name', 'Unknown')[:15]
            score = data.get('high_score', 0)
            leaderboard_text += f"{medal} {name}: **{score}** pts\n"
        
        keyboard = [[InlineKeyboardButton("🔙 Back", callback_data='back_to_menu')]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            leaderboard_text,
            reply_markup=reply_markup,
            parse_mode=ParseMode.MARKDOWN
        )
    
    async def help(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Показать справку"""
        query = update.callback_query
        await query.answer()
        
        help_text = """
ℹ️ **How to Play DOOM Mobile**

**🎮 Controls:**
• **Move**: Use left joystick
• **Look**: Swipe on right side
• **Fire**: Red button
• **Use**: Green button  
• **Switch Weapon**: Blue button
• **Run**: Yellow button

**💡 Tips:**
• Play in landscape mode for better experience
• Use headphones for better sound
• Save your game progress regularly
• Collect all weapons and power-ups

**⚡ Commands:**
/start - Start the bot
/play - Launch the game
/stats - View your statistics
/achievements - View achievements
/settings - Game settings
/feedback - Send feedback

**🔧 Troubleshooting:**
• If game doesn't load, refresh the page
• Clear cache if experiencing issues
• Make sure you have stable internet

**Support:** @doom_mobile_support
        """
        
        keyboard = [[InlineKeyboardButton("🔙 Back", callback_data='back_to_menu')]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            help_text,
            reply_markup=reply_markup,
            parse_mode=ParseMode.MARKDOWN
        )
    
    async def settings(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Настройки игры"""
        query = update.callback_query
        await query.answer()
        
        user_id = query.from_user.id
        data = user_data.get(user_id, {})
        
        keyboard = [
            [
                InlineKeyboardButton(
                    f"🔊 Sound: {'ON' if data.get('sound', True) else 'OFF'}", 
                    callback_data='toggle_sound'
                )
            ],
            [
                InlineKeyboardButton(
                    f"📳 Vibration: {'ON' if data.get('vibration', True) else 'OFF'}", 
                    callback_data='toggle_vibration'
                )
            ],
            [
                InlineKeyboardButton(
                    f"🎯 Sensitivity: {data.get('sensitivity', 'Medium')}", 
                    callback_data='change_sensitivity'
                )
            ],
            [
                InlineKeyboardButton(
                    f"💾 Auto-save: {'ON' if data.get('autosave', True) else 'OFF'}", 
                    callback_data='toggle_autosave'
                )
            ],
            [InlineKeyboardButton("🔙 Back", callback_data='back_to_menu')]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        settings_text = """
⚙️ **Game Settings**

Configure your DOOM Mobile experience:
        """
        
        await query.edit_message_text(
            settings_text,
            reply_markup=reply_markup,
            parse_mode=ParseMode.MARKDOWN
        )
    
    async def back_to_menu(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Вернуться в главное меню"""
        query = update.callback_query
        await query.answer()
        
        # Повторно показываем главное меню
        keyboard = [
            [InlineKeyboardButton(
                text="🎮 Play DOOM", 
                web_app=WebAppInfo(url=WEBAPP_URL)
            )],
            [
                InlineKeyboardButton("📊 Stats", callback_data='stats'),
                InlineKeyboardButton("🏆 Leaderboard", callback_data='leaderboard')
            ],
            [
                InlineKeyboardButton("ℹ️ Help", callback_data='help'),
                InlineKeyboardButton("⚙️ Settings", callback_data='settings')
            ]
        ]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await query.edit_message_text(
            "🔥 **DOOM Mobile** 🔥\n\nSelect an option:",
            reply_markup=reply_markup,
            parse_mode=ParseMode.MARKDOWN
        )
    
    async def play(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Быстрый запуск игры"""
        keyboard = [[InlineKeyboardButton(
            text="🎮 Launch DOOM", 
            web_app=WebAppInfo(url=WEBAPP_URL)
        )]]
        reply_markup = InlineKeyboardMarkup(keyboard)
        
        await update.message.reply_text(
            "🎮 Click the button below to launch DOOM:",
            reply_markup=reply_markup
        )
    
    async def web_app_data(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Обработка данных от Web App"""
        data = json.loads(update.message.web_app_data.data)
        user_id = update.effective_user.id
        
        logger.info(f"Received Web App data from {user_id}: {data}")
        
        # Обновляем статистику пользователя
        if user_id in user_data:
            if data.get('type') == 'game_over':
                user_data[user_id]['games_played'] += 1
                score = data.get('score', 0)
                if score > user_data[user_id].get('high_score', 0):
                    user_data[user_id]['high_score'] = score
                    await update.message.reply_text(
                        f"🎉 New High Score: {score}! 🎉",
                        parse_mode=ParseMode.MARKDOWN
                    )
            
            elif data.get('type') == 'achievement':
                achievement = data.get('achievement')
                if achievement and achievement not in user_data[user_id].get('achievements', []):
                    user_data[user_id].setdefault('achievements', []).append(achievement)
                    await update.message.reply_text(
                        f"🏆 Achievement Unlocked: {achievement}!",
                        parse_mode=ParseMode.MARKDOWN
                    )
        
        # Отправляем подтверждение
        await update.message.reply_text("✅ Game data saved!")
    
    async def admin_broadcast(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Админская команда для рассылки"""
        if update.effective_user.id not in ADMIN_IDS:
            return
        
        if not context.args:
            await update.message.reply_text("Usage: /broadcast <message>")
            return
        
        message = ' '.join(context.args)
        sent = 0
        failed = 0
        
        for user_id in user_data:
            try:
                await context.bot.send_message(
                    chat_id=user_id,
                    text=f"📢 **Announcement**\n\n{message}",
                    parse_mode=ParseMode.MARKDOWN
                )
                sent += 1
            except Exception as e:
                logger.error(f"Failed to send to {user_id}: {e}")
                failed += 1
        
        await update.message.reply_text(
            f"Broadcast complete!\nSent: {sent}\nFailed: {failed}"
        )
    
    async def admin_stats(self, update: Update, context: ContextTypes.DEFAULT_TYPE):
        """Админская статистика"""
        if update.effective_user.id not in ADMIN_IDS:
            return
        
        total_users = len(user_data)
        total_games = sum(u.get('games_played', 0) for u in user_data.values())
        avg_score = sum(u.get('high_score', 0) for u in user_data.values()) / max(total_users, 1)
        
        stats_text = f"""
📊 **Admin Statistics**

👥 Total Users: {total_users}
🎮 Total Games: {total_games}
📈 Average High Score: {avg_score:.0f}
🏆 Total Achievements: {sum(len(u.get('achievements', [])) for u in user_data.values())}

Server Status: ✅ Online
WebApp URL: {WEBAPP_URL}
        """
        
        await update.message.reply_text(stats_text, parse_mode=ParseMode.MARKDOWN)
    
    def run(self):
        """Запуск бота"""
        # Создаем приложение
        self.app = Application.builder().token(BOT_TOKEN).build()
        
        # Регистрируем обработчики команд
        self.app.add_handler(CommandHandler("start", self.start))
        self.app.add_handler(CommandHandler("play", self.play))
        self.app.add_handler(CommandHandler("broadcast", self.admin_broadcast))
        self.app.add_handler(CommandHandler("admin_stats", self.admin_stats))
        
        # Регистрируем обработчики кнопок
        self.app.add_handler(CallbackQueryHandler(self.stats, pattern='^stats$'))
        self.app.add_handler(CallbackQueryHandler(self.leaderboard, pattern='^leaderboard$'))
        self.app.add_handler(CallbackQueryHandler(self.help, pattern='^help$'))
        self.app.add_handler(CallbackQueryHandler(self.settings, pattern='^settings$'))
        self.app.add_handler(CallbackQueryHandler(self.back_to_menu, pattern='^back_to_menu$'))
        
        # Обработчик данных от Web App
        self.app.add_handler(MessageHandler(filters.StatusUpdate.WEB_APP_DATA, self.web_app_data))
        
        # Запуск
        logger.info("Starting DOOM Bot...")
        self.app.run_polling()


if __name__ == '__main__':
    bot = DoomBot()
    bot.run()
