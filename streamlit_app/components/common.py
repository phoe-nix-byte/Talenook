
import streamlit as st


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
    """Display a five-star rating."""
    if not n:
        return '<span class="meta">Not rated</span>'

    full_stars = int(n)
    half_star = n - full_stars >= 0.5
    empty_stars = 5 - full_stars - int(half_star)

    rating_html = (
        "★" * full_stars
        + ("⯪" if half_star else "")
        + "☆" * empty_stars
    )

    return f'<span class="stars">{rating_html}</span>'
