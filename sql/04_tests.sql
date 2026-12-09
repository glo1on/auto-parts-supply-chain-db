-- =====================================================================
-- Test script for Features 3 and 8
-- Run 01_schema.sql first so the database starts clean, then this file.
-- Feature 8 cases change the data, so run them in order.
-- =====================================================================
set serveroutput on;

-- ---------------- Feature 3: List Suppliers for a Part ----------------

-- Normal: part 3 (Hydraulic Pump) is on two orders
-- Expected: Baltimore Parts Co, 15-SEP-26 / Chesapeake Supply, 01-OCT-26
exec list_part_suppliers(3);

-- Normal: part 4 (Drive Belt), one order
-- Expected: Chesapeake Supply, 01-OCT-26
exec list_part_suppliers(4);

-- Normal: part 1 (Hex Bolt)
-- Expected: Acme Industrial, 01-SEP-26
exec list_part_suppliers(1);

-- Special: part 5 (Gasket) exists but was never ordered
-- Expected: No purchase orders found for this part
exec list_part_suppliers(5);

-- Special: part 99 does not exist
-- Expected: Invalid part ID
exec list_part_suppliers(99);

-- ---------------- Feature 8: Update Purchase Order Status ----------------

-- Before testing
select purchase_order_id, warehouse_id, status, delivery_date
from purchase_order order by purchase_order_id;

-- Shipped: order 2 -> status 2
-- Expected: order 2 status = 2; message 4 for warehouse 2 "Order 2 has been shipped!"
exec update_po_status(2, 2, date '2026-10-12');
select purchase_order_id, status from purchase_order where purchase_order_id = 2;
select * from message where message_id >= 4 order by message_id;

-- Arrived: order 3 -> status 3
-- Expected: order 3 status = 3, delivery_date = 14-OCT-26;
--           inventory 7 (Hydraulic Pump, wh 1, qty 2) and 8 (Drive Belt, wh 1, qty 30);
--           message 5 for warehouse 1 "Order 3 has arrived, inventory updated!"
exec update_po_status(3, 3, date '2026-10-14');
select purchase_order_id, status, delivery_date from purchase_order where purchase_order_id = 3;
select * from inventory where inventory_id >= 7 order by inventory_id;
select * from message where message_id >= 4 order by message_id;

-- Canceled: order 2 -> status 4
-- Expected: order 2 status = 4; message 6 for warehouse 2 "Order 2 has been canceled!"
exec update_po_status(2, 4, date '2026-10-13');
select purchase_order_id, status from purchase_order where purchase_order_id = 2;
select * from message where message_id >= 4 order by message_id;

-- Special: order 99 does not exist -> Invalid order ID (nothing changes)
exec update_po_status(99, 2, date '2026-10-12');

-- Special: status 7 is not valid -> Invalid status (nothing changes)
exec update_po_status(1, 7, date '2026-10-12');

-- Special: order 3 marked arrived again -> Order 3 already has status 3 (no duplicate inventory)
exec update_po_status(3, 3, date '2026-10-15');
select * from inventory where inventory_id >= 7 order by inventory_id;

rollback;
