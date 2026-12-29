# Cupertino on iPhone, Material on Android

On an iPhone or iPad the app is built with Cupertino, Flutter's Apple-style parts. On Android it is built with Material, Google's. The texts, colours, headings, order of a page and what everything does are the same on both. Until December 2026 the plan was one design for both, which meant Material everywhere, and the iPhone app looked like an Android app.

Screens don't choose. They use the shared parts in `lib/core/parts/`, such as `TabPage`, `RowGroup`, `ask` and `choose`, and each part draws the right look by itself. A new kind of part gets both looks there. Only that folder uses `cupertino_ui`, and a test checks this.

We considered separate screens for each phone, which would double the work for the same content, and Apple's own parts inside Flutter, which can make scrolling jerky. Our [research](../research/ios-look.md) compares them.

What we accept, and how we deal with it:

- Cupertino looks like iOS 18. Flutter doesn't have Apple's newer Liquid Glass look yet, and will replace today's Cupertino when it does. Then only the files in `lib/core/parts/` change.
- Cupertino leaves less room for Tibetan and for large text than we need. Our parts make that room, and the walk through every screen checks both looks.
- Some things stay the same on both because they are our brand, or because Cupertino's do less: course cards, the saffron button and text fields. The licences page is Flutter's own, and stays Material.
