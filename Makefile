

DB_HOST ?= localhost
DB_PORT ?= 3306
DB_USER ?= root
DB_PASS ?=
DB_NAME ?= tpch

SCALE   ?= 1

DBGEN_REPO  = https://github.com/electrum/tpch-dbgen.git
DBGEN_DIR   = tpch-dbgen
DBGEN       = $(DBGEN_DIR)/dbgen
DATA_DIR    = $(CURDIR)/data
SCHEMA_FILE = $(CURDIR)/tpch_schema.sql

MYSQL_PASS_FLAG = $(if $(DB_PASS),--password=$(DB_PASS),)
MYSQL = mysql -h$(DB_HOST) -P$(DB_PORT) -u$(DB_USER) $(MYSQL_PASS_FLAG) --local-infile=1

define load_table
	$(MYSQL) $(DB_NAME) -e "\
	  LOAD DATA LOCAL INFILE '$(DATA_DIR)/$(1).tbl' \
	  INTO TABLE $(1) \
	  FIELDS TERMINATED BY '|' \
	  LINES  TERMINATED BY '\n' \
	  ($(2), @dummy);"
endef

.PHONY: all download build generate schema load counts clean distclean

all: download build generate schema load counts

download: $(DBGEN_DIR)/.git

$(DBGEN_DIR)/.git:
	git clone --depth=1 $(DBGEN_REPO) $(DBGEN_DIR)

build: $(DBGEN)

$(DBGEN): $(DBGEN_DIR)/.git
	$(MAKE) -C $(DBGEN_DIR)

generate: $(DATA_DIR)/lineitem.tbl

$(DATA_DIR)/lineitem.tbl: $(DBGEN)
	mkdir -p $(DATA_DIR)
	cd $(DATA_DIR) && $(CURDIR)/$(DBGEN) -f -s $(SCALE)

schema: $(SCHEMA_FILE)
	$(MYSQL) < $(SCHEMA_FILE)
	@echo "[OK] Schema applied from $(SCHEMA_FILE)"

load: $(DATA_DIR)/lineitem.tbl
	@echo "[INFO] Loading region..."
	$(call load_table,region,\
	  r_regionkey, r_name, r_comment)

	@echo "[INFO] Loading nation..."
	$(call load_table,nation,\
	  n_nationkey, n_name, n_regionkey, n_comment)

	@echo "[INFO] Loading supplier..."
	$(call load_table,supplier,\
	  s_suppkey, s_name, s_address, s_nationkey, s_phone, s_acctbal, s_comment)

	@echo "[INFO] Loading customer..."
	$(call load_table,customer,\
	  c_custkey, c_name, c_address, c_nationkey, c_phone, c_acctbal, c_mktsegment, c_comment)

	@echo "[INFO] Loading part..."
	$(call load_table,part,\
	  p_partkey, p_name, p_mfgr, p_brand, p_type, p_size, p_container, p_retailprice, p_comment)

	@echo "[INFO] Loading partsupp..."
	$(call load_table,partsupp,\
	  ps_partkey, ps_suppkey, ps_availqty, ps_supplycost, ps_comment)

	@echo "[INFO] Loading orders..."
	$(call load_table,orders,\
	  o_orderkey, o_custkey, o_orderstatus, o_totalprice, o_orderdate, o_orderpriority, o_clerk, o_shippriority, o_comment)

	@echo "[INFO] Loading lineitem (largest table, may take several minutes)..."
	$(call load_table,lineitem,\
	  l_orderkey, l_partkey, l_suppkey, l_linenumber, l_quantity, l_extendedprice, l_discount, l_tax, l_returnflag, l_linestatus, l_shipdate, l_commitdate, l_receiptdate, l_shipinstruct, l_shipmode, l_comment)

	@echo "[OK] All tables loaded."

counts:
	@$(MYSQL) $(DB_NAME) -e "\
	  SELECT 'region'   AS table_name, COUNT(*) AS rows FROM region   UNION ALL \
	  SELECT 'nation',                  COUNT(*)          FROM nation   UNION ALL \
	  SELECT 'supplier',                COUNT(*)          FROM supplier UNION ALL \
	  SELECT 'customer',                COUNT(*)          FROM customer UNION ALL \
	  SELECT 'part',                    COUNT(*)          FROM part     UNION ALL \
	  SELECT 'partsupp',                COUNT(*)          FROM partsupp UNION ALL \
	  SELECT 'orders',                  COUNT(*)          FROM orders   UNION ALL \
	  SELECT 'lineitem',                COUNT(*)          FROM lineitem;"

clean:
	rm -rf $(DATA_DIR)

distclean: clean
	rm -rf $(DBGEN_DIR)
