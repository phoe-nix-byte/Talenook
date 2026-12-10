"""Your taste, learned from your shelf.

Two pieces, both on top of book embeddings (services/embeddings.py):

1. Taste vector: a rating-weighted average of the embeddings of books you've
   read. Weight = rating - 3, so 5★ pulls strongly towards a book, 1★ pushes
   away, 3★ is neutral. Candidates are scored by cosine similarity to it.

2. Personal rating model: Ridge regression, X = embedding (384 dims),
   y = your rating (0.5-5). Predicts how many stars you'd give a book.

Why Ridge and not LightGBM: you have tens of rated books and 384 features
(p >> n). Gradient-boosted trees need hundreds+ of rows to find splits
that generalise, and would mostly memorise here. Ridge is a linear model
with an L2 penalty that shrinks weights towards zero, which is the right
bias for small n, dense, already-meaningful embedding dimensions. Alpha is
picked by efficient leave-one-out CV (RidgeCV), and the model is only used
when its leave-one-out error beats the "always predict your average" baseline.
"""

from dataclasses import dataclass

import numpy as np
from sklearn.linear_model import RidgeCV

MIN_RATINGS = 8              # fewer labelled books -> cosine similarity only
DISLIKE_RATING = 1.0         # "Not for me" without stars counts as 1★
UNRATED_READ_WEIGHT = 0.5    # finished but unrated: a mild positive signal
ALPHAS = np.logspace(-3, 3, 25)


def labelled(books):
    """(book, rating) pairs used for training. Ratings may be halves."""
    out = []
    for b in books:
        r = float(b.get("rating") or 0)
        if r > 0:
            out.append((b, r))
        elif b["status"] == "Not for me":
            out.append((b, DISLIKE_RATING))
    return out


def taste_weights(books):
    """(book, weight) pairs that make up the taste vector."""
    pairs = [(b, r - 3.0) for b, r in labelled(books)]
    seen = {b["olid"] for b, _ in pairs}
    pairs += [
        (b, UNRATED_READ_WEIGHT) for b in books
        if b["olid"] not in seen and b["status"] in ("Read", "Reading")
    ]
    return [(b, w) for b, w in pairs if w != 0]


def taste_vector(emb, weights):
    """Weighted sum of embeddings, normalised; None if nothing to go on."""
    w = np.asarray(weights, dtype=np.float32)
    if not len(w) or w.max() <= 0:
        return None  # need at least one book you liked
    v = (w[:, None] * emb).sum(axis=0)
    n = np.linalg.norm(v)
    return v / n if n else None


@dataclass
class RatingModel:
    model: RidgeCV
    n: int
    alpha: float
    loo_mae: float        # leave-one-out mean absolute error, in stars
    baseline_mae: float   # same, for "always predict the mean rating"

    @property
    def useful(self):
        return self.loo_mae < self.baseline_mae

    def predict(self, emb):
        return np.clip(self.model.predict(emb), 0.5, 5.0)


def _loo_mae(X, y):
    """Leave-one-out MAE of RidgeCV (alpha re-chosen in every fold)."""
    errs = []
    for i in range(len(y)):
        mask = np.arange(len(y)) != i
        m = RidgeCV(alphas=ALPHAS).fit(X[mask], y[mask])
        pred = np.clip(m.predict(X[i:i + 1])[0], 0.5, 5.0)
        errs.append(abs(pred - y[i]))
    return float(np.mean(errs))


def _baseline_mae(y):
    n = len(y)
    loo_means = (y.sum() - y) / (n - 1)
    return float(np.mean(np.abs(y - loo_means)))


def fit_rating_model(emb, ratings):
    """RatingModel, or None when there are too few (or too uniform) ratings."""
    y = np.asarray(ratings, dtype=float)
    if len(y) < MIN_RATINGS or y.std() == 0:
        return None
    model = RidgeCV(alphas=ALPHAS).fit(emb, y)
    return RatingModel(
        model=model,
        n=len(y),
        alpha=float(model.alpha_),
        loo_mae=_loo_mae(emb, y),
        baseline_mae=_baseline_mae(y),
    )
