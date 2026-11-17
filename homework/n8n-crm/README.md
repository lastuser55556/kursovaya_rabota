# n8n и CRM. Создание и обновление заявки

Импортируемый [workflow](workflow.json) принимает JSON через Webhook, передаёт его узлу HTTP Request и возвращает статус CRM. Роль CRM в учебном примере выполняет локальный сервер с SQLite. Первое обращение создаёт запись, смена статуса обновляет её, повтор тех же данных не меняет таблицу.

1. Запускаю `python3 crm.py` на том же компьютере, где работает n8n. Пример привязан к localhost. Для запуска n8n в контейнере адрес HTTP Request нужно заменить на адрес CRM, доступный из контейнера.
2. Импортирую workflow и нажимаю Listen for Test Event в Webhook.
3. Отправляю на показанный тестовый адрес JSON `{"request_id":"demo-01","status":"new"}`. Для следующего тестового запроса снова включаю прослушивание.
4. Повторяю с тем же ID и статусом confirmed, затем повторяю confirmed без изменений.

| Данные | HTTP | Действие |
|---|---:|---|
| demo-01, new | 201 | created |
| demo-01, confirmed | 200 | updated |
| demo-01, confirmed повторно | 200 | unchanged |
| demo-01, unknown | 400 | invalid_lead |

Результаты проверил HTTP-запросами к локальной CRM. Внешнюю CRM не подключал. Workflow подготовил для импорта в n8n.

[Webhook](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) · [HTTP Request](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.httprequest/)
