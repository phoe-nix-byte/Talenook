"""Hover-and-click star rating with half stars (no iframe, works in dark mode)."""

import streamlit as st

_CSS = """
.sr { display: flex; justify-content: center; gap: 4px; user-select: none; cursor: pointer; }
.sr.left { justify-content: flex-start; }
.sr .star { position: relative; display: inline-block; line-height: 1.1; color: #C9822B; }
.sr .fill { position: absolute; left: 0; top: 0; overflow: hidden; white-space: nowrap; width: 0; }
"""

_JS = """
export default function ({ parentElement, data, setTriggerValue }) {
  parentElement.querySelectorAll('.sr').forEach((e) => e.remove());

  const value = Number(data.value || 0);
  const root = document.createElement('div');
  root.className = 'sr' + (data.align === 'left' ? ' left' : '');
  root.style.fontSize = (data.size || 32) + 'px';

  const stars = [];
  for (let i = 0; i < 5; i++) {
    const s = document.createElement('span');
    s.className = 'star';
    s.innerHTML = '☆<span class="fill">★</span>';
    root.appendChild(s);
    stars.push(s);
  }

  // Fill each star fully, half, or not at all
  const paint = (v) => stars.forEach((s, i) => {
    const f = Math.max(0, Math.min(1, v - i));
    s.querySelector('.fill').style.width = (f * 100) + '%';
  });

  stars.forEach((s, i) => {
    // Left half of a star = .5, right half = whole star
    s.addEventListener('mousemove', (e) => {
      const r = s.getBoundingClientRect();
      s.dataset.v = i + ((e.clientX - r.left) < r.width / 2 ? 0.5 : 1);
      paint(Number(s.dataset.v));
    });
    s.addEventListener('click', () => {
      const v = Number(s.dataset.v || i + 1);
      setTriggerValue('rating', v === value ? 0 : v);  // click your rating again to clear it
    });
  });
  root.addEventListener('mouseleave', () => paint(value));

  paint(value);
  parentElement.appendChild(root);
}
"""

_stars = st.components.v2.component("booknest_star_input", css=_CSS, js=_JS)


def star_input(value, key, size=32, align="center"):
    """Show stars at `value`. Returns the new rating right after a click, else None."""
    result = _stars(
        data={"value": float(value or 0), "size": size, "align": align},
        key=key,
        on_rating_change=lambda: None,
    )
    return result.rating
