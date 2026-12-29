NESTSWARM — PRIVATE IPHONE WEB REVIEW
Base source: main 02a6a12574c9f67b5b1c9f3a22bf9ed0b01ef49a.
Godot 4.8 official non-threaded Web release template.
Scope: VS AI browser test only; native ENet multiplayer unavailable in browser.

1. Extract ZIP on the Windows PC (do not run inside ZIP). Connect it and the iPhone
   to the same trusted Wi-Fi. No port forwarding or public publishing.
2. Double-click Start-Local-Test.cmd. Type the PC's private IPv4 address (usually
   192.168.x.x or 10.x.x.x) under Wi-Fi, not the phone/network gateway address.
   If Windows Firewall prompts, only allow on your trusted private network.
   Do NOT enable public network access. If Python isn't available, script tries
   a built-in PowerShell fallback, which is untested on Windows.
3. Keep the server window open. In iPhone Safari go to the exact shown URL,
   e.g. http://192.168.1.123:8765/index.html. Turn phone landscape.
   The first load may take a while given file size.
4. Safari Share -> Add to Home Screen. Use NestSwarm title; the original Veyra
   portrait crop is included as apple-touch-icon.png. The icon may still use a
   fallback if Safari caches the old icon or doesn't load it over local HTTP.
5. Tap Play -> VS AI, draft, place, fight, test sacrifice and upgrade interactions.
   Report anything unreadable/unresponsive. Stop local server with Ctrl+C.
   Closing the window or disconnecting Wi-Fi makes the shortcut unavailable.
6. Local HTTP is the easiest first test, but Safari/WebKit may restrict audio,
   storage or Home Screen behavior on non-secure origins. If this occurs and
   Tailscale is already installed on both devices, Atlas can help configure a
   PRIVATE tailnet HTTPS route with your permission; no public Funnel or Pages.

NOT a native iOS app, App Store release, TestFlight, or validated physical
iPhone build. Device performance, taps/drags and full match remain to be tested.
This preview retains the current approved desktop art/rules. The narrow
phone UI still needs ergonomics testing. Main and production project unchanged.
