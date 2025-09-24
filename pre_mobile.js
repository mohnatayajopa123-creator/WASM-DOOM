/**
 * Pre-JS код для мобильной версии DOOM
 * Выполняется перед инициализацией Emscripten Module
 */

// Полифиллы для мобильных браузеров
if (!window.requestAnimationFrame) {
    window.requestAnimationFrame = (function() {
        return window.webkitRequestAnimationFrame ||
               window.mozRequestAnimationFrame ||
               window.oRequestAnimationFrame ||
               window.msRequestAnimationFrame ||
               function(callback) {
                   window.setTimeout(callback, 1000 / 60);
               };
    })();
}

// Полифилл для performance.now()
if (!window.performance) {
    window.performance = {};
}
if (!window.performance.now) {
    window.performance.now = function() {
        return Date.now();
    };
}

// Оптимизация для мобильных устройств
(function() {
    // Определение мобильного устройства
    const isMobile = /Android|webOS|iPhone|iPad|iPod|BlackBerry|IEMobile|Opera Mini/i.test(navigator.userAgent);
    
    if (isMobile) {
        // Отключаем контекстное меню
        document.addEventListener('contextmenu', function(e) {
            e.preventDefault();
            return false;
        });
        
        // Предотвращаем масштабирование
        document.addEventListener('gesturestart', function(e) {
            e.preventDefault();
        });
        
        // Оптимизация touch событий
        document.addEventListener('touchstart', function(e) {
            if (e.target.closest('#canvas')) {
                e.preventDefault();
            }
        }, { passive: false });
        
        // Wake Lock API для предотвращения засыпания экрана
        if ('wakeLock' in navigator) {
            let wakeLock = null;
            
            async function requestWakeLock() {
                try {
                    wakeLock = await navigator.wakeLock.request('screen');
                    console.log('Wake Lock активирован');
                    
                    wakeLock.addEventListener('release', () => {
                        console.log('Wake Lock деактивирован');
                    });
                } catch (err) {
                    console.error('Wake Lock error:', err);
                }
            }
            
            document.addEventListener('visibilitychange', async () => {
                if (wakeLock !== null && document.visibilityState === 'visible') {
                    await requestWakeLock();
                }
            });
            
            requestWakeLock();
        }
    }
})();

// Настройка WebGL для мобильных
if (typeof WebGLRenderingContext !== 'undefined') {
    // Оптимизация WebGL контекста
    const originalGetContext = HTMLCanvasElement.prototype.getContext;
    HTMLCanvasElement.prototype.getContext = function(type, attributes) {
        if (type === 'webgl' || type === 'webgl2' || type === 'experimental-webgl') {
            attributes = attributes || {};
            
            // Мобильные оптимизации
            attributes.alpha = false;
            attributes.antialias = false;
            attributes.depth = true;
            attributes.stencil = false;
            attributes.powerPreference = 'low-power';
            attributes.preserveDrawingBuffer = false;
            attributes.desynchronized = true;
        }
        return originalGetContext.call(this, type, attributes);
    };
}

// Управление памятью для мобильных
if (typeof Module !== 'undefined') {
    // Оптимизация использования памяти
    Module.TOTAL_MEMORY = Module.TOTAL_MEMORY || 268435456; // 256MB
    
    // Отслеживание памяти
    if (performance && performance.memory) {
        setInterval(function() {
            const used = performance.memory.usedJSHeapSize;
            const total = performance.memory.totalJSHeapSize;
            const limit = performance.memory.jsHeapSizeLimit;
            
            // Предупреждение при использовании > 80% памяти
            if (used / limit > 0.8) {
                console.warn('High memory usage:', Math.round(used / 1048576) + 'MB');
                
                // Попытка освободить память
                if (typeof Module._free === 'function') {
                    // Вызов сборщика мусора Emscripten
                    Module._malloc(0);
                }
            }
        }, 30000); // Каждые 30 секунд
    }
}

// Обработка ошибок
window.addEventListener('error', function(e) {
    console.error('Global error:', e);
    
    // Отправка ошибок в Telegram если доступно
    if (window.Telegram && window.Telegram.WebApp) {
        try {
            window.Telegram.WebApp.sendData(JSON.stringify({
                type: 'error',
                message: e.message,
                stack: e.error ? e.error.stack : 'No stack trace'
            }));
        } catch (err) {
            console.error('Failed to send error to Telegram:', err);
        }
    }
});

// Оптимизация requestAnimationFrame для мобильных
(function() {
    let lastTime = 0;
    const targetFPS = 30; // Целевой FPS для мобильных
    const targetInterval = 1000 / targetFPS;
    
    const originalRAF = window.requestAnimationFrame;
    
    window.requestAnimationFrame = function(callback) {
        const currentTime = performance.now();
        const deltaTime = currentTime - lastTime;
        
        if (deltaTime >= targetInterval) {
            lastTime = currentTime;
            return originalRAF.call(window, callback);
        } else {
            // Пропускаем кадр для экономии батареи
            return setTimeout(function() {
                window.requestAnimationFrame(callback);
            }, targetInterval - deltaTime);
        }
    };
})();

// Предзагрузка аудио контекста для iOS
(function() {
    if (/iPad|iPhone|iPod/.test(navigator.userAgent)) {
        let audioContext = null;
        
        function initAudio() {
            if (!audioContext) {
                audioContext = new (window.AudioContext || window.webkitAudioContext)();
                
                // Создаем пустой источник для активации
                const buffer = audioContext.createBuffer(1, 1, 22050);
                const source = audioContext.createBufferSource();
                source.buffer = buffer;
                source.connect(audioContext.destination);
                source.start(0);
                
                console.log('Audio context initialized for iOS');
            }
        }
        
        document.addEventListener('touchstart', initAudio, { once: true });
        document.addEventListener('click', initAudio, { once: true });
    }
})();

console.log('Mobile optimizations loaded');
