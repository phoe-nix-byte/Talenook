"""UI translations. English text is the key; add a line to KO to translate it.

Use t("English text") anywhere text is shown. Text with {placeholders} is
filled in with t("Add a book to {shelf}", shelf=...).
Shelf names are stored in English in the database and only translated on screen.
"""

import streamlit as st

LANGUAGES = {"en": "English", "ko": "한국어"}

KO = {
    # Shelves
    "Want to read": "읽고 싶은 책",
    "Reading": "읽는 중",
    "Read": "읽은 책",
    "Not for me": "나와 맞지 않는 책",

    # Header, tabs, settings
    "Track what you want to read, what you're reading, and what you've finished.":
        "읽고 싶은 책도, 읽고 있는 책도, 다 읽은 책도 모두 한곳에.",
    "📚 My Bookshelf": "📚 나의 서재",
    "🔎 Search books": "🔎 검색",
    "✨ For you": "✨ 책 둘러보기",
    "📊 Dashboard": "📊 독서 현황",
    "Settings": "설정",
    "Language": "언어",
    "Dark mode": "다크 모드",

    # Bookshelf
    "Nothing here yet. Use the Search tab to find your next book.":
        "아직 책이 없어요. 책 검색 탭에서 다음 책을 찾아보세요.",
    "You're not reading anything right now.": "지금 읽고 있는 책이 없어요.",
    "Finished books will show up here.": "다 읽은 책이 여기에 표시돼요.",
    "Books you decided aren't for you will show up here.": "취향이 아닌 책이 여기에 표시돼요.",
    "Currently reading": "읽는 중",
    "Shelves": "책장",
    "{n} books": "{n}권",
    "{n} book": "{n}권",
    "← All shelves": "← 전체 책장",
    "Update progress / shelf": "진행률 / 책장 변경",
    "{pct}% complete": "{pct}% 완료",
    "🔍  Add a book to {shelf}": "🔍  {shelf}에 책 추가",
    "🔍  Search books on your shelves": "🔍  내 책장에서 검색",
    "No books on your shelves match that.": "책장에 일치하는 책이 없어요.",
    "＋ Add": "＋ 추가",
    "✓ On your shelf": "✓ 내 책장에 있음",
    "Added “{title}” to {shelf}": "“{title}”을(를) {shelf}에 추가했어요",
    "Unknown author": "작가 미상",

    # Book card
    "📖 {cur} / {total} pages · {pct}% complete": "📖 {cur} / {total}쪽 · {pct}% 완료",
    "{n} pages remaining": "{n}쪽 남음",
    "Currently on page": "현재 페이지",
    "Update progress": "진행률 업데이트",
    "Reading progress updated! 📚": "진행률을 업데이트했어요! 📚",
    "Add the total page count to track your progress.": "진행률을 보려면 전체 쪽수를 입력하세요.",
    "Finished {date}": "{date}에 완독",
    "{n} pages": "{n}쪽",
    "Update / rate / notes": "업데이트 / 평점 / 메모",
    "Close update / rate / notes": "업데이트 / 평점 / 메모 닫기",
    "Your rating": "내 평점",
    "Shelf": "책장",
    "Total pages: {n}": "전체 쪽수: {n}",
    "Unavailable": "정보 없음",
    "Notes": "메모",
    "Save": "저장",
    "Remove": "삭제",
    "Book updated!": "저장했어요!",

    # Book page
    "← Back": "← 뒤로",
    "by {author}": "{author} 지음",
    "Loading ratings...": "평점 불러오는 중...",
    "{n} ratings on {source}": "{source} 평점 {n}개",
    "{n} rating on {source}": "{source} 평점 {n}개",
    "No public ratings yet": "아직 평점이 없어요",
    "Choose a shelf": "책장 선택",
    "Moved to {shelf}": "{shelf}(으)로 옮겼어요",
    "Your rating: {r}": "내 평점: {r}",
    "not rated yet": "아직 평가 안 함",
    "Not rated": "평가 안 함",
    "About this book": "책 소개",
    "Loading description...": "소개 불러오는 중...",
    "No description available for this book.": "이 책의 소개가 없어요.",

    # Search
    "🔍  Search by title or author": "🔍  제목이나 작가로 검색",
    "Start typing a title or author.": "제목이나 작가를 입력해 보세요.",
    "Searching...": "검색 중...",
    "All results for “{term}” ({n})": "“{term}” 전체 검색 결과 ({n})",
    "Can't find it? Press Enter to see all results.": "찾는 책이 없나요? Enter를 눌러 전체 결과를 보세요.",
    "No books found. Try another title or author.": "책을 찾지 못했어요. 다른 제목이나 작가로 검색해 보세요.",
    "← Back to results": "← 검색 결과로",
    "Book Preview": "책 미리보기",
    "Author": "작가",
    "First published": "첫 출간",
    "Pages": "쪽수",
    "Source": "출처",
    "✓ Already on your shelf": "✓ 이미 내 책장에 있음",
    "Already on your shelf.": "이미 내 책장에 있어요.",
    "Add this book to:": "이 책을 추가할 책장:",
    "View preview": "미리보기",

    # For you
    "Finding books you might like...": "좋아할 만한 책을 찾는 중...",
    "Rate a few books you've read (4★ or higher) and picks for you will show up here.":
    "읽은 책 몇 권에 평점을 주면(4★ 이상) 여기에 추천이 나타나요.",
    "No new recommendations right now.": "지금은 새 추천이 없어요.",
    "Try again": "다시 시도",
    "Picked from the subjects of books you've enjoyed.": "재미있게 읽은 책의 주제를 바탕으로 골랐어요.",
    "Similar to: {title}": "비슷한 책: {title}",

    # For you feed
    "Because you read {title}": "{title}을(를) 재밌게 읽었다면",
    "More in {subject}": "{subject} 분야 추천",
    "More by {author}": "{author}의 다른 책",
    "More picks for you": "이런 책은 어때요?",
    "You might rate it ★ {stars:.1f}": "예상 평점 ★ {stars:.1f}",
    "Rate this book:": "평점 남기기:",
    "Rated “{title}” {stars} ★": "“{title}”에 {stars} ★을 줬어요",
    "Rating cleared": "평점을 지웠어요",
    "How these are picked": "추천 방식",
    "← Back to For you": "← 추천으로 돌아가기",
    "↻ Refresh picks": "↻ 추천 새로고침",

    # For you (ML recommendations)
    "Rate a few books you've read and picks for you will show up here.":
    "읽은 책 몇 권에 평점을 주면 여기에 추천이 나타나요.",
    "You'd rate it: **★ {stars:.1f}**": "예상 평점: **★ {stars:.1f}**",
    "Ranked by a model trained on your {n} ratings (typical error ±{mae:.1f}★).":
    "내 평점 {n}개로 학습한 모델로 순위를 매겼어요 (평균 오차 ±{mae:.1f}★).",
    "Ranked by similarity to books you've rated. Rate {k} more to see predicted ratings.":
    "평점을 준 책과 비슷한 순서로 골랐어요. {k}권 더 평가하면 예상 평점이 보여요.",
    "Ranked by similarity. Predicted ratings appear once they beat a simple guess.":
    "비슷한 순서로 골랐어요. 예상 평점은 단순 추정보다 정확해지면 나타나요.",
    "Model details": "모델 정보",
    "Ridge regression on 384-dim text embeddings · {n} rated books · α = {alpha:.3g}":
    "Ridge regression on 384-dim text embeddings · rated books {n}권 · α = {alpha:.3g}",
    "Leave-one-out error: {mae:.2f}★ (always guessing your average: {base:.2f}★)":
    "Leave-one-out 오차: {mae:.2f}★ (항상 평균으로 추정할 때: {base:.2f}★)",


    # Dashboard
    "Books read": "읽은 책",
    "Pages read": "읽은 쪽수",
    "Avg rating": "평균 평점",
    "Reading now": "읽는 중",
    "Day streak": "연속 독서일",
    "Pages / day (30d)": "하루 쪽수 (30일)",
    "Add and finish a few books and your reading stats will show up here.":
        "책을 추가하고 몇 권 다 읽으면 독서 통계가 여기에 나타나요.",
    "{n} pages in the last year": "지난 1년간 {n}쪽",
    "Update your progress on a book and today gets its first square.":
        "책 진행률을 업데이트하면 오늘 칸이 채워져요.",
    "Reading activity": "독서 활동",
    "Books finished per month": "월별 완독한 책",
    "My ratings": "내 평점 분포",
    "Most-read authors": "가장 많이 읽은 작가",
    "Finish a few books to see your top authors.": "책을 몇 권 다 읽으면 자주 읽은 작가가 보여요.",
    "Less": "적음",
    "More": "많음",
}

TRANSLATIONS = {"ko": KO}


def lang():
    return st.session_state.get("lang", "en")


def t(text, **values):
    """Translate `text` into the chosen language (English if no translation)."""
    out = TRANSLATIONS.get(lang(), {}).get(text, text)
    return out.format(**values) if values else out
