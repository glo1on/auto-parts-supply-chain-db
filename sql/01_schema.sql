-- Auto Part Supply Chain Database: schema and sample data (Oracle)
-- IS 420 Database Application Development, team project, Fall 2026
-- Running this file drops and rebuilds everything, so the database can be reset to a clean state.

drop table message cascade constraints;
drop table bom cascade constraints;
drop table po_line_item cascade constraints;
drop table inventory cascade constraints;
drop table supplier_part cascade constraints;
drop table purchase_order cascade constraints;
drop table part cascade constraints;
drop table warehouse cascade constraints;
drop table supplier cascade constraints;
drop sequence po_seq;
drop sequence inv_seq;
drop sequence msg_seq;

-- sequences start after the sample rows below
create sequence po_seq  start with 4 increment by 1;
create sequence inv_seq start with 7 increment by 1;
create sequence msg_seq start with 4 increment by 1;

create table supplier (
  supplier_id   int,
  supplier_name varchar(50),
  contact_name  varchar(50),
  phone         varchar(20),
  email         varchar(50),
  country       varchar(30),
  rating        number,
  primary key (supplier_id)
);

create table part (
  part_id       int,
  part_name     varchar(50),
  description   varchar(100),
  unit_price    number,
  reorder_level number,
  primary key (part_id)
);

-- bill of materials: a parent part is built from child parts
create table bom (
  bill_id        int,
  parent_part_id int,
  child_part_id  int,
  quantity       number,
  primary key (bill_id),
  foreign key (parent_part_id) references part(part_id),
  foreign key (child_part_id)  references part(part_id)
);

create table warehouse (
  warehouse_id   int,
  warehouse_name varchar(50),
  address        varchar(100),
  location       varchar(30),
  primary key (warehouse_id)
);

create table supplier_part (
  supplier_id    int,
  part_id        int,
  unit_cost      number,
  lead_time_days number,
  primary key (supplier_id, part_id),
  foreign key (supplier_id) references supplier(supplier_id),
  foreign key (part_id)     references part(part_id)
);

-- status: 1 ordered, 2 shipped, 3 arrived, 4 canceled
create table purchase_order (
  purchase_order_id int,
  supplier_id       int,
  warehouse_id      int,
  order_date        date,
  target_date       date,
  delivery_date     date,
  status            int,
  shipping_cost     number,
  total_cost        number,
  primary key (purchase_order_id),
  foreign key (supplier_id)  references supplier(supplier_id),
  foreign key (warehouse_id) references warehouse(warehouse_id)
);

create table po_line_item (
  purchase_order_id int,
  line_no           int,
  part_id           int,
  quantity          number,
  unit_price        number,
  primary key (purchase_order_id, line_no),
  foreign key (purchase_order_id) references purchase_order(purchase_order_id),
  foreign key (part_id)           references part(part_id)
);

create table inventory (
  inventory_id int,
  warehouse_id int,
  part_id      int,
  quantity     number,
  last_updated date,
  primary key (inventory_id),
  foreign key (warehouse_id) references warehouse(warehouse_id),
  foreign key (part_id)      references part(part_id)
);

-- notifications sent to each warehouse
create table message (
  message_id   int,
  warehouse_id int,
  message_time timestamp,
  message_body varchar(255),
  primary key (message_id),
  foreign key (warehouse_id) references warehouse(warehouse_id)
);

-- ---------------------------------------------------------------
-- Sample data
-- ---------------------------------------------------------------
insert into supplier values (1, 'Acme Industrial',    'Dana Lee',    '410-555-0101', 'dana@acme.com',        'USA', 4.8);
insert into supplier values (2, 'Baltimore Parts Co', 'Marcus Reed', '410-555-0102', 'marcus@bpc.com',       'USA', 4.5);
insert into supplier values (3, 'Chesapeake Supply',  'Priya Shah',  '410-555-0103', 'priya@chesapeake.com', 'USA', 4.9);

insert into part values (1, 'Hex Bolt',       'Steel hex bolt 10mm',    0.25, 100);
insert into part values (2, 'Steel Washer',   'Flat steel washer 10mm', 0.10, 200);
insert into part values (3, 'Hydraulic Pump', 'Small hydraulic pump',   400,  5);
insert into part values (4, 'Drive Belt',     'Rubber drive belt',      15,   20);
insert into part values (5, 'Gasket',         'Rubber gasket',          2,    50);

insert into bom values (1, 3, 1, 4);
insert into bom values (2, 3, 2, 4);
insert into bom values (3, 3, 5, 2);

insert into warehouse values (1, 'Baltimore Central', '100 Harbor St', 'Baltimore');
insert into warehouse values (2, 'Columbia Depot',    '200 Route 29',  'Columbia');
insert into warehouse values (3, 'Towson Annex',      '300 York Rd',   'Towson');

insert into supplier_part values (1, 1, 0.10, 7);
insert into supplier_part values (1, 2, 0.05, 7);
insert into supplier_part values (1, 4, 9,    10);
insert into supplier_part values (2, 2, 0.06, 5);
insert into supplier_part values (2, 3, 250,  14);
insert into supplier_part values (3, 3, 240,  21);
insert into supplier_part values (3, 4, 8,    10);

insert into purchase_order values (1, 1, 1, date '2026-09-01', date '2026-09-10', date '2026-09-09', 3, 20, 120);
insert into purchase_order values (2, 2, 2, date '2026-09-15', date '2026-09-25', null,              1, 50, 1062);
insert into purchase_order values (3, 3, 1, date '2026-10-01', date '2026-10-15', null,              2, 35, 755);

insert into po_line_item values (1, 1, 1, 500,  0.10);
insert into po_line_item values (1, 2, 2, 1000, 0.05);
insert into po_line_item values (2, 1, 2, 200,  0.06);
insert into po_line_item values (2, 2, 3, 4,    250);
insert into po_line_item values (3, 1, 3, 2,    240);
insert into po_line_item values (3, 2, 4, 30,   8);

insert into inventory values (1, 1, 1, 500, date '2026-09-09');
insert into inventory values (2, 1, 2, 150, date '2026-09-09');
insert into inventory values (3, 1, 3, 12,  date '2026-09-20');
insert into inventory values (4, 2, 1, 80,  date '2026-09-05');
insert into inventory values (5, 2, 4, 40,  date '2026-09-05');
insert into inventory values (6, 3, 2, 300, date '2026-09-12');

insert into message values (1, 1, timestamp '2026-09-01 09:00:00', 'A order with ID 1 has been created on 01-SEP-26');
insert into message values (2, 1, timestamp '2026-09-09 14:30:00', 'Order 1 has arrived, inventory updated!');
insert into message values (3, 2, timestamp '2026-09-15 10:15:00', 'A order with ID 2 has been created on 15-SEP-26');

commit;
