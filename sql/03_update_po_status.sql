-- =====================================================================
-- Feature 8: Update Purchase Order Status (group feature, I led it)
-- Author: Glory Ndubuisi Oluavu
--
-- Input:  p_order_id  the purchase order to update
--         p_status    new status (1 ordered, 2 shipped, 3 arrived, 4 canceled)
--         p_date      date of the update (used as delivery_date on arrival)
-- Output: "Invalid order ID" if the order does not exist; otherwise the
--         status is updated and, depending on the new status:
--           2 -> message "Order X has been shipped!"
--           3 -> one inventory row per line item at the order's warehouse,
--                delivery_date set, message "Order X has arrived, inventory updated!"
--           4 -> message "Order X has been canceled!"
-- Extra guards I added beyond the spec:
--   - a status outside 1 to 4 prints "Invalid status" and changes nothing
--   - setting the same status twice is blocked, so an order marked
--     "arrived" twice can't add its inventory twice
-- =====================================================================
set serveroutput on;

create or replace procedure update_po_status (
  p_order_id in number,
  p_status   in number,
  p_date     in date
) is
  -- line items of this order, used when the order arrives
  cursor c_items is
    select part_id, quantity
    from po_line_item
    where purchase_order_id = p_order_id
    order by part_id;

  v_count      number;                                -- does the order exist?
  v_wh         purchase_order.warehouse_id%type;      -- order's warehouse
  v_old_status purchase_order.status%type;            -- status before update
begin
  -- step 1: check that the purchase order exists
  select count(*) into v_count
  from purchase_order
  where purchase_order_id = p_order_id;

  if v_count = 0 then
    dbms_output.put_line('Invalid order ID');
    return;
  end if;

  -- guard: only statuses 1 to 4 are valid
  if p_status is null or p_status not in (1, 2, 3, 4) then
    dbms_output.put_line('Invalid status');
    return;
  end if;

  -- get the warehouse (needed for messages and inventory) and current status
  select warehouse_id, status into v_wh, v_old_status
  from purchase_order
  where purchase_order_id = p_order_id;

  -- guard: same status again
  if v_old_status = p_status then
    dbms_output.put_line('Order ' || p_order_id || ' already has status ' || p_status);
    return;
  end if;

  -- step 2: update the order status
  update purchase_order
  set status = p_status
  where purchase_order_id = p_order_id;

  if p_status = 2 then
    -- step 3: shipped -> notify the warehouse
    insert into message (message_id, warehouse_id, message_time, message_body)
    values (msg_seq.nextval, v_wh, systimestamp,
            'Order ' || p_order_id || ' has been shipped!');

  elsif p_status = 3 then
    -- step 4a: arrived -> add each line item to the warehouse's inventory
    for r in c_items loop
      insert into inventory (inventory_id, part_id, warehouse_id, quantity, last_updated)
      values (inv_seq.nextval, r.part_id, v_wh, r.quantity, p_date);
    end loop;

    -- step 4b: record the delivery date
    update purchase_order
    set delivery_date = p_date
    where purchase_order_id = p_order_id;

    -- step 4c: notify the warehouse
    insert into message (message_id, warehouse_id, message_time, message_body)
    values (msg_seq.nextval, v_wh, systimestamp,
            'Order ' || p_order_id || ' has arrived, inventory updated!');

  elsif p_status = 4 then
    -- step 5: canceled -> notify the warehouse
    insert into message (message_id, warehouse_id, message_time, message_body)
    values (msg_seq.nextval, v_wh, systimestamp,
            'Order ' || p_order_id || ' has been canceled!');
  end if;

  dbms_output.put_line('Order ' || p_order_id || ' status updated to ' || p_status);
end;
/
show errors;
