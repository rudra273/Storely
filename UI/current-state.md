# Current state and audit coverage

[Audit index](README.md) · [Original captures](existing/)

12 original 1080 × 2340 screenshots from the connected Galaxy S24 Ultra, installed Storely 1.0.0, English, light mode, Shop 1. Two views cover Home. The store had one paid sale, no catalog, no saved parties and no expenses. No records were created. Treat the screenshots as private business data. The installed binary's exact commit is unknown.

The notes below combine phone observations with a separate review of the Flutter source at 732203d. Ideas are hypotheses for testing. This pass did not measure animation performance, observe customers, submit checkout or verify dense lists, offline use, Hindi, large text or dark mode on the phone.

## Routes observed

| Task | Current path | Result |
|---|---|---|
| Reopen the last paid sale | Home → All bills → invoice | Share and Print are visible on detail. |
| Start a walk-in sale | Center QR control → Create Bill / Invoice | The editor opens with a separate scanner control. |
| Enter inventory | Home → Add Item | The keyboard opens on the name field. |
| Review receipts | Home → Reports → Day book | The daily summary separates UPI and physical cash. |
| Review a monthly expense total | Home → Expenses | The selected month has no entries. |
| Find business settings | Store tab | Profile, switcher and settings search appear together. |

## Remaining coverage

Use controlled test data for populated inventory, multiple parties, unpaid and partial bills, returns, checkout completion and draft recovery. Recheck permissions with staff and multiple businesses. Cover onboarding, sync failure and recovery, notifications, printing and scanner permission states before shipping a shared template. The current screenshots establish no defects in those unobserved flows.
