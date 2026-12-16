# Navigation and motion

[Audit index](README.md)

## Current structure

Home, Items, Parties and Store are persistent destinations. The center QR control pushes the [bill editor](screens/10-create-bill.md). Bills currently sits inside the Home summary. Reports is a shortcut on Home and Day book sits inside Reports.

## Options for reference review

Compare two structures with the same tasks. **A** keeps Home, Items, Parties and Store, labels the central New bill action and exposes history through Latest bills. **B** gives Bills a permanent destination, moves Store into the shop header and retains a clear route to settings. A carries less relearning. Choose B only if finding and reopening bills improves without hurting shop switching. Keep Reports secondary until usage supports promoting it. Try a report index before adding more top-level pages.

## Back and swipe behavior

The [app shell](../lib/main.dart) preserves tabs in an IndexedStack. The [theme](../lib/theme/app_theme.dart) already wraps Android predictive back with reduced-motion handling. Preserve both. Verify that Back closes keyboard, search, selection or a sheet before leaving its screen. Test Parties search especially, since Items has explicit back handling. Protect drafts and restore scroll positions. Use Android's system edge gesture for detail pages. Limit sideways swipes to related labeled views such as Pricing and Stock, with tap equivalents. Avoid competing with back or horizontal lists.

## Motion checks

Keep the existing 150 ms tab selection cue as a starting point. Use immediate pressed feedback, a single selected icon state and a short confirmation after successful save. Avoid looping scan icons, bouncing totals and delays before the next bill. With animations disabled, show the final state immediately and announce success or failure. Test slow, cancelled and completed back gestures, repeated taps and interrupted saves.
