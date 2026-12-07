import base64
from pathlib import Path

import html
import random
import time

import streamlit as st

from config import APP_NAME, TAGLINE, SUBTAGLINE

ASSETS = Path(__file__).resolve().parent.parent / "assets"

def _logo_uri():
    name = "booknest-icon-dark.svg" if st.session_state.get("dark_mode") else "booknest-icon.svg"
    data = base64.b64encode((ASSETS / name).read_bytes()).decode()
    return f"data:image/svg+xml;base64,{data}"

QUOTES = [
    ("The only thing that you absolutely have to know, is the location of the library.", "Albert Einstein"),
    ("Reading is essential for those who seek to rise above the ordinary.", "Jim Rohn"),
    ("A reader lives a thousand lives before he dies. The man who never reads lives only one.", "George R.R. Martin"),
    ("I have always imagined that Paradise will be a kind of library.", "Jorge Luis Borges"),
    ("Books are a uniquely portable magic.", "Stephen King"),
    ("Reading is to the mind what exercise is to the body.", "Joseph Addison"),
    ("Once you learn to read, you will be forever free.", "Frederick Douglass"),
    ("Reading is a discount ticket to everywhere.", "Mary Schmich"),
    ("Books are mirrors: you only see in them what you already have inside you.", "Carlos Ruiz Zafón"),
    ("Reading is a conversation. All books talk. But a good book listens as well.", "Mark Haddon"),
    ("A book is a dream that you hold in your hands.", "Neil Gaiman"),
    ("Reading is an exercise in empathy; an exercise in walking in someone else's shoes for a while.", "Malorie Blackman"),
    ("The more that you read, the more things you will know. The more that you learn, the more places you'll go.", "Dr. Seuss"),
    ("Reading is a basic tool in the living of a good life.", "Mortimer J. Adler"),
    ("A book is a gift you can open again and again.", "Garrison Keillor"),
    ("Reading gives us someplace to go when we have to stay where we are.", "Mason Cooley"),
    ("Books are the plane, and the train, and the road. They are the destination and the journey. They are home.", "Anna Quindlen"),
    ("Not all those who wander are lost.", "J.R.R. Tolkien"),
    ("That’s the thing about books. They let you travel without moving your feet.", "Jhumpa Lahiri"),
    ("A room without books is like a body without a soul.", "Marcus Tullius Cicero"),
    ("The man who does not read has no advantage over the man who cannot read.", "Mark Twain"),
    ("Books are the quietest and most constant of friends; they are the most accessible and wisest of counselors, and the most patient of teachers.", "Charles W. Eliot"),
    ("Reading is a way for me to expand my mind, open my eyes, and fill up my heart.", "Oprah Winfrey"),
    ("Books are the treasured wealth of the world and the fit inheritance of generations and nations.", "Henry David Thoreau"),
]

def _recently_seen():
    """True if the splash already played in the last 30 minutes."""
    try:
        return time.time() - float(st.query_params.get("seen", 0)) < 1800
    except ValueError:
        return False


def show_splash(seconds=2.8):
    """Full-screen welcome with a random quote, only when the app is first opened."""
    if st.session_state.get("splash_done") or _recently_seen():
        st.session_state["splash_done"] = True
        return

    quote, author = random.choice(QUOTES)
    slot = st.empty()
    slot.markdown(
        '<div class="splash">'
        f'<img class="splash-logo" src="{_logo_uri()}" alt="{html.escape(APP_NAME)}">'
        f'<div class="splash-tag">{html.escape(TAGLINE)}</div>'
        f'<div class="splash-tag">{html.escape(SUBTAGLINE)}</div>'
        '<div class="splash-rule"></div>'
        f'<div class="splash-quote">“{html.escape(quote)}”</div>'
        f'<div class="splash-author">— {html.escape(author)}</div>'
        "</div>",
        unsafe_allow_html=True,
    )
    time.sleep(seconds)
    slot.empty()
    st.session_state["splash_done"] = True
    st.query_params["seen"] = str(int(time.time()))