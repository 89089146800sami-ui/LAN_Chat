# LAN Chat

Flutter-проект для чата и обмена файлами между устройствами в одной локальной сети.

[![Скачать LAN_Chat](https://img.shields.io/badge/Скачать_для_Windows_x64-79E3CC?style=for-the-badge&labelColor=14242D)](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest)
[![Последняя версия](https://img.shields.io/github/v/release/89089146800sami-ui/Marea?style=for-the-badge&label=Версия&color=79E3CC&labelColor=14242D)](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest)


[![Скачать Marea для Windows x64](https://img.shields.io/badge/Скачать_для_Windows_x64-79E3CC?style=for-the-badge&labelColor=14242D)](https://github.com/89089146800sami-ui/Marea/releases/latest)
[![Последняя версия](https://img.shields.io/github/v/release/89089146800sami-ui/Marea?style=for-the-badge&label=Версия&color=79E3CC&labelColor=14242D)](https://github.com/89089146800sami-ui/Marea/releases/latest)

## Возможности

- автоматическое обнаружение устройств через UDP broadcast;
- обмен текстовыми сообщениями без облачного сервера;
- передача файлов напрямую по LAN;
- Android и Windows версии;
- сохранение загрузок в `Downloads/LAN Chat` на Android;
- работа без регистрации и внешнего сервера.

## Требования

- Flutter stable 3.47.2 или новее;
- Dart 3.13.2 или новее;
- для Windows — Visual Studio с workload `Desktop development with C++`;
- для Android — Android SDK и подключённое устройство или эмулятор.

## Запуск

```powershell
flutter pub get
flutter run
```

Устройства должны быть подключены к одной Wi-Fi/LAN сети. Гостевые сети и изоляция клиентов могут блокировать обнаружение.

## Run

```bash
flutter pub get
flutter run
```

Run the app on two or more phones/computers connected to the same Wi‑Fi/LAN. Devices are discovered automatically via UDP broadcast. Messages and selected files are sent directly between devices; no cloud server is used.

## Android-сборка

Connect an Android phone with USB debugging enabled, then run:

```bash
flutter devices
flutter run -d <android-device-id>
```

To build an installable APK:

```bash
flutter build apk --release
```

APK создаётся здесь:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Для установки на телефон:

```powershell
flutter install
```

## Windows-сборка

```powershell
flutter build windows --release
```

Копировать на другой компьютер нужно всю папку:

```text
build/windows/x64/runner/Release/
```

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
