<div align="center">

<img src="docs/banner.png" width="100%" alt="LAN Chat">

# LAN Chat

[![Скачать Windows x64](https://img.shields.io/badge/%D0%A1%D0%BA%D0%B0%D1%87%D0%B0%D1%82%D1%8C_Windows_x64-C4B0FF?style=for-the-badge&labelColor=202335)](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest/download/Release.zip)
[![Последняя версия](https://img.shields.io/github/v/release/89089146800sami-ui/LAN_Chat?style=for-the-badge&label=Версия&color=C4B0FF&labelColor=202335)](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest)
[![Скачивания](https://img.shields.io/github/downloads/89089146800sami-ui/LAN_Chat/total?style=for-the-badge&label=Скачивания&color=C4B0FF&labelColor=202335)](https://github.com/89089146800sami-ui/LAN_Chat/releases)

[Установка](#установка) · [Возможности](#возможности) · [Как это работает](#как-это-работает) · [Сборка](#сборка-из-исходников) · [Сообщить об ошибке](https://github.com/89089146800sami-ui/LAN_Chat/issues/new)

</div>

Локальный чат на Flutter для общения и обмена файлами между устройствами в одной сети. Подходит для домашней сети и совместной работы без облачного сервера.

## Возможности

| Функция | Описание |
| --- | --- |
| **Поиск устройств** | Участники автоматически обнаруживаются через UDP broadcast. |
| **Общий чат** | Текстовые сообщения отправляются обнаруженным устройствам. |
| **Передача файлов** | Файлы передаются напрямую между участниками по локальному HTTP. |
| **Кроссплатформенность** | Поддержка Windows и Android. |
| **Без аккаунта** | Регистрация и внешний сервер не требуются. |

## Установка

### Windows

1. Скачайте [**Release.zip**](https://github.com/89089146800sami-ui/LAN_Chat/releases/latest/download/Release.zip) из последнего релиза.
2. Распакуйте весь архив в отдельную папку.
3. Запустите `lan_chat.exe`.

> [!IMPORTANT]
> Не переносите один EXE-файл. Для работы нужны папка `data/`, `flutter_windows.dll` и другие DLL из архива.

### Android

Проект поддерживает Android. В последнем релизе опубликована Windows-сборка. APK можно собрать из исходников по инструкции ниже.

## Как это работает

1. Подключите устройства к одной локальной сети Wi-Fi или Ethernet.
2. Откройте LAN Chat на каждом устройстве. Участники появятся автоматически, а их количество отобразится в верхней части окна.
3. Введите сообщение или нажмите кнопку со скрепкой, чтобы приложить файл.
4. Чтобы скачать полученный файл, нажмите на его имя в чате. На Android загрузки сохраняются в `Downloads/LAN Chat`, на Windows — в папке `LAN Chat` внутри загрузок (или документов, если папка загрузок недоступна).

## Протокол

| Транспорт / маршрут | Назначение |
| --- | --- |
| UDP `45454` | Обнаружение устройств (`lan-chat` broadcast). |
| TCP `45455` | Локальный HTTP-сервис. |
| `/messages` | Получение истории сообщений. |
| `/message` | Отправка сообщения. |
| `/upload` | Загрузка файла. |
| `/download` | Скачивание файла. |

> [!WARNING]
> Текущая версия не использует шифрование и авторизацию. Используйте приложение в доверенной локальной сети. История сообщений хранится в памяти и очищается после перезапуска.

Если устройства не видят друг друга, проверьте, доступны ли они в одной сети и разрешено ли приложению принимать UDP `45454` и TCP `45455` в брандмауэре Windows.

## Сборка из исходников

Понадобятся Flutter SDK с Dart 3.5 или новее и инструменты сборки для целевой платформы (Visual Studio с C++ для Windows, Android SDK для Android).

```bash
git clone https://github.com/89089146800sami-ui/LAN_Chat.git
cd LAN_Chat
flutter pub get
```

| Платформа | Команда |
| --- | --- |
| Windows | `flutter build windows --release` |
| Android | `flutter build apk --release` |

---

<div align="center">

[**iTransact Ltd**](https://github.com/89089146800sami-ui) · [Telegram @mangozif](https://t.me/mangozif) · Discord `itransactltd`

</div>
