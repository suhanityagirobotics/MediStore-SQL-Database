# MediStore — SQL Server Database Project

A relational database project for an online medical equipment store, built with **Microsoft SQL Server (T-SQL)**. The project demonstrates database design, data integrity, inventory workflows, transaction handling, and analytical queries.

> **Portfolio project:** This repository currently contains the complete project bundle as `MediStore_Project.zip`. Download and extract the archive to access the SQL scripts, ER diagrams, report, and presentation.

## Project highlights

- **Relational schema:** 9 connected tables covering customers, categories, suppliers, products, orders, order details, payments, and inventory activity.
- **Data integrity:** Primary and foreign keys, identity columns, unique constraints, CHECK constraints, and default values.
- **Performance:** Unique and non-unique indexes for common lookup and relationship paths.
- **SQL querying:** CRUD operations, filtering, sorting, aggregation, grouping, pagination, and multi-table joins.
- **Reusable database objects:** An order summary view, a scalar function to calculate order totals, and a stored procedure for placing orders.
- **Inventory automation:** A trigger that updates stock and records inventory movements when order details are inserted, updated, or deleted.
- **Transactional processing:** Validation, explicit transactions, error handling, and locking in the order-placement procedure.

## Technology

- Microsoft SQL Server
- T-SQL
- SQL Server Management Studio (SSMS) or Azure Data Studio

## Repository contents

After extracting `MediStore_Project.zip`, the project includes:

| File / folder | Purpose |
| --- | --- |
| `MediStore_Project.sql` | Complete database setup script |
| `scripts/` | Numbered scripts for running the project by topic |
| `ER_Diagram.png` / `ER_Diagram.svg` | Entity-relationship diagram |
| `MediStore_Project_Report_file.docx` | Project report |
| `MediStore_Presentation.pptx` | Project presentation |

### Numbered scripts

1. `01_create_database.sql` — database creation
2. `02_create_tables.sql` — table definitions and relationships
3. `03_create_indexes.sql` — indexes
4. `04_function_and_trigger.sql` — function and inventory trigger
5. `05_stored_procedure.sql` — order-placement procedure
6. `06_insert_data.sql` — sample data
7. `07_update_and_delete.sql` — data modification examples
8. `08_select_queries.sql` — selection and aggregation queries
9. `09_joins_and_view.sql` — joins and order summary view
10. `10_demos_and_checks.sql` — demonstrations and validation checks

## How to run

1. Download and extract `MediStore_Project.zip`.
2. Open SQL Server Management Studio or Azure Data Studio and connect to a SQL Server instance.
3. To run the complete setup, open `MediStore_Project.sql` and execute it.
4. Alternatively, execute the scripts in the numbered order shown above.
5. Run the demo and check script to review the database behaviour.

> **Important:** The full `MediStore_Project.sql` script drops and recreates the `MediStore_Project` database. Running it again can delete an existing database with that name. Use a disposable/local environment and back up any data you need before execution.

## Design notes

- Monetary values are represented in EUR.
- `OrderDetails.UnitPrice` stores the price at the time of sale.
- Inventory movements are recorded in `InventoryLog`; the log is used to trace stock changes.
- The trigger is designed to handle multi-row changes to order details.
- Some join examples intentionally include customers without orders and categories without products to demonstrate outer joins.

## What this project demonstrates

This project goes beyond basic SELECT queries by combining relational modelling with database-side business rules. In particular, the inventory trigger and transactional order-placement procedure demonstrate how database logic can help maintain consistency across related tables.

---

**Author:** Suhani Tyagi  
**Area:** Applied Artificial Intelligence | Database Systems  
