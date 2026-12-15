import 'package:material_ui/material_ui.dart';

/// Translations, like t() in the Streamlit app.
///
/// Write texts in English and wrap them: `Text(tr(context, 'Sign out'))`.
/// In Korean, the text is looked up in [_ko]; anything missing stays in
/// English. To translate something new, add a line to [_ko].
String tr(BuildContext context, String english) {
  final language = Translations.of(context);
  if (language == 'ko') return _ko[english] ?? english;
  return english;
}

/// Like [tr], for texts with blanks: fills `{name}` with values[name].
/// Example: `trf(context, 'Moved to {shelf}.', {'shelf': 'Reading'})`.
String trf(BuildContext context, String english, Map<String, String> values) {
  var text = tr(context, english);
  values.forEach((key, value) => text = text.replaceAll('{$key}', value));
  return text;
}

/// Gives every screen the current language and redraws them when it changes.
/// Placed around the whole app in main.dart.
class Translations extends InheritedWidget {
  const Translations({required this.language, required super.child, super.key});

  final String language;

  static String of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Translations>()?.language ??
      'en';

  @override
  bool updateShouldNotify(Translations oldWidget) =>
      language != oldWidget.language;
}

const _ko = {
  // Tabs
  'My Bookshelf': '내 책장',
  'Search': '검색',
  'Search books': '책 검색',
  'For you': '추천',
  'Profile': '프로필',

  // Shelves (saved in English, shown translated)
  'Want to read': '읽고 싶은 책',
  'Reading': '읽는 중',
  'Read': '읽은 책',
  'Not for me': '취향 아님',

  // Profile
  'Name': '이름',
  'Reader': '독자',
  'Auto': '자동',
  'Your name': '내 이름',
  'Save': '저장',
  'Cancel': '취소',
  'Saved.': '저장했어요.',
  'Settings': '설정',
  'Language': '언어',
  'Dark mode': '다크 모드',
  'Account': '계정',
  'Sign out': '로그아웃',
  'Delete account': '계정 삭제',
  'Delete your account?': '계정을 삭제할까요?',
  'This permanently deletes your account, shelves, ratings and notes. It cannot be undone.':
      '계정과 책장, 평점, 메모가 모두 영구 삭제돼요. 되돌릴 수 없어요.',
  'Delete': '삭제',
  'Could not load your profile.': '프로필을 불러오지 못했어요.',
  'Try again': '다시 시도',

  // My Bookshelf
  'All shelves': '전체 책장',
  'No books yet': '아직 책이 없어요',
  'No books on this shelf yet.': '이 책장에는 아직 책이 없어요.',
  'Your bookshelf is empty. Use Search to add your first book.':
      '책장이 비어 있어요. 검색에서 첫 책을 추가해 보세요.',
  'Could not load your bookshelf.': '책장을 불러오지 못했어요.',
  'Move or remove': '옮기기 또는 삭제',
  'Move to {shelf}': '{shelf}(으)로 옮기기',
  'Moved to {shelf}.': '{shelf}(으)로 옮겼어요.',
  'Remove': '삭제',
  'Removed "{title}".': '"{title}"을(를) 삭제했어요.',
  'Could not move the book:': '책을 옮기지 못했어요:',
  'Could not remove the book:': '책을 삭제하지 못했어요:',
  'Could not save the rating:': '평점을 저장하지 못했어요:',
  'Add a book to {shelf}': '{shelf}에 책 추가',
  'Clear': '지우기',

  // Search
  'Search by title or author': '제목이나 작가로 검색',
  'Search failed:': '검색하지 못했어요:',
  'Add to shelf': '책장에 추가',
  'On a shelf': '책장에 있음',
  'Added to {shelf}.': '{shelf}에 추가했어요.',
  'Added "{title}" to {shelf}.': '"{title}"을(를) {shelf}에 추가했어요.',
  'This book is already on one of your shelves.': '이미 책장에 있는 책이에요.',
  'Could not add the book:': '책을 추가하지 못했어요:',

  // Book page
  'Unknown author': '작가 미상',
  'Add to a shelf': '책장에 추가하기',
  'On your shelf': '내 책장',
  'Your rating': '내 평점',
  'Rating cleared.': '평점을 지웠어요.',
  'Rated {stars} ★.': '{stars} ★을 줬어요.',
  'Removed from your shelves.': '책장에서 삭제했어요.',
  'Published': '출판일',
  'Publisher': '출판사',
  'Pages': '쪽수',
  'About this book': '책 소개',
  '{average} from {count} ratings on {source}':
      '{source} 평점 {average} ({count}명)',
  'Show more': '더 보기',
  'Show less': '접기',
  'No description available for this book.': '이 책은 소개 글이 없어요.',
  'Some details could not be loaded.': '일부 정보를 불러오지 못했어요.',
  'Could not load your shelf:': '책장 정보를 불러오지 못했어요:',
  'Something went wrong:': '문제가 생겼어요:',

  // For you
  'Finding books for you...': '추천할 책을 찾고 있어요...',
  'Put a few books you liked on Read and rate them, and picks for you will show up here.':
      '재밌게 읽은 책을 읽은 책에 추가하고 별점을 주면 여기에 추천이 나타나요.',
  'More by {name}': '{name}의 다른 책',
  'More in {name}': '{name} 분야 추천',
  'Refresh picks': '추천 새로고침',
  'Could not load picks for you.': '추천을 불러오지 못했어요.',
    // For you (ML) — paste these inside const _ko = { ... }, under the other For you lines
  'Rate more books': '책을 더 평가해 주세요',
  'Rate books you have read, and picks made for your taste will show up here.':
      '읽은 책에 별점을 주면 내 취향에 맞춘 추천이 여기에 나타나요.',
  'Rate books': '책 평가하러 가기',
  'Because you liked {name}': '{name}을(를) 좋아했다면',
  'New authors for you': '새로 만나볼 작가',
  'Top picks for you': '나를 위한 추천',
  'Ranked by a model trained on your {n} ratings (typical error ±{mae}★).':
      '내 평점 {n}개로 학습한 모델로 순위를 매겼어요 (평균 오차 ±{mae}★).',
  'Ranked by similarity. Predicted ratings appear once they beat a simple guess.':
      '비슷한 순서로 골랐어요. 예상 평점은 단순 추정보다 정확해지면 나타나요.',


  // One-line note (book page)
  'One-line note': '한 줄 노트',
  'Add a line you loved from this book': '이 책에서 마음에 든 한 줄을 남겨 보세요',
  'Note saved.': '노트를 저장했어요.',
  'Add': '추가',
  // My notes (book page)
  'My notes': '내 노트',
  'Write a line or thought you loved…': '마음에 든 문장이나 생각을 적어 보세요…',
  'Add note': '노트 추가',
  'Page': '쪽',
  'Edit': '수정',
  'Undo': '되돌리기',
  'Note deleted.': '노트를 삭제했어요.',
  'Could not load your notes:': '노트를 불러오지 못했어요:',
  'Could not save your note:': '노트를 저장하지 못했어요:',

  // My Bookshelf main page
  'Search books on your shelves': '내 책장에서 검색',
  'No books on your shelves match that.': '내 책장에 맞는 책이 없어요.',
  'Currently reading': '지금 읽는 책',
  'Shelves': '책장',
  '{n} book': '{n}권',
  '{n} books': '{n}권',
  '{read} / {pages} pages · {percent}% complete · {left} remaining':
      '{read} / {pages}쪽 · {percent}% 읽음 · {left}쪽 남음',
  'On page {read}': '{read}쪽까지 읽음',
  'Current page': '현재 쪽',
  'Update': '업데이트',
  'Update page': '쪽수 기록',
  'Reading progress': '읽기 진행 상황',
  'Page {read} of {pages}': '{pages}쪽 중 {read}쪽',
  'Progress saved.': '진행 상황을 저장했어요.',
  'Could not save your progress:': '진행 상황을 저장하지 못했어요:',
};
