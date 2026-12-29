# iPhone Safari review source

Review only. Branch based on approved main 02a6a12574c9f67b5b1c9f3a22bf9ed0b01ef49a. No compiled export checked in.

1. Install official Godot 4.8 stable and matching export templates, including
   `web_nothreads_release.zip`. Import project (enable ETC2/ASTC import as configured).
2. Export with the preset `Safari VS AI Review` to a folder outside the repo,
   e.g. `godot --headless --path . --export-release "Safari VS AI Review" ../output/index.html`.
3. Copy `WebReview/assets/*` next to index.html. Assemble release folder with
   WebReview/README.txt, Start-Local-Test.cmd, Serve-Local.ps1, and exported files under game/.
4. See README.txt for private Wi-Fi test instructions and limitations. No public
   deployment; native PvP is hidden for the Web export. This is not a native iOS app.
5. Desktop WebKit actual loading passed, Main -> Play -> VS AI -> Medium draft.
   Physical iPhone, full combat, touch, and real Windows launcher remain unverified.

Original Veyra icon assets are direct crops of Data/Veyra.png.png, the live Veyra texture.
No original art or gameplay balancing changed.
