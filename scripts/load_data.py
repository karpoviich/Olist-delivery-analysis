"""Загружает CSV-файлы датасета Olist в базу SQLite (olist.db).

Запуск: python scripts/load_data.py путь/к/папке/с/csv
"""
import csv
import sqlite3
import sys
from pathlib import Path

TABLES = {
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
    "customers": "olist_customers_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "products": "olist_products_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
}


def main() -> None:
    src = Path(sys.argv[1] if len(sys.argv) > 1 else "data")
    db = sqlite3.connect("olist.db")
    for table, filename in TABLES.items():
        with open(src / filename, encoding="utf-8", newline="") as f:
            reader = csv.reader(f)
            header = next(reader)
            db.execute(f"DROP TABLE IF EXISTS {table}")
            db.execute(f"CREATE TABLE {table} ({', '.join(header)})")
            marks = ", ".join("?" * len(header))
            rows = ([v if v != "" else None for v in row] for row in reader)
            db.executemany(f"INSERT INTO {table} VALUES ({marks})", rows)
        count = db.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        print(f"{table}: {count} строк")
    db.commit()
    db.close()


if __name__ == "__main__":
    main()
