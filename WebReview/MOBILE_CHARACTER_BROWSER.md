# Mobile Characters encyclopedia (separate candidate)

Based on the CSS viewport/home candidate. No changes to character data,
combat, lore, progression, account, or desktop layout. The short Web path
now uses a 1500x700 landscape composition with real existing portrait,
faction filters in a horizontal scroll strip, large Previous/Next controls
and name/class/count, and scrollable Overview and Story panes. Same story,
base stats, class abilities, and exclusive faction filter logic. Thumbnail
strip is hidden only on phone because all five plus arrows cannot meet
comfortable touch size; arrows and swipe both browse every character.

Compared to the original 1440x900 scaled desktop browser, 18 logical px
labels become 36 on mobile, approximately 17.5 CSS px at 844x340. Smaller
labels use at least 30 logical px (~14.6 CSS px at 844x340; ~11.1 at 568x260).
This prioritizes readable controls over larger portrait height: the portrait
region at 844x340 is about 301x187 CSS px (old ~205x227). Original art is
contained without cropping. Main controls have at least 120 logical px height.

Headless Godot review:
- `tests/mobile_character_browser_smoke.gd -- --mobile-browser-test` passed 0
  failures at 844x340, and with `--narrow` at 568x260; portrait bounds, five
  primary controls within viewport & >=44 physical px high, scroll viewport,
  all 30 overview/story horizontal bounds checked.
- Existing `tests/character_browser_smoke.gd` passed native and debug mobile:
  every character, real art, story, abilities, 36 clan pairs, swipe and
  synthesized mouse deduplication, keyboard navigation, Main -> Characters
  -> Back, no combat state writes.
- Not a visual screenshot or a physical-device test; actual font raster,
  scrolling gestures, notch, comfort and Safari performance still need a
  verified browser and iPhone.
