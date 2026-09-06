# Whitelist Bypass — Мобильный VPN для обхода «белых списков»

<p align="center">
  <img src="https://img.shields.io/badge/Protocol-VLESS%20%2B%20REALITY%20%2B%20Vision-blue.svg" alt="Protocol">
  <img src="https://img.shields.io/badge/Transport-TCP%2F443-green.svg" alt="Transport">
  <img src="https://img.shields.io/badge/Xray--core-v26%2B-orange.svg" alt="Xray">
  <img src="https://img.shields.io/badge/OS-Ubuntu%2022.04%20%2F%2024.04%20LTS-purple.svg" alt="OS">
  <img src="https://img.shields.io/badge/License-MIT-brightgreen.svg" alt="License">
</p>

Двухзвенная система туннелирования интернет-трафика, специально спроектированная для стабильной работы мобильного интернета в условиях **режима «белых списков» (allowlist)** операторов сотовой связи в РФ (при чрезвычайных ситуациях, учениях РКН или ограничениях по вышкам/регионам).

---

## 💡 В чем проблема и как это работает?

В режиме «белых списков» мобильные операторы блокируют любой прямой доступ к внешнему интернету, зарубежным IP-адресам, а также стандартным VPN-протоколам (WireGuard, OpenVPN, Shadowsocks, Hysteria 2, TUIC и прямым соединениям VLESS за пределы РФ).

Разрешается только трафик на утвержденный список доверенных российских сервисов (Яндекс, Госуслуги, VK и др.) по протоколу **TCP на порт 443** с проверкой доменного имени (SNI) через системы DPI/ТСПУ.

### Архитектура решения (Xray Reverse Proxy)

```mermaid
flowchart LR
    subgraph MobileDevice["📱 Мобильный клиент"]
        Client["VLESS Client\n(Streisand / v2rayNG / Hiddify)\nSNI: ya.ru | Port: 443"]
    end

    subgraph Russia["🇷🇺 Российский сегмент (Relay / Portal)"]
        Relay["Yandex Cloud / VK Cloud VPS\nIP: Российский из белого списка\nXray Service (TCP/443, Portal)\nВходящий: VLESS Reality (ya.ru)\nПринимает клиентов и Reverse Bridge"]
    end

    subgraph Foreign["🌍 Зарубежный сегмент (Exit / Bridge)"]
        Exit["Зарубежный VPS (Польша / Нидерланды / др.)\nXray Service (Reverse Bridge)\nПорт 443: СВОБОДЕН (не слушает порты)\nИсходящий: Direct Freedom"]
    end

    subgraph Internet["🌐 Свободный Интернет"]
        Web["Любые сайты, мессенджеры,\nYouTube, сервисы и приложения"]
    end

    Client -->|"1. TLS Handshake под видом ya.ru (TCP/443)"| Relay
    Exit -->|"2. Постоянный Reverse Bridge туннель в РФ (REALITY ya.ru)"| Relay
    Relay -.->|"3. Проброс клиентского трафика в обратный туннель"| Exit
    Exit -->|"4. Прямой доступ без цензуры"| Web
```

1. **Первый хоп (Мобильный телефон -> РФ Релей)**: Соединение идет на российский сервер (например, в Yandex Cloud) по **TCP/443**. Для DPI/ТСПУ операторов сотовой связи трафик выглядит как легитимный HTTPS-запрос браузера Chrome к `ya.ru`.
2. **Reverse Tunnel (Зарубежный VPS -> РФ Релей)**: Зарубежная нода сама устанавливает и поддерживает постоянный защищенный туннель VLESS REALITY *внутрь России* к релею. Так как соединение инициируется из Европы в РФ, оно **не подвержено блокировкам исходящего трафика ТСПУ**.
3. **Обратное проксирование (Portal -> Bridge)**: Российский релей (Portal) перенаправляет поток мобильного клиента в активный обратный туннель зарубежной ноды (Bridge).
4. **Выход в интернет (Зарубежный VPS -> Мир)**: Трафик выходит в открытый интернет с IP-адреса зарубежного VPS без ограничений. Порт TCP/443 на зарубежном сервере остается полностью свободным (можно одновременно использовать x-ui, Marzban, веб-сайты и т.д.).

---

## ✨ Ключевые преимущества

