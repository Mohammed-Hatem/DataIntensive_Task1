# TPC-H Database Setup

This project sets up the [TPC-H](https://www.tpc.org/tpch/) benchmark database in MySQL. It downloads and compiles the official data generator, creates the schema, and loads all data — driven entirely by a single `make` command.

## Files

| File | Purpose |
|---|---|
| `Makefile` | Orchestrates every setup step |
| `tpch_schema.sql` | DDL for the `tpch` database and all 8 tables |

## Prerequisites

Install the following before running anything:

```bash
# Debian / Ubuntu
sudo apt install git gcc make mysql-client

# Fedora / RHEL
sudo dnf install git gcc make mysql

# macOS (Homebrew)
brew install git gcc make mysql-client
```

You also need a running MySQL server with:
- A user account that can `CREATE DATABASE`
- `local_infile` enabled — add the following to your MySQL config (`/etc/mysql/mysql.conf.d/mysqld.cnf` or equivalent) and restart:

```ini
[mysqld]
local_infile = 1

[mysql]
local_infile = 1
```

Or enable it per-session by connecting with `--local-infile=1` (the Makefile already does this).

---

## Quick Start

```bash
# Full setup with defaults (localhost, root, scale factor 1 ≈ 1 GB)
make all

# Prompt for a password
make all DB_PASS=yourpassword

# Small dataset for a quick test (~100 MB)
make all DB_PASS=yourpassword SCALE=0.1
```

That single command will:
1. Clone and compile the TPC-H data generator
2. Generate all `.tbl` data files
3. Create the `tpch` database and tables
4. Load all data into MySQL
5. Print a row-count summary

---

## Configuration

All settings can be overridden on the command line. The defaults are shown below.

| Variable | Default | Description |
|---|---|---|
| `DB_HOST` | `localhost` | MySQL server hostname or IP |
| `DB_PORT` | `3306` | MySQL server port |
| `DB_USER` | `root` | MySQL user |
| `DB_PASS` | _(empty)_ | MySQL password |
| `DB_NAME` | `tpch` | Target database name |
| `SCALE` | `1` | Scale factor (1 ≈ 1 GB of data) |

**Examples:**

```bash
# Remote server
make all DB_HOST=192.168.1.10 DB_USER=analyst DB_PASS=secret

# Large dataset (10 GB)
make all DB_PASS=secret SCALE=10

# Small dataset for development
make all DB_PASS=secret SCALE=0.1
```

---

## Individual Targets

You can run any step independently:

```bash
make download    # Clone the tpch-dbgen repository
make build       # Compile the dbgen binary
make generate    # Generate .tbl data files (respects SCALE)
make schema      # Apply tpch_schema.sql (create DB + tables)
make load        # Load .tbl files into MySQL
make counts      # Print row counts for all 8 tables
```

**Common workflows:**

```bash
# Apply schema only (no data)
make schema DB_PASS=secret

# Re-load data after truncating tables (skip re-generating files)
make load DB_PASS=secret

# Check how many rows are in each table
make counts DB_PASS=secret
```

---

## Schema Overview

The `tpch_schema.sql` file creates the `tpch` database with the following 8 tables. Tables are listed in foreign key dependency order.

```
region
  └── nation
        ├── supplier ──┐
        │              ├── partsupp ──┐
        └── customer   │              │
              └── orders             lineitem
                           part ─────┘
```

| Table | Primary Key | Description |
|---|---|---|
| `region` | `r_regionkey` | 5 world regions |
| `nation` | `n_nationkey` | 25 nations |
| `supplier` | `s_suppkey` | Suppliers |
| `customer` | `c_custkey` | Customers |
| `part` | `p_partkey` | Parts catalog |
| `partsupp` | `(ps_partkey, ps_suppkey)` | Part–supplier relationships |
| `orders` | `o_orderkey` | Customer orders |
| `lineitem` | `(l_orderkey, l_linenumber)` | Order line items (largest table) |

The SQL file can also be applied standalone without the Makefile:

```bash
mysql -h localhost -u root -p < tpch_schema.sql
```

---

## Cleanup

```bash
# Remove generated .tbl data files only
make clean

# Remove everything (data files + cloned dbgen repo)
make distclean
```

---

## Scale Factor Reference

| `SCALE` | Approximate data size | `lineitem` rows |
|---|---|---|
| `0.1` | ~100 MB | ~600 K |
| `1` | ~1 GB | ~6 M |
| `10` | ~10 GB | ~60 M |
| `100` | ~100 GB | ~600 M |

For lab exercises a scale factor of `0.1` or `1` is recommended.
