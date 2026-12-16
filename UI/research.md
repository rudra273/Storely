# Research and validation

[Audit index](README.md)

[myBillBook's dashboard guide](https://knowledge.mybillbook.in/articles/8812717-quick-setup-guide) includes recent transactions. [Square's transaction workflow](https://squareup.com/help/us/en/article/5145-transaction-search) connects lookup to receipt recovery. Together these support testing a short recent list with direct access to detail. [Shopify POS](https://help.shopify.com/en/manual/sell-in-person/getting-started/smart-grid) supports configurable shortcuts. Test a few pinned actions before adding a full customization interface.

[Android navigation patterns](https://developer.android.com/design/ui/mobile/guides/layout-and-content/layout-and-nav-patterns) distinguish destinations from actions. [Predictive back](https://developer.android.com/guide/navigation/custom-back/predictive-back-gesture), [Android accessibility](https://developer.android.com/guide/topics/ui/accessibility/apps) and [Apple's motion guidance](https://developer.apple.com/design/human-interface-guidelines/motion) inform the interaction checks above. Android is the target platform.

## Next decisions

Once the design references arrive, compare [navigation options A and B](navigation-motion.md) on starting a walk-in sale, reprinting the last bill, finding an unpaid customer, adding an item with the keyboard open and switching shops. Record first tap, wrong turns, completion time and whether users can explain sales versus collections. Compare against the current app before choosing a direction.

Then build a shared template covering navigation, headers, rows, amount formatting, inputs, filters, sheets, status messages, empty/loading/error states and motion. Pilot Home → Bills → detail and Create bill → checkout first. Follow with inventory and parties, reports and expenses, then settings, onboarding, sync, permissions and recovery. Require no lost drafts, duplicate submissions or regressions in accessibility before rollout.
