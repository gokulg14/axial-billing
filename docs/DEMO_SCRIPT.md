# AXIAL Billing — Client Demo Script (~15 Minutes)

## Before the Demo
- Install/launch **AXIAL Billing** with a fresh database or clean demo database on Windows 10/11 (1366x768+ resolution).
- Have a USB barcode scanner connected (optional: USB drive `D:\` / `E:\` plugged in for backup demo).
- Have one A4 printer and/or 80 mm thermal receipt printer configured (or use PDF Preview / Microsoft Print to PDF).

---

## Step-by-Step Script

### 1. First-Time Login & Store Setup Wizard (~2 min)
1. Show **First-Time Setup** (or log in as **Admin**).
2. Walk through **Initial Store Setup**:
   - **Step 1**: Shop Name, Kerala State (`32`), optional GSTIN check (`isValidGstin` live status), Company Logo.
   - **Step 2**: GST Rates (`0%`, `5%`, `18%`), `Prices include tax`, `Discount mode`, `Round off`.
   - **Step 3**: `INV` / `PUR` prefixes and `English` / `Malayalam` default.

### 2. Add 3 Items & Generate Barcodes (~2 min)
1. Go to **Items -> Add Item**.
2. Create 3 sample items (e.g., an 18% GST item with auto **Generate** `AX...` barcode, a 5% GST grocery item in `Kg`, and a Malayalam-named item such as `അരി 5 കിലോ`).
3. Demonstrate **Stock History** and **Print labels** dialog (`Copies = stock` / `Preview`).
   *(Alternative fast path: log in as Owner -> **Owner Tools -> Load demo data** to populate 40 items, 15 parties, 4 purchases, and 30 sales instantly.)*

### 3. Purchase Entry (~1.5 min)
1. Open **Purchases -> New Purchase**.
2. Pick a supplier, enter **Supplier Invoice No**, scan one item, set cost & quantity, and save (**F5**).
3. Show updated stock count in **Items**.

### 4. Barcode Scan & Sale Billing (~3 min)
1. Open **Sales -> New Sale** (`F3`).
2. Scan the item barcode twice to show quantity auto-increment (`qty = 2`, line totals updating live).
3. Show **Walk-in Customer** (`CGST + SGST` split) vs switching to a Tamil Nadu customer (`IGST` automatically applied).
4. Press **Save & Print (F8)** (or open **Preview** in **Sales** register) to show both:
   - **A4 Tax Invoice PDF** (company logo, GSTIN, tax summary table, amount in words)
   - **80 mm Thermal Receipt PDF** (compact 2-line items + Code 128 barcode).
5. Briefly cancel one test invoice as Admin to show stock returning and status greying out.

### 5. Dashboard & Four Reports (~2.5 min)
1. Open **Dashboard**: highlight today/month sales, gross profit & margin %, 7-day bar chart, top 5 items, and low-stock list.
2. Open **Reports**: show **Sales Register**, **Purchase Register**, **GST Summary**, and **HSN Summary**; demonstrate **Export PDF** and **Export CSV** (opens cleanly in Excel with UTF-8 BOM).

### 6. Malayalam Switch & User Role Restrictions (~2 min)
1. Click **മലയാളം** in the top bar: browse **Dashboard**, **New Sale**, and **Items** to show translated UI and Malayalam item names with clean layout. Switch back to **English** (or preview a Malayalam bill).
2. Click **Logout**, log in as a **User** (cashier) account: show simplified sidebar (`Purchases`, `Settings`, `Users`, `Backup`, `Audit Log` hidden; `Gross profit` and `Margin %` hidden on **Dashboard**).

### 7. Backup & Audit Verification (~2 min)
1. Log back in as **Admin**, open **Backup**, select detected USB drive chip (or folder), click **Back up now**, and confirm `OK` row appears in **Recent backups**.
2. Open **Audit Log** to show recorded actions and JSON details, and **About** to show version and support contact.
