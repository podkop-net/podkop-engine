# podkop-engine

[English](README.md)

Неофициальная сборка [sing-box](https://github.com/SagerNet/sing-box) для
[podkop](https://github.com/itdoginfo/podkop) на OpenWrt. **Проект не связан с sing-box и его
авторами.** Пакет называется иначе, потому что лицензия sing-box запрещает производным работам
использовать его имя. Бинарь по-прежнему ставится как `/usr/bin/sing-box`, пакет объявляет
`PROVIDES: sing-box`, поэтому зависимость podkop от `sing-box` выполняется.

Кто им пользуется:

- **podkop 0.7.x** работает на нём, если поставить его вместо `sing-box` из OpenWrt; для podkop
  0.7.24 — 1.14.4-r26 и новее. Ссылки XHTTP и резервные выходы URLTest в podkop работают только с этой сборкой.
- **[podkop-exp](https://github.com/podkop-net/podkop-experimental)** собирает тот же код в свой
  бэкенд, пакет ему не нужен. На что он опирается, записано в
  [docs/EMBEDDING.md](docs/EMBEDDING.md) (на английском).

## Что добавляет к sing-box

- **Современные серверы Xray.** REALITY отправляет ключ X25519MLKEM768, клиент ведёт себя как Xray
  26.9.9. Отпечатки uTLS отправляют hello нынешних браузеров (`chrome` = Chrome 155–159, `firefox` =
  Firefox 162, `edge159` = Edge 159, `safari` = Safari 26.3), порядок расширений выбирается так же,
  как у Chrome, `randomized` согласован. На процессоре без AES отпечатки Chrome, Edge и Firefox
  ставят первым ChaCha20-Poly1305 — и с TLS, и с REALITY.
- **Ответы ТСПУ.** Автосмена отпечатка (по умолчанию выключена, podkop-exp её включает) пробует
  другие ClientHello, когда на один нет ответа, и запоминает рабочий. Начинает она с того hello, который
  отправляет браузер, — кроме `safari`: его hello в наших тестах замораживал серверы. `tls.spoof`
  (поддельный ClientHello из upstream) работает и с REALITY, как и `fragment` и `record_fragment`.
- **Протоколы Xray:** транспорт XHTTP и шифрование VLESS. `sing-box tools decode-link` превращает
  ссылки всех протоколов в outbound.
- **Старт без списков.** Remote rule-set, который не скачался, больше не останавливает sing-box: он
  стартует с пустым списком и докачивает его. Список, который не приходит напрямую, может прийти
  через другие выходы (`http_clients`). Файл кэша на флеше, который только для чтения или
  заполнен, переезжает в `/tmp`, а не останавливает sing-box.
- **Большие списки в малой памяти.** Домены хранятся в компактном дереве, подсети — диапазонами.
  Списки лежат в файлах рядом с файлом кэша, а не внутри него.
- **DNS, который отвечает.** Свой сокет на каждый запрос, повтор запросов, DNS провайдера как
  резервный (в podkop-exp — каждого аплинка), группы серверов по порядку или сначала самый быстрый. AAAA
  отдаётся, если у имени нет IPv4 (`ipv6_if_no_ipv4`).
- **urltest:** резервные выходы (и `block`), проверка загрузкой перед переключением, несколько
  адресов проверки с медианой, режимы `loss` и `balance` (и для участников по QUIC), не больше 4
  проверок сразу.
- **Остальные протоколы, в `podkop-engine-full`:** окна NaiveProxy зависят от памяти роутера, от
  замолчавшего сервера SSH движок отключается через 30 с, tor не задерживает старт и не может
  запускать другие программы, пока вы этого не разрешите. С r35 выход Tor с мостами (obfs4),
  `extra_args`, портом управления или журналом в файл закрыт, а остальные правила работают. Если такой выход
  есть у вас в podkop 0.7.24, разрешите его:
  `uci set sing-box.main.tor_unrestricted=1; uci commit sing-box; service podkop restart`
  ([подробнее](docs/FEATURES.ru.md#tor)).
- **Замена выходов на ходу**, так что изменённая подписка не обрывает открытые соединения (для
  программ, встраивающих движок, например podkop-exp).
- **FakeIP** отвечает из памяти и пишет на диск в фоне. Соединение к адресу FakeIP без записи идёт
  по имени, которое нашёл сниффер. С r35 соединение, в котором названо не то имя, для
  которого выдан адрес, проверяется правилами по обоим именам.
- **Память:** лимит памяти Go следует за памятью, которую система ещё может дать. Простаивающие
  соединения TLS, QUIC и gRPC ждут данных без буфера. Когда памяти в системе не хватает,
  закрываются дольше всех простаивающие соединения.
- **Меньше работы для небольшого роутера** (r36). Загрузки через TLS, WebSocket и XHTTP доходят до устройства меньшим числом
  более крупных записей. С опцией `io_mode` у выхода hysteria2 (по умолчанию выключена, в podkop-exp включена) одна горутина делает
  работу пяти: MT7621 загружал со скоростью 8,1 МБ/с вместо 3,9, но на Filogic 820 короткие запросы рядом с линией, занятой
  в обе стороны, ждут немного дольше ([числа](docs/BENCHMARKS.ru.md#r36-против-r35-на-трёх-роутерах-декабрь-2026)).
- **Снифферы:** BitTorrent опознаётся по uTP и DHT, туннель WireGuard больше не принимается за
  BitTorrent. Специально собранный пакет не роняет sing-box: сбой сниффера стоит только его
  соединения.
- **Детектор блокировок** читает, что делает каждый сервер, и сообщает это дашборду podkop-exp.
- **Два пакета поменьше** (ниже) и служба failsafe. Если sing-box падает раз за разом, служба
  останавливает podkop, и роутеру возвращается его DNS.
- **Исправления** в DNS, транспортах v2ray, Clash API и другом — в [истории изменений](CHANGELOG.ru.md).

Все опции описаны в [docs/FEATURES.ru.md](docs/FEATURES.ru.md), замеры против sing-box без патчей и
на роутерах — в [docs/BENCHMARKS.ru.md](docs/BENCHMARKS.ru.md).

## Пакеты

Пакетов два, ставится один.

| | `podkop-engine` | `podkop-engine-full` |
|---|---|---|
| Входы | tproxy, direct, mixed | те же |
| Выходы | direct, socks, shadowsocks, trojan, vless, hysteria2, tuic, http, selector, urltest, block | те же и ещё vmess, snell, tor (нужен пакет tor), ssh, shadowtls, anytls, hysteria, naive (NaiveProxy, [не на всех архитектурах](docs/INSTALL.ru.md#naiveproxy)) |
| Пакет, r35: x86_64 / aarch64_cortex-a53 / mipsel_24kc | 9,5 / 8,5 / 8,5 МБ | 15,9 / 14,6 / 15,7 МБ |

Чего нет ни в одном пакете по сравнению с полным sing-box: других серверных входов, TUN, WireGuard и
Tailscale внутри sing-box (WireGuard и AmneziaWG в podkop подключаются интерфейсом OpenWrt), DNS-серверов
DoQ, DoH3 и DHCP, ACME, служб (API, SSM API, OOM killer и других), D-Bus (systemd-resolved, NetworkManager),
переводов. В `podkop-engine` к тому же нет определения соседей (правила по MAC и имени устройства), DNS-записей,
заданных текстом, TLS в ядре и проброса портов у realm Hysteria2 — они есть в `podkop-engine-full` (с r32). Конфиг
с типом или параметром, которого в пакете нет, не проходит `sing-box check` с понятной ошибкой, например
`vmess outbound is not included in this build (podkop_slim), install podkop-engine-full or rebuild
with -tags podkop_full`.

## Установка

Файл под свою архитектуру (`opkg print-architecture` или `apk --print-arch`) берётся из
[последнего релиза](https://github.com/podkop-net/podkop-engine/releases/latest), в описании
которого есть команда в одну строку для opkg и apk. Переход между пакетами, обновление и возврат к
sing-box из OpenWrt — в [docs/INSTALL.ru.md](docs/INSTALL.ru.md).

## Версии

- Теги — `v<версия sing-box>-r<ревизия>`, например `v1.14.12-r36`. Ревизия — номер выпуска
  podkop-engine, один на все линии, собранные в нём.
- Поддерживается линия **1.14** (sing-box 1.14.12, 126 патчей). У 1.12.25 был один выпуск (r1, два
  патча). Линия 1.13 закончилась на `v1.13.21-r18`.
- `sing-box version` печатает `1.14.12-pdk-r36` и строку `Features:` — что добавляет эта сборка.
- Форк — это тег upstream плюс [патчи](docs/PATCHES.md) и ничего больше: ветка
  `podkop-engine-1.14` в [podkop-net/sing-box](https://github.com/podkop-net/sing-box).
- Собирается Go 1.26.12 из openwrt/packages с тремя изменениями среды выполнения (`openwrt/golang-patches/`): `.ipk` — в SDK OpenWrt 24.10, `.apk` — в SDK 25.12,
  под все архитектуры, для которых sing-box есть в репозитории OpenWrt.

## Совместимость с серверами

Клиент ведёт себя как Xray-core 26.9.9 и работает с серверами Xray 25.5.16 и новее. Для Xray
24.x–25.4.30 автосмена отпечатка сама находит ClientHello без X25519MLKEM768, который такой сервер
принимает; без автосмены он отказывает, если его сайт-прикрытие выбирает X25519MLKEM768 (так делает
большинство крупных сайтов). Лечится обновлением Xray на сервере.

## Документация

| | |
|---|---|
| [docs/INSTALL.ru.md](docs/INSTALL.ru.md) | установка, переход между пакетами, обновление, удаление; служба failsafe; архитектуры NaiveProxy |
| [CHANGELOG.ru.md](CHANGELOG.ru.md) | что изменилось в каждом выпуске, r1 … r36 |
| [docs/FEATURES.ru.md](docs/FEATURES.ru.md) | опции и инструменты этой сборки, с примерами |
| [docs/PATCHES.md](docs/PATCHES.md) | каждый патч к sing-box и что он меняет (на английском) |
| [docs/BENCHMARKS.ru.md](docs/BENCHMARKS.ru.md) | замеры против sing-box без патчей и r36 против r35 на роутерах |
| [docs/LINKS.md](docs/LINKS.md) | ссылки, которые читает `decode-link`, ключ за ключом |
| [docs/EMBEDDING.md](docs/EMBEDDING.md) | для программ, встраивающих движок (podkop-exp): Go API, опции, переменные окружения и тексты, на которые они опираются (на английском) |
| [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) | устройство репозитория, сборка, проверки (на английском) |
| [docs/RELEASE.md](docs/RELEASE.md) | как делается выпуск |

## Лицензия

GPL-3.0-or-later (`LICENSE`); лицензия sing-box — в `LICENSE.sing-box`. Упаковка основана на
`net/sing-box` из openwrt/packages. Там, где в `podkop-engine-full` есть NaiveProxy, пакет содержит
cronet — сетевой код Chromium. Уведомления Chromium и его частей собраны в
[LICENSE.cronet](openwrt/podkop-engine/files/LICENSE.cronet); пакет ставит этот файл как
`/usr/share/licenses/podkop-engine-full/LICENSE.cronet`. На 32-битных little-endian MIPS (`mipsel`) в обоих пакетах
есть ассемблерный код других авторов для ChaCha20 (MIT) и Poly1305 (BSD-3-Clause): уведомления — в
[NOTICE.mipsle](openwrt/podkop-engine/files/NOTICE.mipsle), на роутере — в `/usr/share/licenses/`, в папке с именем
пакета.
