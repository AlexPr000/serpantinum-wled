# WLED Plugin for Serpantinum

Компактный плагин для управления лампами на базе **WLED** из верхнего бара и всплывающей панели **Serpantinum**.

## Возможности
- **Ручное добавление (IP / hostname) + автопоиск по mDNS** (`_wled._tcp` через `avahi-browse`).
- **Реальные пресеты с лампы** (`GET /presets.json`), выбор цвета (`Hue` + быстрые точки) и регулировка яркости (`0–100%`) с debounce.
- **Общий тумблер** (вкл/выкл все лампы) и индивидуальное управление каждой лампой.
- **Настраиваемый модуль в баре**: иконка + средняя яркость `%`, цветные точки по лампам, всё сразу или только иконка.
- **Управление жестами в баре**:
  - ЛКМ — открыть/закрыть панель;
  - ПКМ — вкл/выкл все лампы;
  - СКМ — обновить состояние;
  - Скролл — яркость включённых ламп.
- Автоматически использует цвета текущей темы Serpantinum (`plugin.theme`).

## Подключение (без изменения системных файлов)

```bash
serpantinum plugin validate "/home/dofus/Документы/wled project/wled-plugin"
serpantinum plugin link "/home/dofus/Документы/wled project/wled-plugin"
```

Отключение:

```bash
serpantinum plugin unlink dofus.wled
```

## Разрешения
- `network` — HTTP-запросы к локальному WLED JSON API (`/json/state`, `/json/info`, `/presets.json`).
- `exec` — опциональный вызов `avahi-browse -r -p -t _wled._tcp` для автопоиска ламп.
