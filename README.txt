СОСТАВ ПАКЕТА 
-- курс "Создаём ботов с помощью Алисы"

======================================================


УСТАНОВКА
  install.sh        
-- Termux/Linux: 
ставит python, git, zip; 
проверяет файлы
  install_win.bat   

-- Windows: проверяет Python, при отсутствии открывает python.org



ЗАПУСК И ОСТАНОВКА
  
Termux/Linux:  sh start.sh / sh stop.sh
  
Windows:       start_win.bat / stop_win.bat (запуск/остановка двойным кликом)



ТУННЕЛЬ (только Termux/Linux -- на Windows cloudflared не работает)
  tunnel.sh         
-- запустить туннель trycloudflare.com
  untunnel.sh       
-- остановить туннель
  Адрес сохраняется в tunnel.url



УПРАВЛЕНИЕ КОДОМ
  snapshot.sh       
-- снимок кода в zip (без секретов: state.json и др.)
  dump_code.sh      
-- слить весь код в один txt



УРОКИ
  l16 уроков
  Прогресс хранится в браузере (кнопка "Урок пройден").



СЕРВЕР
  courseweb.py      -- веб-интерфейс курса, localhost:8910
  static/           
-- стили, скрипты, мок-картинки уроков
  start.sh/stop.sh  
-- запуск/остановка (Termux/Linux)



СТАЛЬНЫЕ ПРАВИЛА
  
1. Не храни ключи в коде.
  
2. Ссылку туннеля не публикуй 
-- это дверь в твой компьютер.
  
3. После работы закрывай туннель: sh untunnel.sh
  
4. Перед изменением курса 
-- sh codeshot.sh: git-тег + txt-снимок



БЫСТРЫЙ СТАРТ (Termux)
  
1. cd в папку курса
  
2. sh install.sh
  
3. sh start.sh
  
4. Открой http://127.0.0.1:8910



БЫСТРЫЙ СТАРТ (Windows)
  
1. Распакуй папку курса
  
2. install_win.bat
  
3. start_win.bat -- откроется браузер


---------------------------------------------------------------

© 2026 l3espalov. Все права защищены.
Лицензия: LICENSE.txt · 
Целостность: MANIFEST.txt · Паспорт: PASSPORT_COURSE.pdf



ПРОДАЖА
  Коммерческая редакция лицензии -- LICENSE_SALE.txt (версия 2.0).
  
Бесплатное распространение -- по LICENSE.txt 1.1.
