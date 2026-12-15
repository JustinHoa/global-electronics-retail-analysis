# Global Electronics Retailer: Sales Analysis

Analysis of five years of sales from a multinational electronics retailer, using **PostgreSQL** for data validation and analysis and **Power BI** for the dashboard.

**The question:** revenue grew 2.6 times between 2016 and 2019, then halved in 2020. What changed, and where should the business act first?

![Sales overview dashboard](images/01_sales_overview.png)

## Key findings

| Revenue | Gross margin | Orders | Average order value | Active customers |
|:---:|:---:|:---:|:---:|:---:|
| $55.76M | 58.58% | 26,326 | $2,118 | 11,887 |

*January 1, 2016 to February 20, 2021*

1. **The sustained decline began in May 2020.** January and February were still about 6% above the previous year. From May to December, monthly revenue was 45% to 85% lower. Full-year revenue fell 49.1%, from $18.26M to $9.29M.
2. **The business lost both new and existing customers.** New customers fell 67% (2,832 to 947). Only 28.5% of 2019 customers bought again in 2020, compared with 46.6% the year before.
3. **The best sellers earn below-average margins.** Desktops bring in 51% of Computers revenue at a 56.8% margin. Monitors and projectors reach 62.6%.
4. **Store rankings depend on the metric.** France has the lowest revenue per store ($176K) because its stores are small, but ranks third of eight countries per square meter ($514). Australia ($289) and the Netherlands ($325) are the weakest per square meter.
5. **Online is gaining share.** It grew from 16.8% of revenue in 2016 to 22.3% in 2020, while average online delivery time fell from 7.3 to 4.0 days.

## Recommendations

| Priority | Action | Metric to track |
|---|---|---|
| High | Run a win-back campaign for the 4,644 customers who bought in 2019 but not in 2020 | Year-over-year retention |
| High | Confirm whether the March–April transactions are missing (see [Data limitations](#data-limitations)) before planning around seasonality | Data completeness |
| Medium | Bundle monitors and projectors with desktops | Gross margin on desktop orders |
| Medium | Review store performance in Australia and the Netherlands | Revenue per square meter |

For the full analysis, see the [nine-page report (PDF, in Vietnamese)](Bao%20cao%20phan%20tich%20Global%20Electronics%20Retailer.pdf).

## Dashboard

The report has four pages. Open [dashboard.pbix](visualization/dashboard.pbix) in Power BI Desktop, or view the [PDF version](visualization/dashboard.pdf).

<details>
<summary><b>Product performance</b></summary>

![Product performance](images/02_product_performance.png)
</details>

<details>
<summary><b>Store analysis</b></summary>

![Store analysis](images/03_store_analysis.png)
</details>

<details>
<summary><b>Customer insight</b></summary>

![Customer insight](images/04_customer_insight.png)
</details>

## Data

Source: [Global Electronics Retailers](https://www.kaggle.com/datasets/bhavikjikadara/global-electronics-retailers) on Kaggle.

| Table | Rows | Description |
|---|---:|---|
| `sales` | 62,884 | One row per order line |
| `customers` | 15,266 | Demographics and location |
| `products` | 2,517 | Brand, category, unit cost and unit price |
| `stores` | 67 | 66 physical stores, plus `storekey = 0` for online |
| `exchange_rates` | 11,215 | Daily rates by currency |

```mermaid
erDiagram
    customers ||--o{ sales : customerkey
    products ||--o{ sales : productkey
    stores ||--o{ sales : storekey
    exchange_rates ||--o{ sales : "date, currency"
```

## How it works

1. **Load:** Python downloads the CSV files and loads them into PostgreSQL.
2. **Validate:** [explore.sql](src/explore.sql) checks for duplicate keys and orphan records, then adds primary and foreign keys.
3. **Clean:** [clean.sql](src/clean.sql) checks nulls and value ranges, and converts prices from text to numeric.
4. **Analyze:** [analyst.sql](src/analyst.sql) calculates KPIs, growth, margins, store efficiency and retention, using CTEs, window functions and `ROLLUP`.
5. **Visualize:** Power BI uses a star schema with a date table and DAX measures. It reads the CSV files directly, and its headline KPIs match the SQL results.

Comments in the SQL files are in Vietnamese.

## Run it yourself

You need Python 3 and PostgreSQL 16 or later. The SQL was tested on PostgreSQL 18.

```bash
git clone https://github.com/JustinHoa/global-electronics-retail-analysis.git
cd global-electronics-retail-analysis
pip install -r requirements.txt
```

1. Create an empty database named `global_electronics`.
2. Copy `.env.example` to `.env` and enter your database credentials.
3. Download and load the data:

   ```bash
   python download_data.py
   python ingest_data_to_sql.py
   ```

4. Run the SQL files in this order:

   ```bash
   psql -U postgres -d global_electronics -f src/explore.sql
   psql -U postgres -d global_electronics -f src/clean.sql
   psql -U postgres -d global_electronics -f src/analyst.sql
   ```

To reload the data later, recreate the database first, because the foreign keys prevent the tables from being replaced.

To refresh the Power BI report, change the CSV paths under **Transform data > Data source settings**. They currently point to `D:\GlobalElectronicsRetail\data`.

## Data limitations

- **Missing period:** no orders exist from about March 18 to April 23 in any year from 2016 to 2020, in any country or channel. This looks like a data gap, so March and April should not be read as a seasonal low.
- **Partial year:** 2021 covers only 51 days and is not comparable with full years.
- **New customers in 2016:** every customer counts as new that year because the data starts then.
- **Stores:** 9 of the 66 physical stores have no sales, and 5 others stopped selling before 2020. The dashboard's "Total Offline Store" card counts only the 57 stores with sales.
- **Delivery time:** delivery dates exist only for online orders.
- **Revenue:** calculated as quantity × USD list price, without currency conversion. Operating costs are not available, so profit means gross profit.
- **Cause of the decline:** the timing matches the COVID-19 pandemic, but this data alone cannot prove the cause.
