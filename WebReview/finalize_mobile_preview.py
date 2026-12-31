#!/usr/bin/env python3
"""Post-process the official Godot HTML export, leaving native builds untouched.
Usage: python WebReview/finalize_mobile_preview.py /path/to/export/index.html
"""
from pathlib import Path
import sys
p=Path(sys.argv[1])
s=p.read_text()
assert "engine.startGame({" in s and 'id="canvas"' in s, "Unexpected Godot shell"
assert 'id="mobile-rotate-gate"' not in s, "Already processed"
style="""<style>
html, body { width:100%; height:100%; overflow:hidden; }
body { position:fixed; inset:0; height:100dvh; overscroll-behavior:none; }
#canvas { max-width:100%; max-height:100%; touch-action:none; }
#mobile-rotate-gate { display:none; position:fixed; inset:0; z-index:100;
  box-sizing:border-box; padding:24px; text-align:center; color:#fff0d0;
  background:#18121d; font-family:system-ui,sans-serif;
  align-items:center; justify-content:center; flex-direction:column; gap:16px; }
#mobile-rotate-gate img { width:min(50vw,180px); height:auto; border:1px solid #ad874d; border-radius:20px; }
#mobile-rotate-gate h1 { font-size:clamp(24px,7vw,40px); margin:0; letter-spacing:.08em; }
#mobile-rotate-gate p { font-size:clamp(16px,4.5vw,22px); max-width:28ch; margin:0; line-height:1.4; }
@media (orientation:portrait) and (max-width:850px) {
  #mobile-rotate-gate { display:flex; }
}
</style>"""
gate="""<div id="mobile-rotate-gate" role="status" aria-live="polite">
<img src="apple-touch-icon.png" alt="Veyra portrait">
<h1>NESTSWARM</h1>
<p>Rotate your phone to landscape to play.</p>
<p style="font-size:14px;color:#cbbca5">Keep landscape during a match.</p>
</div>"""
s=s.replace('</head>',style+'\n</head>',1).replace('<body>','<body>\n'+gate,1)
# Wait for a supported landscape viewport before starting the large pack.
s=s.replace("setStatusMode('progress');\n\t\tengine.startGame({","""const portraitGate = window.matchMedia('(orientation: portrait) and (max-width: 850px)');
        const startLandscape = () => {
          if (portraitGate.matches) return;
          portraitGate.removeEventListener('change', startLandscape);
          setStatusMode('progress');
          engine.startGame({""",1)
s=s.replace("}, displayFailureNotice);\n\t}\n}());","}, displayFailureNotice);\n        };\n        portraitGate.addEventListener('change', startLandscape);\n        startLandscape();\n\t}\n}());",1)
assert "portraitGate.addEventListener" in s
p.write_text(s)
