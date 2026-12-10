
import streamlit as st

from services.i18n import t

def cover(url):
    """Display a book cover or a placeholder if unavailable."""
    if url:
        st.image(url)
    else:
        st.markdown(
            '<div class="no-cover">📘</div>',
            unsafe_allow_html=True,
        )

def stars(n):
    """Display a five-star rating; fractions (4.5, 3.9) fill part of a star."""
    if not n:
        return f'<span class="meta">{t("Not rated")}</span>'

    pct = max(0.0, min(float(n), 5.0)) / 5 * 100
    return (
        '<span class="stars star-meter">'
        '<span class="star-empty">☆☆☆☆☆</span>'
        f'<span class="star-fill" style="width:{pct:.1f}%">★★★★★</span>'
        "</span>"
    )

RATING_STEPS = [x / 2 for x in range(11)]