- 🛡️ **Обход асимметричных блокировок ТСПУ**: Использование Xray Reverse Proxy решает проблему сброса исходящих пакетов из РФ за границу.
- 🔓 **Порт 443 на зарубежном VPS свободен**: Зарубежный узел работает в режиме Reverse Bridge (только клиентское исходящее подключение). Вы можете запускать на нем `x-ui`, `3x-ui`, Nginx или любые другие сервисы на 443 порту без конфликтов.
- 📱 **Стабильность мобильного клиента**: При смене IP или локации зарубежного сервера настройки на телефонах пользователей **не меняются**, так как клиенты подключаются только к постоянному российскому релею.
- ⚡ **Низкий оверхед и высокая скорость**: Сквозная маршрутизация потоков без лишней переупаковки (XTLS-Vision).
- 🔒 **Полная изоляция сервисов**: Устанавливается в отдельную директорию `/opt/whitelist-bypass/` с независимыми systemd-юнитами и непривилегированным пользователем `whitelist-bypass`.
- 👥 **Мульти-клиентность и управление доступом**: Встроенный скрипт управления устройствами (`add-device`, `remove-device`, `list`) с мгновенной генерацией QR-кодов.
- 🤖 **Автоматизация развертывания**: Готовые скрипты установки для Ubuntu 22.04 / 24.04.

---

## 🚀 Быстрый старт

### Требования
1. **Российский VPS** (Yandex Cloud, VK Cloud, Selectel или др. с IP-адресом РФ) с Ubuntu 22.04 / 24.04 и свободным портом `TCP 443`.
2. **Зарубежный VPS** (Польша, Германия, Финляндия, Нидерланды и т.д.) с Ubuntu 22.04 / 24.04 (свободный порт 443 **не требуется**).

---

### Шаг 1: Развертывание Российского релея (Portal)

Подключитесь по SSH к вашему **российскому серверу** и выполните:

```bash
git clone https://github.com/trymyfear/Russia-whitelist-bypass.git /tmp/wlb
cd /tmp/wlb
sudo bash scripts/deploy-relay.sh
```

Скрипт автоматически:
- Установит актуальный Xray-core;
- Настроит межсетевой экран UFW (разрешит только SSH и TCP/443);
- Сгенерирует пару ключей REALITY и токен туннеля (`HOP_UUID`);
- Сконфигурирует маскировку под `ya.ru`;
- Создаст изолированную службу systemd (`whitelist-bypass-relay`);
- **Выведет учетные данные для зарубежного сервера и готовую VLESS-ссылку для смартфона!**

Пример вывода:
```text
==================================================================
RELAY CREDENTIALS FOR FOREIGN NODE (save for deploy-foreign.sh):
------------------------------------------------------------------
RUSSIAN_IP=1.2.3.4
RELAY_REALITY_PUBLIC_KEY=...
RELAY_SHORT_ID=...
RELAY_SNI=ya.ru
HOP_UUID=...

PRIMARY CLIENT VLESS LINK:
vless://...
==================================================================
```
*Скопируйте значения учетных данных для Шага 2.*

---

### Шаг 2: Развертывание Зарубежного сервера (Reverse Bridge)

Подключитесь по SSH к вашему **зарубежному серверу** и выполните:

```bash
git clone https://github.com/trymyfear/Russia-whitelist-bypass.git /tmp/wlb
cd /tmp/wlb

# Задайте переменные, полученные на Шаге 1 с российского сервера:
export RUSSIAN_IP="IP_ВАШЕГО_РОССИЙСКОГО_РЕЛЕЯ"
export RELAY_REALITY_PUBLIC_KEY="ВАШ_RELAY_REALITY_PUBLIC_KEY"
export RELAY_SHORT_ID="ВАШ_RELAY_SHORT_ID"
export HOP_UUID="ВАШ_HOP_UUID"

# Запустите установку обратного моста
sudo -E bash scripts/deploy-foreign.sh
```

Скрипт установит Xray-core и запустит службу `whitelist-bypass-foreign`, которая подключится к российскому релею и поднимет обратный туннель.

---

### Шаг 3: Подключение на смартфоне

Скопируйте выведенную на Шаге 1 ссылку `vless://...` и добавьте ее в одно из приложений:

