# API: черновик

Три запроса, которые нужны функции. Формат данных JSON, даты в ISO 8601.

## 1. Получить статус задержки заказа

Используется в личном кабинете покупателя, чтобы показать ту же дату, что и в уведомлении.

`GET /api/v1/orders/{order_id}/delay-status`

Ответ `200 OK`:

```json
{
  "order_id": "203096f03d82e0dffbc41ebc2e2bcfb7",
  "is_delayed": true,
  "estimated_delivery_date": "2017-09-28",
  "new_estimated_date": "2017-10-09",
  "last_alert_type": "delivery_overdue"
}
```

Ошибки:
- `404 Not Found`: заказ не найден.

## 2. Создать уведомление о задержке

Вызывается плановой проверкой (UC-1), когда найдена задержка.

`POST /api/v1/delay-alerts`

Тело запроса:

```json
{
  "order_id": "203096f03d82e0dffbc41ebc2e2bcfb7",
  "alert_type": "delivery_overdue",
  "recipient_type": "customer",
  "channel": "email",
  "new_estimated_date": "2017-10-09"
}
```

Ответ `201 Created`:

```json
{
  "alert_id": 1024,
  "status": "pending",
  "created_at": "2017-09-29T09:00:00Z"
}
```

Ошибки:
- `400 Bad Request`: неизвестный `alert_type`, `recipient_type` или `channel`.
- `404 Not Found`: заказ не найден.
- `409 Conflict`: уведомление этого типа этому получателю по заказу уже создано (правило E1 из UC-1).

## 3. Список проблемных заказов для поддержки

`GET /api/v1/delay-alerts?alert_type=order_stuck&status=sent&page=1&page_size=50`

Ответ `200 OK`:

```json
{
  "page": 1,
  "page_size": 50,
  "total": 1728,
  "items": [
    {
      "alert_id": 2048,
      "order_id": "ee64d42b8cf066f35eac1cf57de1aa85",
      "order_status": "shipped",
      "estimated_delivery_date": "2018-06-28",
      "seller_id": "e9779976487b77c6d4ac45f75ec7afe9",
      "created_at": "2018-07-29T10:00:00Z"
    }
  ]
}
```

Идентификаторы и обещанные даты взяты из реальных заказов датасета, остальные значения (новая дата, `alert_id`, время создания) условные.
