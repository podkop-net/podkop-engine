# Выпуск (пока вручную)

## Когда

- вышел новый тег в одной из веток sing-box (1.12.x, 1.14.x; 1.13 с r26 не собирается) или новая ветка;
- вышел Xray-core, меняющий REALITY (как 26.9.8) — прогнать стенд, даже если sing-box не менялся;
- изменились наши патчи.

## Шаги

1. **Перенести патчи на новый тег** (в клоне SagerNet/sing-box). Учётка git в клоне и здесь —
   `FiyeroT <me@fiyero.xyz>` (`git config user.name FiyeroT; git config user.email me@fiyero.xyz`):
   она попадает в `From:` патчей и в коммиты.
   ```sh
   git checkout -b pe-1.14 v1.14.12
   git am -3 /path/podkop-engine/patches/v1.14/*.patch     # конфликты — поправить, git am --continue
   /path/podkop-engine/scripts/export-patches.sh . pe-1.14 1.14      # заменить старые файлы
   ```
   Форк — это тег плюс патчи и ничего больше: ветка `podkop-engine-<ветка>` в podkop-net/sing-box
   продвигается только коммитами, которые становятся патчами этого репозитория. На 1.12
   новые коммиты форка — новые файлы в конце серии (`git format-patch v1.12.25..<коммит>`); старые
   файлы при этом меняются только в счётчике `[PATCH n/N]`.
   На 1.14 (с r25) серия — один патч на функцию, по слоям (`00xx`–`10xx`, см. [PATCHES.md](PATCHES.md)):
   исправление функции вливается в её патч (`git commit --fixup` и `git rebase --autosquash`; тогда ветку форка
   приходится публиковать с `--force-with-lease`; то же после переноса серии на новый тег, как в r36; исправления r36 — отдельные патчи в конце серии, 1033–1035 и 1039–1059),
   новая функция — новый патч со следующим свободным номером (с 1001; следующий — 1060: 1008, 1020, 1021, 1024 и 1029 в r35, 1036–1038 в r36 пропущены). Номер — это имя патча, а не его
   место: он записан в сообщении коммита строкой `Pdk-Patch: NNNN`, не меняется, когда соседний патч
   уходит, и второй раз не используется (таблица «Retired numbers» в PATCHES.md). Файлы делает
   `scripts/export-patches.sh` (`git format-patch --no-renames`: quilt пакета не читает переименований
   git); он останавливается, если номера нет, он повторён, идёт не по порядку или уже выбыл. Проверка —
   `scripts/check-fork.sh` и `scripts/check-numbers.sh` (номера патчей в документации). Перенос на новый тег: `git rebase --onto <тег> <прежний тег>` и сверка
   `git range-diff` старой и новой серий; конфликты бывают в патчах, которые правят файлы upstream: слои 00 (`include/`, `go.mod`), 02 и 04–10 (слой 03 — только новые файлы).
   Для патча include (0001; 0035 в r9) проверить, не появились ли в `include/registry.go` новые
   регистрации: новый тип выхода — в `include/podkop_full.go` и `podkop_full_stub.go`, новый вход,
   DNS-сервер или служба — в `podkop_slim.go` и `podkop_slim_stub.go` (иначе он молча попадёт в
   `podkop-engine`); и что `cmd/sing-box/cmd_api*.go` по-прежнему исчерпывают CLI `api` (на 1.14
   r15–r24 командная строка была пакетом `cmd/sing-box/cli` с ограничением `!podkop_slim` на этих
   файлах; с r25 она снова там, где у upstream, и их убирает маска в Makefile пакета).
   При новой версии cronet-go сверить `openwrt/podkop-engine/naive.pkgarchs` со строками
   `openwrt:` матрицы naive в `.github/workflows/build.yml` sing-box, а `LLD_URL`/`LLD_SHA256`
   в `versions.env` — с `CLANG_REVISION`/`CLANG_SUB_REVISION` в
   `src/tools/clang/scripts/update.py` naiveproxy той же версии cronet, и заново собрать уведомления
   Chromium для `podkop-engine-full`: `scripts/cronet-license.py` (версии — в его начале), результат —
   `openwrt/podkop-engine/files/LICENSE.cronet`; `scripts/check-fork.sh` сверяет его версию с go.mod форка.
   При новой версии podkop-net/crypto скопировать её `NOTICE.mipsle` в `openwrt/podkop-engine/files/`, а оттуда — в
   `podkop/files/` podkop-exp (там его сверяет `sdk/check-engine.sh`).
   Новая ветка (например 1.15): каталог `patches/v1.15`, строка в `LINES`.

   **Форки библиотек.** sing-vmess, с r26 quic-go, с r27 sing-quic, с r34 uTLS и x/crypto, с r35 cronet-go берутся
   из форков [FiyeroT/sing-vmess](https://github.com/FiyeroT/sing-vmess),
   [podkop-net/quic-go](https://github.com/podkop-net/quic-go),
   [podkop-net/sing-quic](https://github.com/podkop-net/sing-quic),
   [podkop-net/utls](https://github.com/podkop-net/utls),
   [podkop-net/crypto](https://github.com/podkop-net/crypto) и
   [podkop-net/cronet-go](https://github.com/podkop-net/cronet-go): директивы `replace` в `go.mod`,
   патч 0002; новые версии четырёх копий в r36 — отдельный патч 1039, он стоит перед патчами, которым они нужны
   (новая версия x/crypto в r36 — в самом 0002).
   Исправление в библиотеке — это коммит в ветке форка (ветка названа по версии sing-box,
   для которой сделан тег: sing-vmess — `pdk-1.14.11`, с r35; quic-go — `pdk-1.14.7`, с r31; sing-quic — `pdk-1.14.12`, с r36;
   uTLS — `pdk-1.14.9`, с r34; x/crypto — по своей версии, `pdk-v0.57.0`, с r34),
   новый тег (sing-vmess: `v0.2.9-pdk.N`, quic-go: `v0.61.0-sing-box-mod.16-pdk.N`, sing-quic:
   `v0.7.2-pdk.N` — с r36 на upstream bde8d2c8158b, которую берёт sing-box 1.14.12; uTLS:
   `v1.9.0-alpha.1-pdk.N` на metacubex/utls v1.9.0-alpha.1; x/crypto: `v0.57.0-pdk.N` на
   golang.org/x/crypto v0.57.0) и новые строки `go.mod` и `go.sum` в sing-box. Копия должна быть
   основана на той версии модуля, которую требует форк: `scripts/check-fork.sh` это проверяет (если
   форк поднял требование, например x/crypto ради исправления безопасности, нужна новая копия на
   новой версии, иначе `replace` молча оставит старую). sing-vmess, sing-quic и cronet-go форк требует
   псевдоверсией, по имени копии её основы не видно: она записана в `versions.env`, `COPY_BASES`. Новый тег
   такой копии или новое требование форка — новая строка там, после проверки, на каком коммите стоит копия.
   Те же строки `replace` повторяет `test/go.mod` форка (сквозные тесты — отдельный модуль), это тоже
   сверяется. Тег должен быть опубликован до сборки: SDK
   берёт модули через прокси Go, а прокси и sum.golang.org закрепляют опубликованный тег навсегда. Поэтому сначала
   проверяется вся серия с ещё не опубликованными версиями: их отдаёт сборке файловый прокси модулей
   (`GOPROXY=file:///каталог,https://proxy.golang.org,direct` и `GONOSUMDB` для наших модулей), а строки `go.sum` от этого не
   меняются — сумма зависит только от файлов модуля и его версии.
   cronet-go: ветка `pdk-r35` на ветке `main` upstream, тег `v0.0.0-pdk.N` — у выпусков cronet-go номера
   вида `v150.…`, а Go берёт в `replace` модуль без суффикса `/vN` только с версией `v0` или `v1`. Копия нужна
   только сборке с NaiveProxy; готовые библиотеки (`cronet-go/all`, `cronet-go/lib/…`) остаются из upstream.
   `replace` из go.mod зависимости не действует в модуле, который её требует:
   podkop-experimental повторяет их в своём go.mod, `sdk/check-engine.sh` там это сверяет.
   Ветки `pdk-1.13` и `pdk-1.14` в podkop-net/sing-quic (теги `v0.6.5-pdk13.1` и `v0.7.1-pdk.1`) —
   прежние форки; r27 их не берёт.

2. **versions.env**: `SB_<ветка>_VERSION`, `SB_<ветка>_HASH`
   (`curl -sL https://codeload.github.com/SagerNet/sing-box/tar.gz/v<версия> | sha256sum`),
   `SB_<ветка>_RELEASE` — номер выпуска podkop-engine, общий для линий, которые в нём собираются (1.13.21-r18 и 1.14.4-r18), и для новой версии upstream тоже.
   `SB_<ветка>_FORK_COMMIT` — полный хеш коммита форка, равного тегу + патчам. Проверка
   (та же выполняется в CI, workflow `fork`, и первой задачей `build`):
   ```sh
   scripts/check-fork.sh -C /path/sing-box      # или без -C: скачает тег и коммит с глубиной 1
   ```
   podkop-experimental закрепляет в `go.mod` (`replace github.com/sagernet/sing-box => github.com/podkop-net/sing-box <коммит>`)
   только `SB_1_14_FORK_COMMIT` выпущенного тега podkop-engine. Для быстрых итераций —
   пре-релиз `v<версия>-r<N>-rcM` (черновик → публикация как pre-release), но не коммит форка без тега.
   Если upstream поднял требуемый Go выше закреплённого — обновить `GOLANG_FEED_COMMIT`
   (последний коммит `lang/golang` в нужной ветке openwrt/packages). С новым Go посмотреть
   `openwrt/golang-patches/`: сборка остановится на «Patch failed!», если в этом Go уже есть исправление
   `usleep` (golang/go#82913, файл `001-…`) или паузы между сигналами в `suspendG` (golang/go#82146, файл `003-…`,
   выйдет с Go 1.28). Тогда убрать этот файл целиком, `002-…` остаётся. Если `003-…` не подошёл, а исправления
   в новом Go нет, перенести в `src/runtime/preempt.go` три коммита Go из заголовка файла; одной более длинной паузы
   мало (почему — в заголовке файла; показывает `openwrt/golang-patches/test/suspend_test.go`). Если не подошёл `002-…`,
   посмотреть, как сторож (`sysmon`) спит в новом Go и по какому условию `retake` забирает процессор (P) у горутины
   в системном вызове. Пауза в 1 мс допустима, только пока есть свободный P (`npidle`) или поток, который ищет
   работу (`nmspinning`), и предыдущий обход ни у кого не забрал P (`idle > 0`). Когда все P заняты, паузы
   должны остаться такими, как в самом Go.

3. **Записать изменения**: запись `## r<N> — <дата>` в `CHANGELOG.md` и `CHANGELOG.ru.md` (что
   изменилось для пользователя, 2–7 пунктов, каждый одной строкой: GitHub переносит строки в
   описании релиза как есть) и новые патчи — в `docs/PATCHES.md`, новые опции — в
   `docs/FEATURES.md` и `FEATURES.ru.md`. `scripts/release.sh` берёт описание релиза из этих двух
   записей (сначала русская, затем английская) и без них черновик не создаёт; список патчей в
   описание больше не входит — оно ссылается на `docs/PATCHES.md` в теге.

4. **Проверить локально x86_64** (быстро, до CI):
   ```sh
   docker run --rm -v "$PWD:/src:ro" -v "$PWD/out:/out" openwrt/sdk:x86-64-v24.10.8 sh /src/scripts/sdk-build.sh 1.14
   for p in podkop-engine podkop-engine-full; do
     docker run --rm -e PKG=$p -v "$PWD/out:/pkgs:ro" -v "$PWD/lab/podkop-check:/t:ro" -v "$PWD/lab:/lab:ro" openwrt/rootfs:x86-64-24.10.8 sh /lab/pkg-test.sh
   done
   lab/fetch-bins.sh out lab/bin && lab/gate.sh lab/bin
   ```
   Свежий Xray для стенда: `XRAY_EXTRA="26.10.1" lab/fetch-bins.sh ...`.

5. **CI**: Actions → build → Run workflow на ветке выпуска (формат, `release` = true). В поле
   «Ветки» — только линии с новой ревизией (для r13: `1.13 1.14`): на первой линии, релиз
   которой уже есть (1.12 — `v1.12.25-r1`), `scripts/release.sh` останавливается и черновики
   остальных не создаёт. Workflow собирает все
   pkgarch, ставит x86_64-пакеты в OpenWrt 24.10 / 25.12 / snapshot вместе с podkop, прогоняет
   стенд и создаёт **черновики** релизов — по одному на ветку (`v<версия>-r<N>`), с пакетами,
   `SHA256SUMS` и описанием. Если релиз с таким тегом уже есть, job падает: поднимите `SB_<ветка>_RELEASE`.

6. Просмотреть черновики (список архитектур, лог стенда `lab-results`: строка `GATE: OK`).
   Перед публикацией перевести `main` на собранный коммит (`git push origin <коммит>:main`):
   тег `v<версия>-r<N>` GitHub создаёт при публикации, а описание ссылается на
   `CHANGELOG`, `docs/PATCHES.md` и `docs/INSTALL.md` в этом теге. Черновик создаётся с целью — коммитом запуска CI. Публиковать
   сначала старшие ревизии младших линий (`gh release edit <тег> --draft=false
   --latest=false`), последней — старшую линию (`--latest`). Только после публикации файлы
   скачиваются без авторизации (wget на роутере).

## Если стенд показал MISMATCH

- новый Xray отвергает клиента (`authentication failed or validation criteria not met` при `show`)
  — смотреть изменения в XTLS/REALITY между версиями (так нашлась причина 26.9.8);
- проверить, ведёт ли себя так же эталонный Xray-клиент той же версии (`xrayc-<версия>` в стенде):
  цель — вести себя как он.
