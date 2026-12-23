# RobuxLedger

A single-page stock, profit and payment ledger for Robux resellers. The entire frontend lives in `index.html`. GitHub Pages can serve it directly. No Node, npm or build step is required.

## Try it locally

1. Open a terminal in the folder containing `index.html`.
2. Run `python3 -m http.server 8000 --bind 127.0.0.1` (on Windows, try `py -m http.server 8000 --bind 127.0.0.1`).
3. Open the local server on port 8000 in your browser. The dashboard starts with sample transactions. Select **Demo mode → Try Demo Mode (Local Storage)** to keep the sample, or simply record a transaction.
4. Try buying 1,000 Robux at ৳600 per thousand. Sell 700 with **Gamepass (Tax Covered)**. The price shown should be 1,000 and stock should return to its previous quantity.
5. Stop the server with Ctrl+C when finished.

The demo saves changes in that browser on that site. Clearing site data removes them. **Settings → Export Full Backup (JSON)** saves your records, including customer information. Keep backups private. Import replaces the current ledger after confirmation. CSV exports the underlying records in BDT. Demo and cloud accounts have separate ledgers. Signing in starts a new account empty. Import a backup only if you want those records in that account.

## Create a Supabase backend

1. Create a project at [Supabase](https://supabase.com/dashboard). Use a fresh project so table names do not conflict.
2. In **SQL Editor → New query**, paste all of [supabase_schema.sql](supabase_schema.sql) and click **Run**. Run this as the project's database owner. It creates six tables with row level security, the ledger function and a Realtime subscription source. Under **Database → Publications**, verify that `public.settings` is enabled for `supabase_realtime`.
3. In **Authentication → Providers**, enable email and password. Keep email confirmation enabled for public use. Configure your email provider before onboarding users.
4. In the project **Connect** dialog or **Settings → API Keys**, copy the project URL and the **publishable** key (or legacy **anon** key). Never put a secret key, service role key or database password in the browser, GitHub or a backup.
5. Choose how to connect.
   - For one browser, open **Settings → Supabase setup**, paste both public values, then save. This setting overrides the file defaults and stays in that browser.
   - For everyone using your deployment, find `SUPABASE_URL` and `SUPABASE_ANON_KEY` near the beginning of the main script in `index.html`. Put the values inside their empty quotation marks and save the file.
6. Set **Authentication → URL Configuration → Site URL** to the full address of the published app, including the repository path and trailing slash. Add your development address to the allowed redirect URLs if needed.
7. Select **Demo mode**, enter an email and password and choose **Sign up**. Confirm the email, then sign in. Use the sidebar or **More** to sign out.

## Publish on GitHub Pages

1. Commit the three files to the root of the repository and push to `main`. Do not commit backups.
2. In GitHub, open **Settings → Pages → Build and deployment**. Choose **Deploy from a branch**, then **main** and **/ (root)**. Save.
3. Wait for the Pages deployment to finish. Open the address GitHub shows. For this repository the usual path is `https://ragib30cypher.github.io/robux-ledger/`. Use HTTPS for clipboard access and secure browser APIs.
4. Before using real records, sign in on two devices with the same test account. Record a purchase on one device and check the other updates without reloading. Sign in as a different user in a private window and verify that the purchase is absent.

## Accounting and operations

- Amounts are stored in BDT. Set the BDT value of one USD under **Settings**. Changing it changes display and new USD conversions. Wallet opening balances are always entered in BDT.
- Inventory is replayed by transaction date and then creation ID. Purchases add their full cost even when unpaid. Each active sale removes its tax-adjusted quantity at the current weighted average cost. Backdated changes recalculate subsequent profits. Pending sales count immediately. Cancellation reverses the sale and its original payment. Remove linked settlements first.
- Net profit equals sales less weighted inventory cost and expenses. Settlements affect cash and debt only. A negative wallet balance can indicate missing opening funds. Names identify trading partners, so use consistent, distinct names.
- In **Due Tracker**, choose customers or suppliers, then **Settle due**. Choose **Full balance** to avoid USD rounding on the final payment. Click a name to see history. Scroll tables sideways on narrow screens for actions.
- Each cloud save sends the whole ledger in one PostgreSQL transaction. A revision check rejects stale saves. Refresh and re-enter the change if another device saved first. The settings row signals Realtime updates. Use the app for writes. This design suits small ledgers. Load-test before using large histories.
- The app requests Tailwind, Chart.js, Lucide and Supabase from public CDNs. Local demo functions and simplified charts remain available if those requests fail. Cloud mode requires the Supabase library and access to your project's HTTPS and WebSocket endpoints. Use a trusted network and trusted project. Review CDN version pinning and third-party script access before storing sensitive production data.
