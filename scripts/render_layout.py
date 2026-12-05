# run with: klayout -zz -rd gds=<file.gds> -rd out=<file.png> -r scripts/render_layout.py
import pya, os, glob
lv = pya.LayoutView()
lv.load_layout(gds, True)
roots = [os.environ.get("PDK_ROOT", ""), os.path.expanduser("~/.volare"), os.path.expanduser("~/.ciel")]
for r in roots:
    hits = glob.glob(os.path.join(r, "**", "sky130A", "libs.tech", "klayout", "**", "*.lyp"), recursive=True) if r else []
    hits += glob.glob(os.path.join(r, "sky130A", "libs.tech", "klayout", "**", "*.lyp"), recursive=True) if r else []
    if hits:
        lv.load_layer_props(hits[0]); break
lv.max_hier(); lv.zoom_fit()
lv.save_image(out, 1600, 1200)
print("saved", out)
