-- Проверка изменений БД после автотестов
-- Действия: регистрация, оформление заказа, добавление комментария.
--
-- Подставьте фактические значения из автотеста:
-- :user_email, :user_name, :order_id, :user_id, :order_total, :comment_id, :entity_id, :comment_text, и т.д.

/* =========================================================
   1) РЕГИСТРАЦИЯ ПОЛЬЗОВАТЕЛЯ
   Таблицы (пример): users, user_profiles
   ========================================================= */

-- 1.1 Запись появилась в users
SELECT COUNT(*) AS user_count
FROM users
WHERE email = :user_email;

-- 1.2 Поля заполнены корректно (сравнение с ожидаемыми значениями)
SELECT id, email, full_name, status, created_at
FROM users
WHERE email = :user_email
  AND full_name = :user_name
  AND status = 'active';

-- 1.3 Доп. проверка: профиль создан и связан с users
SELECT COUNT(*) AS profile_count
FROM user_profiles up
JOIN users u ON u.id = up.user_id
WHERE u.email = :user_email
  AND up.phone = :expected_phone;

-- 1.4 Каскад: при удалении user удаляется профиль (ON DELETE CASCADE)
-- Выполнять в транзакции, затем ROLLBACK, чтобы не портить данные.
BEGIN;

INSERT INTO users (email, full_name, status, created_at)
VALUES ('cascade_reg_test@example.com', 'Cascade Reg Test', 'active', CURRENT_TIMESTAMP);

INSERT INTO user_profiles (user_id, phone)
SELECT id, '+10000000000'
FROM users
WHERE email = 'cascade_reg_test@example.com';

DELETE FROM users
WHERE email = 'cascade_reg_test@example.com';

SELECT COUNT(*) AS orphan_profiles_after_user_delete
FROM user_profiles
WHERE phone = '+10000000000';

ROLLBACK;


/* =========================================================
   2) ОФОРМЛЕНИЕ ЗАКАЗА
   Таблицы (пример): orders, order_items
   ========================================================= */

-- 2.1 Запись появилась в orders
SELECT COUNT(*) AS order_count
FROM orders
WHERE id = :order_id;

-- 2.2 Поля заказа заполнены корректно
SELECT id, user_id, status, total_amount, created_at
FROM orders
WHERE id = :order_id
  AND user_id = :user_id
  AND status = 'created'
  AND total_amount = :order_total;

-- 2.3 Есть строки заказа (позиции)
SELECT COUNT(*) AS order_items_count
FROM order_items
WHERE order_id = :order_id;

-- 2.4 Поля позиции заказа корректны
SELECT id, order_id, product_id, quantity, price
FROM order_items
WHERE order_id = :order_id
  AND product_id = :product_id
  AND quantity = :expected_qty
  AND price = :expected_price;

-- 2.5 Каскад: удаление заказа удаляет order_items
BEGIN;

INSERT INTO orders (id, user_id, status, total_amount, created_at)
VALUES (:cascade_order_id, :user_id, 'created', 100.00, CURRENT_TIMESTAMP);

INSERT INTO order_items (order_id, product_id, quantity, price)
VALUES (:cascade_order_id, :product_id, 1, 100.00);

DELETE FROM orders
WHERE id = :cascade_order_id;

SELECT COUNT(*) AS orphan_order_items_after_order_delete
FROM order_items
WHERE order_id = :cascade_order_id;

ROLLBACK;


/* =========================================================
   3) ДОБАВЛЕНИЕ КОММЕНТАРИЯ
   Таблицы (пример): comments, posts
   ========================================================= */

-- 3.1 Запись появилась в comments
SELECT COUNT(*) AS comment_count
FROM comments
WHERE id = :comment_id;

-- 3.2 Поля комментария корректны
SELECT id, user_id, post_id, body, created_at
FROM comments
WHERE id = :comment_id
  AND user_id = :user_id
  AND post_id = :post_id
  AND body = :comment_text;

-- 3.3 Проверка связи комментария с постом и пользователем
SELECT COUNT(*) AS linked_comment_count
FROM comments c
JOIN users u ON u.id = c.user_id
JOIN posts p ON p.id = c.post_id
WHERE c.id = :comment_id;

-- 3.4 Каскад: удаление поста удаляет его комментарии
BEGIN;

INSERT INTO posts (id, user_id, title, body, created_at)
VALUES (:cascade_post_id, :user_id, 'Cascade post test', 'Cascade post body', CURRENT_TIMESTAMP);

INSERT INTO comments (id, user_id, post_id, body, created_at)
VALUES (:cascade_comment_id, :user_id, :cascade_post_id, 'Cascade comment test', CURRENT_TIMESTAMP);

DELETE FROM posts
WHERE id = :cascade_post_id;

SELECT COUNT(*) AS orphan_comments_after_post_delete
FROM comments
WHERE id = :cascade_comment_id;

ROLLBACK;


/* =========================================================
   4) ИТОГОВЫЙ ЧЕК-ЛИСТ РУЧНОЙ ПРОВЕРКИ В SQL IDE
   =========================================================
   1. Запустите автотесты.
   2. Возьмите фактические test data (id/email/суммы/тексты).
   3. Подставьте параметры в запросы выше.
   4. Убедитесь, что:
      - COUNT(*) для созданных сущностей = 1 (или ожидаемое значение);
      - SELECT с фильтрами по ожидаемым полям возвращает строку;
      - orphan_* проверки после DELETE дают 0.
*/
