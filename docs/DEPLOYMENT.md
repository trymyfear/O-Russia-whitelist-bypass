# Руководство по развертыванию Whitelist Bypass

В данном руководстве описан пошаговый процесс поднятия и настройки двух серверов (Зарубежного и Российского релея) с нуля.

---

## 1. Подготовка инфраструктуры

Вам понадобятся два сервера под управлением **Ubuntu 22.04 LTS** или **Ubuntu 24.04 LTS**:

### Сервер 1: Российский Релей (Relay)
* **Рекомендуемые провайдеры**:
  * [Yandex Cloud Compute](https://cloud.yandex.ru/) (зона `ru-central1-a/b/c/d`, минимальный инстанс 2 vCPU 20%, 1 ГБ RAM, статический публичный IPv4).
  * [VK Cloud](https://mcs.mail.ru/) / [Selectel](https://selectel.ru/).
* **Минимальные характеристики**: 1 vCPU, 1 GB RAM, 10 GB Disk.
* **Сеть**: Статический публичный IPv4.

### Сервер 2: Зарубежный Выход (Exit / Reverse Bridge)
* **Рекомендуемые провайдеры**: Hetzner, DigitalOcean, Vultr, PQ Hosting, Aeza, Scaleway и др.
* **Локация**: Польша, Нидерланды, Германия, Финляндия, Швеция.
* **Минимальные характеристики**: 1 vCPU, 1 GB RAM.
* **Сеть**: Статический публичный IPv4. Свободный порт 443 **не требуется** (может параллельно использоваться x-ui, Marzban, веб-серверами).

---

## 2. Автоматическое развертывание (Рекомендуется)

### Этап 1: Настройка Российского релея (Russian Relay / Portal)

1. Подключитесь к российскому серверу по SSH:
   ```bash
   ssh user@IP_РОССИЙСКОГО_СЕРВЕРА
   ```
2. Склонируйте репозиторий и запустите деплой:
   ```bash
   git clone https://github.com/trymyfear/Russia-whitelist-bypass.git /tmp/wlb
   cd /tmp/wlb
   sudo bash scripts/deploy-relay.sh
   ```
3. Скрипт установит Xray-core, настроит UFW (только SSH и TCP/443), сгенерирует ключи и напечатает учетные данные для связи и готовую ссылку для клиента:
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
   vless://UUID@IP_РЕЛЕЯ:443?encryption=none&flow=xtls-rprx-vision&security=reality&sni=ya.ru&fp=chrome&pbk=...
   ==================================================================
   ```
4. Сохраните выведенные значения переменных.

---

### Этап 2: Настройка Зарубежного сервера (Foreign VPS / Reverse Bridge)

1. Подключитесь к зарубежному серверу по SSH:
   ```bash
   ssh root@IP_ЗАРУБЕЖНОГО_СЕРВЕРА
   ```
2. Склонируйте репозиторий:
   ```bash
   git clone https://github.com/trymyfear/Russia-whitelist-bypass.git /tmp/wlb
   cd /tmp/wlb
   ```
3. Экспортируйте параметры, полученные на Этапе 1 с российского релея, и запустите установку:
   ```bash
   export RUSSIAN_IP="IP_РОССИЙСКОГО_СЕРВЕРА"
   export RELAY_REALITY_PUBLIC_KEY="ВАШ_RELAY_REALITY_PUBLIC_KEY"
   export RELAY_SHORT_ID="ВАШ_RELAY_SHORT_ID"
   export HOP_UUID="ВАШ_HOP_UUID"

   sudo -E bash scripts/deploy-foreign.sh
   ```
4. Служба `whitelist-bypass-foreign.service` запустится и установит постоянный обратный мост к российскому релею.

---

## 3. Проверка работоспособности

### Проверка статуса сервисов на серверах:
* **На релее**:
  ```bash
  sudo systemctl status whitelist-bypass-relay.service
  ```
* **На зарубежном сервере**:
  ```bash
  sudo systemctl status whitelist-bypass-foreign.service
  ```

Оба сервиса должны быть в состоянии `active (running)`.

### Сквозной тест обратного туннеля:
На российском релее выполните диагностический скрипт:
```bash
sudo bash /tmp/wlb/scripts/run-direct-foreign-test.sh
```
Или проверку напрямую через локальный порт socks:
```bash
curl -fsS --socks5-hostname 127.0.0.1:10808 https://ifconfig.me
```
В выводе появится IP-адрес вашего зарубежного VPS (`DIRECT_FOREIGN_EGRESS=...`), подтверждающий, что трафик успешно туннелируется в Европу и выходит в открытый интернет.

---

## 4. Настройка локального управления устройствами

Для добавления новых пользователей или отзыва ключей со своего компьютера:

1. Склонируйте репозиторий к себе на ПК:
   ```bash
   git clone https://github.com/trymyfear/Russia-whitelist-bypass.git
   cd whitelistbypass
   ```
2. Скопируйте `config.env.example` в `config.env`:
   ```bash
   cp config.env.example config.env
   ```
3. Заполните `config.env` значениями ваших серверов (`RUSSIAN_IP`, `RELAY_REALITY_PUBLIC_KEY`, `RELAY_SHORT_ID` и путь к вашему SSH ключу).

Теперь вы можете в одну команду добавлять устройства:
* **Windows (PowerShell)**:
  ```powershell
  .\scripts\add-device.ps1 -Name "iphone-alice"
  ```
* **Linux / macOS (Bash)**:
  ```bash
  ./scripts/add-device.sh iphone-alice
  ```
Скрипт выведет VLESS-ссылку и сохранит QR-код в папку `artifacts/private/`.
