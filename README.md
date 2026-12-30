# dopamine-autosign

Автоматичне завантаження, підпис та фоновий автоперепідпис **Dopamine 3.x** (та будь-яких інших `.ipa`) на **iPhone** з **безкоштовним Apple ID** прямо з **CachyOS / Arch Linux**.

Побудовано поверх відкритого нативного рушія [Splice](https://github.com/franklintra/splice) (`Dadoum/Sideloader` fork) та `systemd` user-таймера — без macOS, без Docker і без платного сертифіката розробника.

---

## Швидке встановлення (CachyOS / Arch Linux)

Відкрий термінал (`fish`, `zsh` або `bash`) і виконай одну команду:

```bash
curl -fsSL https://raw.githubusercontent.com/es1xx/dopamine-autosign/main/install.sh | bash
```

Що зробить інсталятор:
1. Встановить системні пакети (`usbmuxd`, `libimobiledevice`, `libplist`, `openssl`, `curl`, `jq`, `libnotify`).
2. Завантажить нативний бінарник `splice` у `~/.local/bin/splice`.
3. Встановить утиліту `dopamine-autosign` у `~/.local/bin/dopamine-autosign` і додасть `~/.local/bin` у `PATH` (включно з `fish`).
4. Створить `systemd` user-таймер, який перевірятиме підпис кожні **4 години** (і автоматично перепідписуватиме, коли лишається менше **72 годин** із 7 днів).

---

## Перший запуск (налаштування на iPhone 8 / iOS 16.7.16)

1. Підключи iPhone кабелем USB до ноутбука та **розблокуй екран**.
2. Запусти майстер налаштування:
   ```bash
   dopamine-autosign setup
   ```
3. Підтверди **«Довіряти» (Trust)** на екрані iPhone.
4. Введи свій безкоштовний **Apple ID**, **звичайний пароль** (не app-specific) і **код 2FA**.
   > Твої дані Apple ID йдуть виключно напряму на сервери Apple через відкритий `splice`.
5. Скрипт сам завантажить останній `Dopamine.ipa` з [opa334/Dopamine](https://github.com/opa334/Dopamine/releases), підпише його, встановить на iPhone і запустить фоновий автотаймер.

### Що зробити 1 раз на iPhone після встановлення:
1. **Налаштування → Загальні → VPN і керування пристроєм** → натисни на свій Apple ID → **Довіряти**.
2. **Налаштування → Приватність і безпека → Режим розробника** → увімкни (телефон попросить 1 перезавантаження).

> **Важливо при переході з palera1n на Dopamine 3.0:**
> Не запускай Dopamine поверх активного palera1n! Спочатку чисто прибери palera1n (`palera1n --force-revert` і перезавантаж iPhone у звичайний режим), а вже потім відкрий Dopamine і натисни **Jailbreak**. Бонус Dopamine 3.0 на iPhone 8 — знову можна користуватись Touch ID та код-паролем.

---

## Миттєвий автоперепідпис при підключенні кабелю USB (рекомендовано)

Щоб не чекати чергового спрацювання таймера — можна додати `udev`-правило. Тоді щоразу, коли ти підключиш iPhone кабелем (наприклад, на зарядку від ноута), через 8 секунд скрипт сам перевірить підпис і оновить його, якщо лишилось `< 3 днів`:

```bash
dopamine-autosign enable-usb-hook
```

---

## Усі команди

| Команда | Що робить |
|---|---|
| `dopamine-autosign setup` | Повне перше налаштування (пара + Apple ID + Dopamine 3.x + автотаймер) |
| `dopamine-autosign status` | Показати підключений iPhone, залишок днів підпису і статус таймера |
| `dopamine-autosign refresh` | Перепідписати додатки, якщо лишилось менше 72 год |
| `dopamine-autosign refresh --force` | Примусово перепідписати прямо зараз (скинути лічильник на 7 днів) |
| `dopamine-autosign update` | Завантажити найновішу версію `Dopamine.ipa` з GitHub і встановити |
| `dopamine-autosign install app.ipa` | Підписати й встановити будь-який інший `.ipa` (ліміт безкоштовного Apple ID — до 3 додатків) |
| `dopamine-autosign enable-usb-hook` | Увімкнути автотригер по підключенню iPhone кабелем USB |
| `dopamine-autosign anisette https://new.ani.sidestore.io` | Перемкнутись на віддалений Anisette-сервер (якщо локальний видає помилку входу) |
| `dopamine-autosign login` | Перелогінитись у Apple ID |
| `dopamine-autosign logs` | Подивитись логи останніх перепідписів |
| `dopamine-autosign uninstall` | Повністю видалити скрипт, таймер і udev-правило |

---

## Типові проблеми

- **Помилка входу в Apple ID / Anisette:** перемкнись на публічний Anisette-сервер SideStore (він не отримує твій логін/пароль):
  ```bash
  dopamine-autosign anisette https://new.ani.sidestore.io
  dopamine-autosign login
  ```
- **iPhone не визначається по USB:** перевір `sudo systemctl start usbmuxd` та перепідключи кабель (розблокуй екран і натисни «Довіряти»).
- **Скрипт не знайдено після встановлення:** відкрий нову вкладку термінала або запусти `~/.local/bin/dopamine-autosign setup`.

## Ліцензія

MIT
