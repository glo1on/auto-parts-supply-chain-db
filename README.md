# Auto Part Supply Chain Database

An Oracle database and PL/SQL application that runs the supply chain for an auto parts business: suppliers, parts, multi-level bills of materials, warehouses, inventory, purchase orders and warehouse notifications.

Team project for **IS 420: Database Application Development** at UMBC (Fall 2026). Our team designed the schema together and built 10 features as stored procedures. This repo has the shared schema and the two features I wrote.

## What the system does

| # | Feature | What it does |
|---|---|---|
| 1 | Find warehouses with available parts | Search a part by name and list every warehouse with enough stock |
| 2 | Print all subparts | Walk the bill of materials recursively and print every component under a part |
| **3** | **List suppliers for a part** *(mine)* | **Show every supplier and order date for purchase orders that included a part** |
| 4 | Purchase order total | List an order's parts, compute total cost with shipping, and save it |
| 5 | Orders by supplier and date range | List a supplier's orders in a time window with their parts |
| 6 | Lowest-level subparts | Recursively break a part into its base components and compute quantities needed |
| 7 | Place a purchase order | Create an order with up to 5 parts passed as a VARRAY, skip invalid parts, notify the warehouse |
| **8** | **Update purchase order status** *(I led this one)* | **Ship, receive or cancel an order. On arrival, add the parts to warehouse inventory, record the delivery date and notify the warehouse** |
| 9 | Supplier performance | Calculate each supplier's delivery and on-time delivery rates |
| 10 | Low stock alerts | Flag parts below a threshold at each warehouse and name the last supplier to reorder from |

## Data model

```mermaid
erDiagram
    SUPPLIER ||--o{ SUPPLIER_PART : supplies
    PART ||--o{ SUPPLIER_PART : "is supplied by"
    PART ||--o{ BOM : "is parent in"
    PART ||--o{ BOM : "is child in"
    SUPPLIER ||--o{ PURCHASE_ORDER : receives
    WAREHOUSE ||--o{ PURCHASE_ORDER : "delivers to"
    PURCHASE_ORDER ||--|{ PO_LINE_ITEM : contains
    PART ||--o{ PO_LINE_ITEM : "is ordered in"
    WAREHOUSE ||--o{ INVENTORY : stores
    PART ||--o{ INVENTORY : "is stocked as"
    WAREHOUSE ||--o{ MESSAGE : "is notified by"
```

Purchase order status is a lifecycle: **1 ordered → 2 shipped → 3 arrived**, or **4 canceled**.

## My features

### Feature 3: List suppliers for a part

[`sql/02_list_part_suppliers.sql`](sql/02_list_part_suppliers.sql)

**Problem:** to answer "who have we bought this part from, and when?" you'd have to trace line items back to their orders and then to each supplier by hand.

**Solution:** `list_part_suppliers(p_part_id)` checks the part exists, then one cursor joins `PO_LINE_ITEM → PURCHASE_ORDER → SUPPLIER` and prints each supplier and order date, sorted by date. It handles an invalid part ID and a part that's never been ordered.

### Feature 8: Update purchase order status

[`sql/03_update_po_status.sql`](sql/03_update_po_status.sql)

**Problem:** updating an order by hand means changing its status, recording the delivery date, adding the received parts to inventory, and messaging the warehouse, across four tables. Miss one and the data stops matching.

**Solution:** `update_po_status(p_order_id, p_status, p_date)` does all of it in one call:

- **Shipped (2):** updates the status and messages the warehouse
- **Arrived (3):** inserts an inventory row for every line item at the order's warehouse, sets the delivery date, and messages the warehouse
- **Canceled (4):** updates the status and messages the warehouse

I added two guards beyond the assignment spec, because they protect the data:

- A status outside 1 to 4 is rejected before anything changes.
- Setting an order to the status it already has is blocked. Without this, marking an order "arrived" twice would add its parts to inventory twice.

## Run it

Built for Oracle (we used SQL Developer). Run the files in order:

```sql
@sql/01_schema.sql                 -- drop, create and load sample data (also resets the database)
@sql/02_list_part_suppliers.sql
@sql/03_update_po_status.sql
@sql/04_tests.sql                  -- normal and special cases with expected output in comments
```

The test script ends with a `rollback`, so it can be run again without resetting.

### Expected test results

| Test | Result |
|---|---|
| `list_part_suppliers(3)` | Baltimore Parts Co, 15-SEP-26 / Chesapeake Supply, 01-OCT-26 |
| `list_part_suppliers(5)` | No purchase orders found for this part |
| `list_part_suppliers(99)` | Invalid part ID |
| `update_po_status(2, 2, ...)` | Order 2 shipped, message sent to warehouse 2 |
| `update_po_status(3, 3, ...)` | Order 3 arrived: 2 inventory rows added at warehouse 1, delivery date set, message sent |
| `update_po_status(2, 4, ...)` | Order 2 canceled, message sent |
| `update_po_status(99, 2, ...)` | Invalid order ID |
| `update_po_status(1, 7, ...)` | Invalid status |
| `update_po_status(3, 3, ...)` again | Order 3 already has status 3, no duplicate inventory |

## My role on the team

- Wrote Feature 3 and led Feature 8
- Wrote the drop and create scripts that reset the database to a clean state
- Drafted feature test cases, and helped with integration testing on the combined master script
- Presented my features in our final presentation

## Changes from the submitted version

In the combined master script, Feature 8 still called `message_seq` and `inventory_seq` from my standalone test file, while the shared schema named them `msg_seq` and `inv_seq`. That only worked on databases where the old sequences still existed. This version uses the shared schema's sequences, and it also fills `inventory.last_updated` with the arrival date.

**Concepts:** PL/SQL stored procedures, explicit cursors, `%TYPE` anchoring, sequences, input validation, multi-table transactions, recursive queries over a bill of materials (team features), VARRAYs and object types (team feature).
