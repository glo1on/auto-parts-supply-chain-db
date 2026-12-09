-- =====================================================================
-- Feature 3: List Suppliers for a Part
-- Author: Glory Ndubuisi Oluavu
--
-- Input:  p_part_id, the part to look up
-- Output: "Invalid part ID" if the part does not exist; otherwise the
--         supplier name and order date of every purchase order that
--         includes the part, sorted by date. If the part exists but was
--         never ordered: "No purchase orders found for this part"
-- =====================================================================
set serveroutput on;

create or replace procedure list_part_suppliers (
  p_part_id in part.part_id%type
) is
  v_count number;          -- used to check whether the part exists
  v_found number := 0;     -- number of purchase orders printed

  -- one join does the work: line items -> purchase orders -> suppliers
  cursor c_suppliers is
    select s.supplier_name, po.order_date
    from supplier s
    join purchase_order po on s.supplier_id = po.supplier_id
    join po_line_item li   on po.purchase_order_id = li.purchase_order_id
    where li.part_id = p_part_id
    order by po.order_date;
begin
  -- step 1: check that the part exists (count(*) never raises an exception)
  select count(*) into v_count
  from part
  where part_id = p_part_id;

  if v_count = 0 then
    dbms_output.put_line('Invalid part ID');
    return;
  end if;

  -- step 2: print the supplier name and order date for each matching order
  dbms_output.put_line('Suppliers for part ' || p_part_id || ':');
  for r in c_suppliers loop
    dbms_output.put_line('Supplier: ' || r.supplier_name ||
                         ', Order date: ' || to_char(r.order_date, 'DD-MON-YY'));
    v_found := v_found + 1;
  end loop;

  -- special case: the part exists but has never been ordered
  if v_found = 0 then
    dbms_output.put_line('No purchase orders found for this part');
  end if;
end;
/
show errors;
