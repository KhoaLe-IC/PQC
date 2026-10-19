# Diagram generators

From the repository root:

```bash
python3 -m pip install -r scripts/diagrams/requirements.txt
python3 scripts/diagrams/build_single_page.py
```

System dependencies: `rsvg-convert` (librsvg) and DejaVu Sans fonts. The current generator uses `/usr/share/fonts/truetype/dejavu/`; adjust font lookup if running on another operating system.

`build_single_page.py` is the current combined drawing generator. `build_diagrams.py` supplies shared geometry and supporting views. `concise_labels.py` supplies the module labels. All generated artifacts go to `design/slh-dsa/diagrams/current/`.

Rendering/validation records in that directory describe their recorded revisions. A successful generator run does not validate RTL or standards compliance.
