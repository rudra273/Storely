# Staff permissions and CA access: server plan

Status: proposed 25 Dec 2026, not approved, nothing built.

## What is stored

New Alembic revision `0009_staff_permissions` in storelyapi, additive only:

- `shop_members.permissions text[]` and `shop_invites.permissions text[]`.
  Allowed values: `billing`, `items`, `purchases`, `returns`, `expenses`, `reports`.
- Existing staff and pending staff invites get `{billing}`: what they can do today.
- `accept_invite` copies the invite's permissions to the new member.
- Role `ca` is added to the allowed roles of both tables.
- `app.can(shop, permission)`: true for owner and admin, else reads the list.
  The list is read on every request, never from the token.

## What each job opens

| Job | Server allows |
|---|---|
| Billing | New bills, payments, new customers, sale stock movements |
| Items and stock | Items, categories, units, stock changes, transfers. Not cost price |
| Purchases | Supplier bills, supplier payments, suppliers, purchase returns, cost price |
| Returns | Credit notes, cancel a bill, mark a bill unpaid, return stock movements |
| Expenses | See, add and change expenses |
| Reports | All reports and exports, cost and profit, expenses (read) |

Always allowed: look up items and customers. Owner and admin only, as today:
shop settings, staff, editing customers, invoice numbering.

- The owner sets jobs. An admin can still invite staff; they start with Billing.
- About 70 owner/admin checks in the routers move to the matching job.
- The same rule goes in the row policies and the staff write triggers, because
  phone sync writes to the tables directly.
- Storely AI follows the jobs: report answers need Reports, Stocker needs
  Items or Purchases.

## Cost prices and expenses (the privacy fix)

Today `sync/changes` and `sync_pull` send whole rows to every member, so staff
phones hold cost prices, bill profit and expenses that the app only hides.

- Without Purchases or Reports, the server blanks cost and profit fields in
  items, bill lines, bills and stock movements.
- Without Expenses or Reports, expenses are not sent.
- On upload from such a member, the server ignores their cost fields: it keeps
  an item's saved cost, and fills a new bill line's cost and profit itself.
  Without this, an edit would wipe the cost and staff bills would show wrong profit.
- When a member's jobs change, their phone clears those records and downloads again.
- Old copies already on staff phones go only when the new app version runs there.

## CA

- Sees bills, purchases, expenses, parties, items and reports; downloads files.
- Every write is refused by one check on the server, plus the row policies.
- Web first: phone sync is refused for `ca` with a clear message. This also keeps
  old app versions safe, since they do not know the role.
- Needs a Premium shop, like staff.

## Order

1. Server: storage, `app.can`, routers, policies, triggers. Old apps keep working.
2. Server: cost and expense privacy, upload rules.
3. Phone: checklist, Who can do what table, screens that follow the jobs.
   A SQLite step only if the cached role record cannot hold the list.
4. CA: server role, then the web view.

Each step is on `dev` with its own tests. The server goes live before the phone
update. Production migrates only through the normal release, after a backup.

## Tests

- Every job against every endpoint and synced table: allowed and refused.
- Upgrade from 0008 with existing owners, admins, staff and pending invites.
- The current phone version against the new server: billing and sync still work.
- Staff without cost: no cost in any response; an item edit keeps the cost; a
  staff bill has the right profit for the owner.
- Removing a job takes effect on the next request.
- A CA cannot write through any path.
