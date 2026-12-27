# Play listing: the AI release (1.1.0 and later)

Use this only with the app version built with `STORELY_AI=true`, after AI is on in production. Until then Play
users and reviewers cannot find the feature, and Google can reject or remove an app for
describing features it does not have.

**App name**

```
Storely
```

**Short description**

```
AI billing for shops. Speak or type to make GST bills and manage stock.
```

**Full description**

```
Storely is an AI billing app for shop owners. Speak or type your items, check the bill and send the invoice. Stock, customer dues and reports stay in the same app.

Add your items, scan or search to bill, and send the invoice to your customer. Owners can keep billing without internet after the first setup. Changes sync when you are back online.

STORELY BILLER: BILL BY VOICE
• Say the items and quantities in English, Hindi or another Indian language it supports
• It looks for matching items in your shop and adds them to a draft bill
• You check items, quantities and prices before you save

STORELY ANALYST: ASK ABOUT YOUR SHOP
• Ask about sales, dues and stock in English, Hindi or Hinglish
• Type your question, or speak it and check the text before you send it

STORELY STOCKER: LESS TYPING FOR STOCK
• Take photos of a purchase bill or an item list, or choose an Excel or CSV file
• It fills in a draft for the owner or an admin to check and save

Prefer to tap? Search and scan billing work without AI.

BILLING AND INVOICES
• Make a bill by searching items, scanning barcodes or QR codes, or entering an amount
• Choose from several A4, A5 and receipt designs
• Share the invoice PDF on WhatsApp or other apps
• Print with your phone's print service or a supported thermal receipt printer
• Add your logo, signature, UPI ID and bank details
• Record full, partial and pending payments
• Hold a bill and finish it later

GST
• Add GST rates and HSN/SAC codes to your items
• CGST, SGST, IGST and cess are worked out on the bill
• Export GSTR-1 data to Excel for checking and filing

STOCK AND PURCHASES
• See stock change as you sell and buy
• Find low-stock and out-of-stock items
• Record purchases, suppliers, batches and expiry dates
• Import items from CSV or Excel

CUSTOMERS AND SUPPLIERS
• Keep contact details, bills and balances together
• See who owes you money and send a reminder on WhatsApp

REPORTS
• Check sales, profit, GST, expenses and stock
• Export reports to share or keep

SAFE AND SIMPLE
• Sign in with Google
• Lock the app with your phone's screen lock or fingerprint
• Back up your own business data to a file
• Use Storely in English, Hindi or Hinglish

FREE AND PREMIUM
The Free plan works on one phone at a time and syncs up to 100 items and 500 bills per shop, including deleted records. More records can stay on your phone. Premium removes these cloud limits and adds staff accounts, more phones, up to 5 businesses and editing on the web. You can request Premium from the app. Daily AI limits apply.

AI features are optional, need internet and can make mistakes. Check every item, quantity, price and total before you save. What you send to Storely AI, such as questions, shop results, voice, photos and file rows, is processed by Google (Gemini) or OpenAI.

Please check your tax settings, invoices and reports before using them for filing. Storely does not file GST returns and is not connected with any government body.

Questions or ideas? Write to business@rosmox.com

Privacy Policy: https://rosmox.com/products/storely/privacy-policy
```

**Release notes for 1.1.1** (500 characters at most)

```
New in Storely 1.1.1
• Voice billing is easier: check, change or choose an item with one tap
• Better at finding the right item and size
• Clearer choices when more than one item fits

AI is optional, needs internet and can make mistakes. Check every bill before you save. Daily limits apply.
```

**Release notes for 1.1.0** (500 characters at most)

```
New in Storely 1.1.0
• Storely AI: speak to make a bill, ask about sales, stock and dues, or add a supplier bill from a photo
• New Home, More and Reports screens
• Choose what each staff member can do (Premium)
• Easier purchase entry and supplier payments
• Monthly GST and account files for your CA
• Hinglish language
• Bug fixes

AI is optional, needs internet and can make mistakes. Check every bill before you save. Daily limits apply.
```

## Change these in the same update

Play limits: name 30 characters, short description 80, full description 4000.

- Privacy policy: the app and https://rosmox.com/products/storely/privacy-policy must both
  show the 25 December 2026 text, with Storely AI and usage counts, before review.
- Screenshots: replace all with the eight in `../phone-screenshots/`. They show Biller, Analyst
  and Stocker with a made-up shop.
- `feature-graphic-ai-1024x500.png`: use as the feature graphic. It shows an older New Bill
  screen, so check it against the app first.
- Microphone: the app shows the AI notice before Android asks for the permission.

## Data safety

What the app does, checked in the code on 24 Dec 2026. All of it is sent only after the user
agrees to the AI notice and uses the helper.

| Helper | Sent through our server to Google or OpenAI | Kept on our server |
|---|---|---|
| Analyst | Question, recent messages and shop results: names and phone numbers of customers and suppliers, sales, balances, items | No content |
| Biller | Microphone sound, names and quantities of items added by voice | No content |
| Stocker | Up to 5 photos, or up to 15 rows of a file: supplier name, GSTIN, items, rates, amounts | No content |

- The server keeps usage records: account, shop, time, counts and keyed hashes.
- **Report this answer** (Analyst): only when the user presses Send, the question, the answer and
  their note are emailed to business@rosmox.com. The server stores none of it; the email is kept in
  the support inbox. Declare it as optional, for customer support.
- The mic in Analyst uses the phone's own speech service, not our server.
- Photos are written again as new JPEGs, so location details are removed.

Also declare, for everyone who signs in (not only AI users):

- Usage counts: days of use, app version and number of Storely AI uses, linked to the account.
  They are kept 400 days and cannot be turned off. Likely type: app activity (app interactions).

These depend on Google's rules, which were not verified here:

- Check in Play Console: which data types to declare. Likely ones are voice or sound
  recordings, photos, files and docs, other user-generated content, name, phone number, and
  other financial info.
- Check in Play Console: whether content that is only passed on counts as "processed
  ephemerally", given that Google and OpenAI may keep it for a limited time.
- Check in Play Console: whether Google and OpenAI are service providers or the data is
  "shared". This also depends on the terms of the API accounts in use.
- Check in Play Console: whether each type is optional, and its purpose (app functionality).
- AI-generated content policy: the app has **Report this answer** under every Analyst answer.
- Check in Play Console: whether the content rating form has new questions about AI.