| Платформа | Рекомендуемые клиенты |
|---|---|
| **iOS** | [Streisand](https://apps.apple.com/app/streisand/id6450534064), [V2Box](https://apps.apple.com/app/v2box-v2ray-client/id6446814043), [FoXray](https://apps.apple.com/app/foxray/id6448892567), [Sing-box](https://apps.apple.com/app/sing-box/id6451272673) |
| **Android** | [v2rayNG](https://github.com/2dust/v2rayNG/releases), [NekoBox](https://github.com/MatsuriDayo/NekoBoxForAndroid/releases), [Hiddify](https://github.com/hiddify/hiddify-app/releases) |
| **Windows / macOS** | [v2rayN](https://github.com/2dust/v2rayN/releases), [Nekoray](https://github.com/MatsuriDayo/nekoray/releases), [Hiddify Next](https://github.com/hiddify/hiddify-app/releases) |

*Подробная инструкция по настройке клиентов: [docs/CLIENT_SETUP.md](docs/CLIENT_SETUP.md)*.

---

## 👥 Управление устройствами

Вы можете создавать отдельные ссылки и QR-коды для каждого устройства (смартфон, планшет, родственники/друзья), чтобы управлять доступом и при необходимости отзывать его.

### Через локальный компьютер (PowerShell / Bash)

1. Скопируйте `config.env.example` в `config.env` и укажите IP и параметры вашего релея.
2. Используйте скрипты:

```powershell
# Добавить новое устройство (сгенерирует ссылку и QR-код в artifacts/private/):
.\scripts\add-device.ps1 -Name "phone-friend"

# Посмотреть список всех устройств:
.\scripts\list-devices.ps1

# Отозвать доступ у устройства:
.\scripts\remove-device.ps1 -Name "phone-friend"
```

*Для Linux/macOS доступны аналогичные bash-скрипты: `./scripts/add-device.sh`, `./scripts/list-devices.sh`, `./scripts/remove-device.sh`.*

---

## 📁 Структура репозитория

```text
whitelistbypass/
├── config/
│   └── templates/
│       ├── foreign.json.tmpl       # Шаблон конфигурации Xray для зарубежного выхода
│       └── relay.json.tmpl         # Шаблон конфигурации Xray для РФ релея
├── docs/
│   ├── ARCHITECTURE.md            # Подробный технический разбор работы протоколов и DPI
│   ├── DEPLOYMENT.md              # Пошаговое руководство по развертыванию
│   ├── CLIENT_SETUP.md            # Инструкции по настройке мобильных клиентов
│   └── TROUBLESHOOTING.md         # Диагностика, проверка связности и частые вопросы
├── scripts/
│   ├── add-device.ps1 / .sh       # Добавление клиентского устройства
│   ├── list-devices.ps1 / .sh     # Просмотр активных устройств
│   ├── remove-device.ps1 / .sh    # Удаление устройства
│   ├── configure-relay-firewall.sh# Настройка UFW на релее
│   ├── deploy-foreign.sh          # Автоматический деплой зарубежной ноды
│   ├── deploy-relay.sh            # Автоматический деплой РФ релея
│   ├── install-xray-core.sh       # Установка бинарников Xray-core
│   ├── make-qr.py                 # Генератор QR-кодов
│   ├── run-direct-foreign-test.sh # Тест прямого туннеля между серверами
│   ├── run-e2e-test.sh            # Сквозной end-to-end тест связности
│   └── dns-udp-test.py            # Проверка прохождения UDP DNS
├── systemd/
│   ├── whitelist-bypass-foreign.service # Защищенный systemd-юнит для зарубежного хоста
│   └── whitelist-bypass-relay.service   # Защищенный systemd-юнит для РФ релея
├── config.env.example             # Пример конфигурационного файла с переменными
├── .gitignore                     # Правила исключения приватных данных и ключей
└── README.md                      # Документация проекта
```

---

## 🔒 Безопасность и конфиденциальность

- **Никаких секретов в репозитории**: Все приватные ключи, IP-адреса и сгенерированные файлы хранятся локально в `.secrets/` и `artifacts/private/`, которые надежно исключены через `.gitignore`.
- **Systemd Sandboxing**: Сервисы запускаются с ограниченными правами (`ProtectSystem=strict`, `ProtectHome=true`, `NoNewPrivileges=true`, `LimitNOFILE=1048576`).
- **Собственный сервис**: Не затрагивает системный софт и сторонние панели управления.

---

## 📚 Дополнительная документация

- 📖 [Архитектура и принцип работы белых списков](docs/ARCHITECTURE.md)
- 🛠️ [Подробное руководство по развертыванию](docs/DEPLOYMENT.md)
- 📱 [Настройка приложений для iOS и Android](docs/CLIENT_SETUP.md)
- 🔍 [Диагностика и устранение неполадок](docs/TROUBLESHOOTING.md)

---

## 📄 Лицензия

Проект распространяется под свободной лицензией [MIT](LICENSE).
