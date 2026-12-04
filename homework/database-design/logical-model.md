# Этап 3. Логическое проектирование

Продолжение [требований](requirements.md) и [концептуальной модели](conceptual-model.md) шиномонтажа «Колесо 21». Один интервал может содержать четыре места, по одному на каждый пост. Абстрактные типы указаны в описании отношений и на диаграмме.

## Реляционная схема

Все атрибуты ниже обязательны. Необязательность назначения выражается отсутствием строки в Booking. Внешние ключи используют RESTRICT при изменении и удалении родительских ключей, чтобы случайная правка справочника или заявки не меняла историю. Ключи и уникальные ограничения применяются ко всей таблице.

| Отношение | Ключи, типы и ограничения |
|---|---|
| Customer | customer_id — целое PK. name и phone — строки. Номер телефона нужен для связи, его уникальность требованиями не установлена. |
| TimeSlot | slot_id — целое PK. starts_at и ends_at — дата и время. UNIQUE(starts_at), CHECK(ends_at > starts_at). |
| ServiceBay | bay_no — целое PK, CHECK 1 ≤ bay_no ≤ 4. |
| SlotPlace | slot_id и bay_no — целые PK в паре. slot_id → TimeSlot, bay_no → ServiceBay. |
| Service | service_id — целое PK. name — уникальная строка. tariff_kopecks — целое ≥ 0. |
| Request | request_id — строка PK для повторной отправки. customer_id → Customer, slot_id → TimeSlot. created_at — дата и время. status — перечисление. UNIQUE(request_id, slot_id) позволяет составной ссылке проверить запрошенное время. |
| RequestService | request_id и service_id — составной PK. Оба поля одновременно FK на Request и Service соответственно. quoted_kopecks — целое ≥ 0, цена на момент заявки. |
| Booking | request_id — строка PK. Пара (request_id, slot_id) → Request, пара (slot_id, bay_no) → SlotPlace. UNIQUE(slot_id, bay_no) делает место вторым кандидатным ключом. |
| StatusChange | change_id — целое PK. request_id → Request, status — перечисление, changed_at — дата и время. |

Список статусов: new, confirmed, reminded, visited, no_show, cancelled.

## Нормализация

| Отношения | Проверка 1NF–3NF |
|---|---|
| Customer, Service | Контакт и стоимость атомарны. Значения определяются ключом соответствующего справочника. |
| TimeSlot, ServiceBay | Начало и конец определяются интервалом. Номер поста — единственный атрибут своего отношения. |
| SlotPlace | Обе колонки образуют ключ, описательных полей нет. |
| Request | Клиент, время, статус и момент создания определяются идентификатором заявки. Телефон, название услуги и время начала хранятся в соответствующих отношениях. |
| RequestService | Согласованная цена зависит от пары «заявка и услуга». Цена каталога зависит только от услуги и остаётся в Service. |
| Booking | Номер поста и интервал задают одно место, а заявка занимает максимум одно место. Все атрибуты входят хотя бы в один кандидатный ключ. Повтор slot_id нужен для ограничения совпадения интервалов между Request и SlotPlace. |
| StatusChange | Статус и время определяются идентификатором события. Текущий статус Request поддерживается одновременно с добавлением события. Это осознанное хранение текущего значения для запросов без чтения всей истории. |

## Диаграмма

```mermaid
erDiagram
  CUSTOMER ||--o{ REQUEST : submits
  TIME_SLOT ||--o{ REQUEST : requested_for
  TIME_SLOT ||--o{ SLOT_PLACE : contains
  SERVICE_BAY ||--o{ SLOT_PLACE : provides
  REQUEST ||--|{ REQUEST_SERVICE : includes
  SERVICE ||--o{ REQUEST_SERVICE : selected_as
  REQUEST ||--o| BOOKING : receives
  SLOT_PLACE ||--o| BOOKING : occupied_by
  REQUEST ||--|{ STATUS_CHANGE : has
  CUSTOMER {
    integer customer_id PK
    string name
    string phone
  }
  TIME_SLOT {
    integer slot_id PK
    datetime starts_at UK
    datetime ends_at
  }
  SERVICE_BAY {
    integer bay_no PK
  }
  SLOT_PLACE {
    integer slot_id PK, FK
    integer bay_no PK, FK
  }
  SERVICE {
    integer service_id PK
    string name UK
    integer tariff_kopecks
  }
  REQUEST {
    string request_id PK
    integer customer_id FK
    integer slot_id FK
    datetime created_at
    string status
  }
  REQUEST_SERVICE {
    string request_id PK, FK
    integer service_id PK, FK
    integer quoted_kopecks
  }
  BOOKING {
    string request_id PK, FK
    integer slot_id FK
    integer bay_no FK
  }
  STATUS_CHANGE {
    integer change_id PK
    string request_id FK
    string status
    datetime changed_at
  }
```

## Бизнес-правила

| Правило | Реализация |
|---|---|
| Один идентификатор соответствует одной заявке | PK Request. Приложение возвращает прежний результат при повторе. |
| Максимум четыре активных назначения на интервал | CHECK для номера поста, PK SlotPlace, FK Booking → SlotPlace, UNIQUE(slot_id, bay_no). |
| Назначение соответствует времени запроса | Составной FK Booking → Request. |
| Не меньше одной услуги, согласованная цена сохраняется | Приложение записывает заявку и позиции одной транзакцией. CHECK защищает цену от отрицательных значений, обновление каталога затрагивает только Service. |
| Интервалы не пересекаются | CHECK гарантирует положительную длительность. Пересечения проверяются по другим строкам при изменении расписания. |
| Переход статуса, история и назначение меняются вместе | Транзакция приложения проверяет допустимость перехода. При отмене удаляется только Booking, а Request и StatusChange остаются. |
| Клиент видит свои записи, администратор — все | Проверка прав в приложении. Отчёт по неявкам не выбирает телефоны. |
