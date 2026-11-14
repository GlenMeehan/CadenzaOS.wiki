import os
import re
from playwright.sync_api import sync_playwright

BASE = "https://deepwiki.com/GlenMeehan/CadenzaOS"
MD_DIR = "."
IMG_DIR = "./mermaids"

os.makedirs(IMG_DIR, exist_ok=True)

pages = [f for f in os.listdir(MD_DIR) if f.endswith(".md") and f not in ("_Sidebar.md", "Home.md", "README.md")]

with sync_playwright() as p:
    browser = p.chromium.launch()
    page = browser.new_page(viewport={"width": 1400, "height": 900})

    for md_file in sorted(pages):
        md_path = os.path.join(MD_DIR, md_file)
        content = open(md_path).read()

        slug = md_file.replace(".md", "").replace(" ", "-")
        url = f"{BASE}/{slug.lower()}"

        print(f"Fetching: {url}")
        try:
            page.goto(url, wait_until="networkidle")
        except Exception as e:
            print(f"  Warning: could not load ({e}), skipping")
            continue
        page.wait_for_timeout(3000)

        # Screenshot each mermaid diagram
        diagrams = page.query_selector_all('svg[id^="mermaid-"]')

        if not diagrams:
            print(f"  No diagrams found")
            continue

        for i, svg in enumerate(diagrams):
            fname = f"{slug.lower()}-diagram-{i+1}.png"
            svg.screenshot(path=os.path.join(IMG_DIR, fname))
            print(f"  → saved {fname}")

        # Replace [Flowchart Diagram] placeholders in order
        count = 0
        while '[Flowchart Diagram]' in content:
            count += 1
            fname = f"{slug.lower()}-diagram-{count}.png"
            content = content.replace('[Flowchart Diagram]', f'![diagram](mermaids/{fname})', 1)

        open(md_path, "w").write(content)

    browser.close()

print("\nDone.")
