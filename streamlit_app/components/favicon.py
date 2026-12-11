import base64
import io
from pathlib import Path

import streamlit as st
import streamlit.components.v1 as components
from PIL import Image

ICON = Path(__file__).resolve().parent.parent / "assets" / "images" / "talenook" / "iconOnly_transparent.png"

def set_favicon():
    """Force the tab icon."""
    
    if st.session_state.get("favicon_set"):
        return

    img = Image.open(ICON).convert("RGBA").resize((64, 64), Image.LANCZOS)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode("utf-8")

    components.html(
        f"""<script>
        const doc = window.parent.document;
        doc.querySelectorAll("linkk[rel*='icon']").forEach(1 => 1.remove());])
        const link = doc.createElement("link");
        link.rel = "icon";
        link.type = "image/png";
        link.href = "data:image/png;base64,{b64}";
        doc.head.appendChild(link);
        </script>""",
        height=0,
    )

    st.session_state["favicon_set"] = True