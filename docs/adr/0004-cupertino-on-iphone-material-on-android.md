# Cupertino on iPhone, Material on Android

On an iPhone or iPad the app is built with Cupertino, Flutter's Apple-style parts. On Android it is built with Material, Google's. The texts, colours, headings, order of a page and what everything does are the same on both. Until December 2026 the plan was one design for both, which meant Material everywhere, and the iPhone app looked like an Android app.

Screens don't choose. They use the shared parts in `lib/core/parts/`, such as `TabPage`, `MainButton`, `TextBox`, `ask` and `choose`, and each part draws the right look by itself. A new kind of part gets both looks there. A test checks that screens leave the parts that differ to that folder.

We considered separate screens for each phone, which would double the work for the same content, and Apple's own parts inside Flutter, which can make scrolling jerky. Our [research](../research/ios-look.md) compares them.

What we accept, and how we deal with it:

- Cupertino looks like iOS 18. Flutter doesn't have Apple's newer Liquid Glass look yet, and will replace today's Cupertino when it does. Then only the files in `lib/core/parts/` change, and the iPhone's sizes in `lib/core/theme.dart`.
- Cupertino leaves less room for Tibetan and for large text than we need. Our parts make that room, and the walk through every screen checks both looks.
- The bar with the tabs is ours on both, because neither phone's own can float above the page, and at full width they looked heavy with two tabs. It is see-through on an iPhone, as Apple's are since iOS 26, and solid with a shadow on Android. Being ours, it must also tell a screen reader which tab is open. A test checks this.
- Our brand stays the same on both: the colours, the fonts, course cards, and at most one saffron button on each page. Boxes to type in keep their name above them and what is wrong below, which Cupertino has no place for.
- Flutter's licences page is Material only, so the iPhone has one of ours.
