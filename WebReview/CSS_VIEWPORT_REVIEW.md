# CSS viewport and landscape review

Review-only based on ea13d4f0. All seven short Web UI selection points now share
`scripts/web_viewport.gd`. Safari's CSS viewport heights (innerHeight and
visualViewport.height) are independent of canvas framebuffer dimensions. For
844x340 CSS at DPR3 (2532x1020 backing), the old y<600 canvas test could miss
the mobile layout. CSS height below 600 takes precedence, and existing native
debug-only mobile flags still work. Normal desktop keeps its current layouts.
This does not prove that an actual iPhone had a high-DPR backing size; on-device
diagnostics should log both values.

Home/Play on short Web use centered aspect fit for the approved existing
1600x900 queen/roster art with the dark mat filling unused edges, no art
replacement. Width 844 and height 340 previously cover-cropped source height
to 645 px (28% lost); contain displays all 900 px. Queen faces would still
usually be visible in correctly rotated landscape COVER, so a missing pair of
figures entirely needs actual screenshot/viewport verification. Portrait Web
gate should hide the game in both old and new source if CSS media matches;
unchanged startup gate.

Native settings: `display/window/handheld/orientation=4` is sensor landscape
(both directions). Godot project setting check passes. The Web PWA manifest
already requests landscape. Ordinary Safari browser cannot reliably force
orientation; keep rotate prompt rather than attempting to rotate canvas/input
coordinates via CSS. Native iOS export/physical orientation still unverified.

Tests: `godot --headless --fixed-fps 60 --script res://tests/web_viewport_smoke.gd`
and same with `-- --mobile-home-test`. Both passed with no assertion failures
including DPR CSS/backing test cases, desktop unchanged fit, mobile whole-art
fit, and native orientation readback. This test models CSS heights and uses
native debug path; actual JavaScript bridge on Safari is not measured.

Character encyclopedia (not draft) still scales fixed 1440x900 content and
needs a separate responsive redesign: at 844x340, 18px font ~6.8 CSS px,
46px button ~17.4 CSS px, 542x600 portrait region ~205x227 CSS px. Do not
confuse this with the mobile draft adaptation. Proposed mobile encyclopedia:
full-height portrait and larger labeled navigation in left pane; right
scrollable Overview / Story with large tabs; compact scrollable faction picker
and minimum 44px actual touch targets. No production encyclopedia change here.
