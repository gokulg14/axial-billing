# AXIAL Billing — User Guide (English)

## Page 1: Daily Store Operations

### 1. Log In
1. Open **AXIAL Billing** from the Windows Start Menu or Desktop shortcut.
2. On first launch, complete **First-Time Setup** to create the first **Admin** account (`Full name`, `Username`, `Password`, `Confirm password`), then log in on the **Sign in to continue** screen.
3. If using a reset password or initial `owner` password, enter a new password on **Change Password** before continuing.

`[screenshot: login_screen]`

---

### 2. Set Up Company & Settings
1. Immediately after the first Admin logs in, **Initial Store Setup** opens automatically across 3 steps:
   - **Company Details**: enter company name, address, state, optional 15-character GSTIN, phone, email, invoice footer, and optional **Company logo**.
   - **Tax Rates & Rules**: verify GST rates (`GST 0%`, `GST 5%`, `GST 18%`), toggle `Prices include tax`, `Allow negative stock`, `Line discount mode` (`Percent (%)` or `Amount (Rs)`), `Round off invoice total`, and `Allow Staff (User) to enter purchases`.
   - **Numbering & Language**: check `Sales prefix` (`INV`), `Purchase prefix` (`PUR`), preview numbers, and choose default display language (`English` or `Malayalam`).
2. Click **Finish** (or **Finish Later** and update anytime under **Settings**).
3. Under **Settings -> Printers**, assign default Windows printers for A4 invoices, thermal receipts (`58 mm` or `80 mm`), and barcode label sheets (`A4`), then test with **Test print**.

`[screenshot: setup_wizard]`

---

### 3. Add Items & Barcodes
1. Open **Items** from the sidebar and click **Add Item**.
2. Enter `Name`, optional `Item code`, `Barcode` (leave blank or click **Generate** for auto `AX00000001`-style barcode), `HSN code` (required for non-zero GST; 4, 6, or 8 digits), `Unit`, `Purchase price`, `Selling price`, `MRP`, `Tax rate`, `Opening stock`, and `Reorder level`.
3. Click **Save** (or **Save & Add Another**).
4. To print adhesive price/barcode stickers, select items via checkboxes on **Items**, click **Print labels**, adjust `Copies` (or **Set all copies = stock**), set `Start position`, and click **Preview** or **Print**.

`[screenshot: items_and_labels]`

---

### 4. Make a Sale with a Barcode Scanner (`New Sale`)
1. Open **Sales -> New Sale** (or press **F3** from the **Sales** register).
2. Scan the item barcode (or type name/code and press **Enter**). Scanning the same item again adds `+1` to its quantity. Press **F2** anytime to jump back to item search.
3. Adjust quantity, rate, or discount if needed, select a customer (default is **Walk-in Customer**, or click **+** to quick-add a customer), and choose `Payment Mode` (`Cash`, `UPI`, `Card`, `Credit`).
4. Press **F5** (**Save (F5)**) to save only, or **F8** (**Save & Print (F8)**) to save and immediately print in the configured format (`A4 invoice` or `Receipt`). Press **Ctrl+N** to clear lines and start a fresh bill (`Esc` closes open search overlays/dialogs).

`[screenshot: sales_entry_screen]`

---

## Page 2: Printing, Purchases, Reports, Backup & Support

### 5. View, Print, Edit & Cancel Bills (`Sales`)
1. Open **Sales** in the sidebar (`Ctrl+F` focuses search; filter by date range, `All`/`Cancelled`, invoice number, or customer).
2. Use **View** on any bill to inspect line items and tax split, **Preview** to open the PDF viewer (`Print`, `Save as PDF`), or **Print** for direct printing.
3. **Admin** and **Owner** users can **Edit** an active invoice within the same financial year or **Cancel** with a mandatory reason (stock returns automatically and the cancelled bill is excluded from GST totals).

`[screenshot: sales_register_and_preview]`

---

### 6. Enter Purchases (`Purchases`)
1. Open **Purchases -> New Purchase** (Admin/Owner, or User when `Allow Staff (User) to enter purchases` is enabled).
2. Select a `Supplier`, enter the **Supplier Invoice No**, scan or add purchased items (`F2` focuses item search), verify quantities and cost rates, and optionally keep **Update item purchase prices** checked.
3. Press **F5** to save. Stock increases immediately. Existing entries can be inspected, edited, or cancelled by Admin/Owner (cancellation is blocked if purchased stock was already sold).

`[screenshot: purchase_entry_screen]`

---

### 7. Dashboard & Reports
1. **Dashboard** displays today/month sales, 7-day sales bar chart, top 5 items, and low-stock items (User role hides profit, margin %, and purchase totals).
2. Open **Reports** to run:
   - **Sales Register** (available to all roles)
   - **Purchase Register** (Admin & Owner)
   - **GST Summary** (Admin & Owner)
   - **HSN Summary** (Admin & Owner)
3. Choose `Today`, `This month`, `Last month`, `This financial year`, or `Custom`, click **Show**, then use **Export PDF**, **Export CSV**, or **Print**.

`[screenshot: dashboard_and_reports]`

---

### 8. Backup & Restore (`Backup`)
1. Open **Backup** in the sidebar (`Admin` and `Owner`). A dashboard warning appears if no backup exists or the last backup is over 7 days old.
2. Click **Choose folder** or pick a detected USB drive chip (`D:\`..`Z:\`), then click **Back up now** to save a verified `axial_YYYYMMDD_HHMM.db` file.
3. Keep backup files safely stored off-PC (backups are not encrypted).
4. To restore: click **Restore from file**, select a `.db` file, review the invoice count and warning, type `RESTORE`, and click **Restore & Restart**. AXIAL saves a pre-restore safety snapshot before restarting and restoring.

`[screenshot: backup_screen]`

---

### 9. Language Switch & Support Contact
- **Switch Language**: Click **English** / **മലയാളം** in the top bar anytime. You can also set the printed bill language (`English` / `Malayalam`) under **Settings -> Language -> Invoice & receipt language**.
- **Who to Call for Support**: Open **About** at the bottom of the sidebar to check your app version, schema version, local data folder, and configured **Axial support contact** name and phone number (editable by Admin/Owner under **Settings -> Language**).

`[screenshot: about_and_language]`
