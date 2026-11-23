# iCarcas (Windows, без Python)

Готовый запуск **iCarcas** для тех, кто не ставит Python и IDE.

Скачай свои приложения из App Store (по лицензии Apple ID) и поставь на **iPhone / iPad**.  
Пароли и ключ сессии остаются только на этом компьютере.

Исходники GUI: [Darudeboy/iCarcas](https://github.com/Darudeboy/iCarcas).

## Для пользователя

### 1. Скачать

Возьми последний **Release** (ZIP) с этой страницы:  
https://github.com/Darudeboy/iCarcas-exe/releases

Распакуй куда удобно (например `C:\iCarcas`).

### 2. Драйверы Apple (один раз)

```powershell
winget install --id Apple.AppleMobileDeviceSupport -e
```

Или поставь iTunes / Apple Devices — нужен **Apple Mobile Device Support**.

### 3. Запуск

Двойной клик по **`iCarcas.exe`** (или `Запуск.bat`).

1. Подключи кабель → разблокируй устройство → **«Доверять»**
2. В углу: **iOS… → Найти устройство**, **Войти…** (Apple ID)
3. Найти ID → скачать IPA → **Установить на устройство**

Если что-то не видно: кнопка **«Впервые здесь?»** в шапке.

### Важно

- Качается только то, что уже было на **твоём** Apple ID.
- Обход региона / пиратские IPA — не поддерживаются.
- Антивирус иногда ругается на новый `.exe` — это нормально для самосборных программ; бери релизы только с этого GitHub.

## Для сборщика (разработчик)

Нужны: Windows, Python 3.12+, соседний клон [iCarcas](https://github.com/Darudeboy/iCarcas) или свежий clone скриптом.

```powershell
cd путь\к\iCarcas-exe
.\scripts\build-portable.ps1
```

Результат: `dist\iCarcas\` — это и есть содержимое ZIP для Release.

Опции:

```powershell
.\scripts\build-portable.ps1 -SourceDir ..\iCarcas
.\scripts\build-portable.ps1 -SkipTools   # если tools уже лежат в dist
```
