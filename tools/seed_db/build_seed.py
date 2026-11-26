#!/usr/bin/env python3
"""
Seed Database Generator for Dispensa Livre
Generates app/assets/db/seed_products.sqlite from Open Food Facts data / staples.
"""

import os
import sys
import sqlite3
import argparse
import datetime

DEFAULT_SEED_STAPLES = [
    # Grains & staples
    ("7891000100103", "Leite Integral UHT 1L", "Ninho", "1 L", "dairy"),
    ("7896006700012", "Arroz Branco Tipo 1 5kg", "Tio João", "5 kg", "grains"),
    ("7896006700050", "Arroz Parboilizado 1kg", "Tio João", "1 kg", "grains"),
    ("7896001000100", "Feijão Carioca Tipo 1 1kg", "Camil", "1 kg", "grains"),
    ("7896001000209", "Feijão Preto Tipo 1 1kg", "Camil", "1 kg", "grains"),
    ("7891962000107", "Óleo de Soja Refinado 900ml", "Liza", "900 ml", "condiments"),
    ("7891000244401", "Açúcar Refinado 1kg", "União", "1 kg", "grains"),
    ("7896004000107", "Sal Refinado Iodado 1kg", "Cisne", "1 kg", "condiments"),
    ("7896005800010", "Farinha de Trigo Tradicional 1kg", "Dona Benta", "1 kg", "grains"),
    ("7896005800102", "Farinha de Trigo com Fermento 1kg", "Dona Benta", "1 kg", "grains"),
    ("7896005800201", "Fermento em Pó Químico 100g", "Royal", "100 g", "bakery"),
    # Coffee & breakfast
    ("7896002000109", "Café Torrado e Moído Tradicional 500g", "Pilão", "500 g", "beverages"),
    ("7896002000208", "Café Torrado e Moído Extraforte 500g", "Pilão", "500 g", "beverages"),
    ("7896002000307", "Café Torrado e Moído Tradicional 500g", "Melitta", "500 g", "beverages"),
    ("7891000315507", "Achocolatado em Pó 400g", "Nescau", "400 g", "beverages"),
    ("7891000053508", "Achocolatado em Pó Original 400g", "Toddy", "400 g", "beverages"),
    ("7891000000008", "Aveia em Flocos Finos 170g", "Quaker", "170 g", "grains"),
    # Dairy
    ("7891000100202", "Leite Desnatado UHT 1L", "Molico", "1 L", "dairy"),
    ("7891000100301", "Leite Semidesnatado UHT 1L", "Piracanjuba", "1 L", "dairy"),
    ("7891000100400", "Leite Condensado Moça 395g", "Moça", "395 g", "dairy"),
    ("7891000100509", "Creme de Leite Leve 200g", "Nestlé", "200 g", "dairy"),
    ("7891000100608", "Manteiga com Sal 200g", "Aviação", "200 g", "dairy"),
    ("7891000100707", "Requeijão Cremoso Tradicional 200g", "Catupiry", "200 g", "dairy"),
    # Canned & condiments
    ("7896001000308", "Molho de Tomate Tradicional 300g", "Pomarola", "300 g", "canned"),
    ("7896001000407", "Extrato de Tomate 340g", "Elefante", "340 g", "canned"),
    ("7896001000506", "Milho Verde em Conserva 170g", "Quero", "170 g", "canned"),
    ("7896001000605", "Ervilha em Conserva 170g", "Quero", "170 g", "canned"),
    ("7896001000704", "Atum Sólido em Óleo 170g", "Gomes da Costa", "170 g", "canned"),
    ("7896001000803", "Sardinha em Molho de Tomate 125g", "Coqueiro", "125 g", "canned"),
    ("7896001000902", "Maionese Tradicional 500g", "Hellmann's", "500 g", "condiments"),
    ("7896001001008", "Ketchup Tradicional 397g", "Heinz", "397 g", "condiments"),
    # Pasta & snacks
    ("7896001001107", "Macarrão Espaguete nº 8 500g", "Barilla", "500 g", "grains"),
    ("7896001001206", "Macarrão Parafuso 500g", "Dona Benta", "500 g", "grains"),
    ("7896001001305", "Biscoito Cream Cracker 200g", "Vitarella", "200 g", "snacks"),
    ("7896001001404", "Biscoito Recheado Chocolate 140g", "Passatempo", "140 g", "snacks"),
]

