from playwright.sync_api import sync_playwright
import json
from pathlib import Path
args=['--enable-gpu','--use-angle=d3d11','--ignore-gpu-blocklist','--disable-extensions','--disable-gpu-watchdog','--mute-audio']
def launch(p):
 return p.chromium.launch(channel='chrome',headless=True,args=args)
