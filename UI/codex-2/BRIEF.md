# Storely Android · Codex 2

Design and build a second high-fidelity, interactive Android prototype for Storely, a billing and inventory app for Indian shop owners. Use your strongest available UI design skills. Show the working result in this chat. This is a design review, so keep the production app untouched.

## Start from the merchant's work

1. Inspect all 12 phone screenshots in [existing](../existing/) and all 10 inspiration images in [ref](../ref/). Identify where a merchant might hesitate while making a quick sale, reopening a receipt, checking dues or restocking. Develop your own layout idea first.
2. Then open and interact with [the first Codex prototype](../codex-designs/index.html) and read its [design profile](../codex-designs/design-profile.md). The user liked the first Home screen’s clear sales summary, quick actions and recent receipts. Decide what to keep and what to rethink. Explain the tradeoffs briefly. Build your own prototype from scratch.
3. Leave other AI proposals out of the comparison. Use the reference images for patterns and inspiration. Create an original Storely identity.

## Product constraints

- Android phones only, locked to light mode. Storely yellow is the primary brand color. Choose your own supporting palette, typography, iconography, illustrations and layout. Make the interface easy to scan with one hand during a busy sale.
- Keep this bottom bar order exactly **Home / Items / New bill / Parties / More**. Give each a real page. New bill opens the editor. Keep Parties and More as full destinations.
- Show Latest bills on Home only. View all opens searchable, filterable history with receipt details. Preserve quick access to sales, collections, pending dues, stock alerts, reporting and business settings. Choose their hierarchy.
- Include optional, clearly labeled AI previews for drafting invoices by voice or text and adding items from photos. Show review, edit and discard. Keep manual entry easy. Simulate all AI and business actions locally with fictional data.
- Use original visual assets where they improve understanding. Consider Android back behavior, keyboard visibility, restrained motion, reduced motion, Hindi, long names, large text, offline use and empty states.

## Make the comparison tangible

Use a coherent sample shop across all screens. Test these paths in the rendered prototype at 360 and 412 px widths.

- Start a walk-in bill, search for an item, adjust quantity and review the updated total.
- Reopen a paid receipt from Home, filter history to unpaid bills and return without losing context.
- Find a low-stock item, preview an AI item draft, then discard it without changing inventory.
- Find a customer balance in Parties and bill settings in More.

Inspect the rendered screens and refine spacing, contrast, touch targets and navigation before presenting. Report what you actually tested and what remains simulated.

## Deliverables

Write all deliverables inside `UI/codex-2/`. Keep this brief. Include a browser-openable `index.html`, editable source and local assets, a concise `design-profile.md`, and `review.md` with findings, differences from Codex 1 and verification notes. Present the interactive preview here. Do not modify other folders, publish, implement production changes or create an implementation plan. Everything remains open for feedback.
