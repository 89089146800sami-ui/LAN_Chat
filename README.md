# LAN Chat

Flutter-проект для чата и обмена файлами между устройствами в одной локальной сети.

[![Скачать LAN_Chat](https://img.shields.io/badge/Скачать_для_Windows_x64-79E3CC?style=for-the-badge&labelColor=14242D)](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest)
[![Последняя версия](https://img.shields.io/github/v/release/89089146800sami-ui/Marea?style=for-the-badge&label=Версия&color=79E3CC&labelColor=14242D)](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest)

## Возможности

- автоматическое обнаружение устройств через UDP broadcast;
- обмен текстовыми сообщениями без облачного сервера;
- передача файлов напрямую по LAN;
- Android и Windows версии;
- сохранение загрузок в `Downloads/LAN Chat` на Android;
- работа без регистрации и внешнего сервера.

Запускаемый файл — `lan_chat.exe`. Нельзя переносить только `.exe`: рядом нужны `data/`, `flutter_windows.dll` и остальные DLL.

## Протокол

- UDP `45454`: обнаружение устройств (`lan-chat` packets).
- TCP `45455`: локальный HTTP-сервис.
- `/messages`: получение истории сообщений;
- `/message`: текстовое сообщение;
- `/upload`: загрузка файла;
- `/download`: скачивание файла.
- Файлы передаются бинарным HTTP-потоком, без облачного хранилища.

## Notes

## Ограничения

- все устройства должны находиться в одной доступной друг другу сети;
- Windows Firewall должен разрешить входящие подключения для приложения или TCP-порта `45455`;
- текущая версия не использует шифрование и авторизацию;
- история сообщений хранится в памяти и очищается после перезапуска.

This is a solid MVP: the next production steps would be encrypted transport/authentication, persistent message history, resumable uploads, progress indicators, and a proper peer-specific conversation model.