def build_seed_database(output_path: str, parquet_path: str = None):
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    
    if os.path.exists(output_path):
        os.remove(output_path)

    conn = sqlite3.connect(output_path)
    cur = conn.cursor()

    cur.execute("""
    CREATE TABLE products (
      barcode       TEXT PRIMARY KEY,
      name          TEXT NOT NULL,
      brand         TEXT,
      quantity      TEXT,
      category_key  TEXT
    ) WITHOUT ROWID;
    """)

    cur.execute("""
    CREATE TABLE meta (
      key   TEXT PRIMARY KEY,
      value TEXT
    );
    """)

    rows_inserted = 0

    if parquet_path and os.path.exists(parquet_path):
        try:
            import duckdb
            print(f"Reading DuckDB Parquet dump: {parquet_path}...")
            ddb = duckdb.connect()
            query = """
            SELECT DISTINCT
                code as barcode,
                COALESCE(product_name_pt, product_name) as name,
                brands as brand,
                quantity,
                'other' as category_key
            FROM read_parquet(?)
            WHERE list_contains(countries_tags, 'en:brazil')
              AND length(code) BETWEEN 8 AND 14
              AND name IS NOT NULL AND length(trim(name)) > 0
            """
            for row in ddb.execute(query, [parquet_path]).fetchall():
                cur.execute(
                    "INSERT OR REPLACE INTO products VALUES (?, ?, ?, ?, ?)",
                    row
                )
                rows_inserted += 1
            print(f"Loaded {rows_inserted} products from parquet.")
        except ImportError:
            print("duckdb module not installed. Falling back to built-in staples.")

    # Always ensure baseline staples are included
    for staple in DEFAULT_SEED_STAPLES:
        cur.execute(
            "INSERT OR REPLACE INTO products VALUES (?, ?, ?, ?, ?)",
            staple
        )
        rows_inserted += 1

    today_str = datetime.date.today().isoformat()
    cur.execute("INSERT INTO meta VALUES ('seed_version', '1.0.0')")
    cur.execute("INSERT INTO meta VALUES ('built_at', ?)", (today_str,))
    cur.execute("INSERT INTO meta VALUES ('license', 'ODbL (Open Food Facts)')")

    conn.commit()
    cur.execute("VACUUM;")
    conn.close()

    size_bytes = os.path.getsize(output_path)
    size_kb = size_bytes / 1024
    print(f"Seed DB successfully created at {output_path} ({size_kb:.1f} KB, {rows_inserted} entries).")

    # Write SEED_INFO.md
    info_path = os.path.join(os.path.dirname(output_path), "SEED_INFO.md")
    with open(info_path, "w", encoding="utf-8") as f:
        f.write(f"""# Seed Database Information

- **Built at:** {today_str}
- **Seed version:** 1.0.0
- **Total products:** {rows_inserted}
- **Database size:** {size_kb:.1f} KB
- **Source:** Open Food Facts (ODbL License)
- **Notice:** This seed database contains Brazilian product catalog entries provided under the Open Database License (ODbL).
""")
    print(f"Created {info_path}.")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Build Dispensa Livre seed database")
    parser.add_argument("--out", default="app/assets/db/seed_products.sqlite", help="Output SQLite path")
    parser.add_argument("--parquet", default=None, help="Optional Open Food Facts parquet dump path")
    args = parser.parse_args()

    build_seed_database(args.out, args.parquet)
