# Week09 실행 및 캡처 안내

PR: https://github.com/kiwi13ird/movieLog/pull/10 (`week09` → `week08`)

제출 양식: [week09-submission.md](week09-submission.md)

브랜치: `week09`. 일반 실행은 실제 TMDB와 MovieLog `/v8` API를 사용합니다. 테스트용 fixture는 일반 실행에 연결하지 않습니다. 홈 인기 영화 5개는 유지합니다.

## 실행

프로젝트 폴더 `/Users/gyuri/development/movielog` 터미널에서:

```sh
git switch week09
flutter pub get
flutter emulators --launch Medium_Phone
flutter devices
flutter run -d emulator-5554
```

`flutter devices`의 Android ID가 다르면 마지막 명령의 ID를 바꿉니다. 이미 실행한 앱의 hot reload만으로 경로·Provider 변경이 반영되지 않으면 `flutter run` 터미널에서 `q`로 끝내고 위 명령으로 다시 실행합니다. 기존 `.env`의 `TMDB_ACCESS_TOKEN`을 사용합니다. `.env`나 토큰을 영상에 보여 주지 않습니다.

회원가입 후 실제 계정으로 로그인하거나 기존 계정으로 로그인합니다. v8 로그인에서 기존 계정이 거절되면 이메일·비밀번호와 서버 응답을 확인합니다. 토큰 만료가 계정 삭제를 의미하지는 않습니다. 새 회원가입을 반복할 필요는 없습니다.

## 촬영 전 준비

- 별점·즐겨찾기를 아직 등록하지 않은 영화 2~3개를 정합니다. 이미 평점이 있으면 통합 등록은 `RATING409_1`입니다. 필요하면 마이페이지의 현재 세션 평점에서 본인이 만든 평점을 삭제하거나 다른 영화를 선택합니다.
- 영화 목록 기본 설정은 **무한 스크롤**입니다. AppBar 오른쪽 점 세 개 → **더 보기 버튼**을 선택하면 Required의 더 보기를 촬영할 수 있습니다. **무한 스크롤**을 선택하면 Challenge로 돌아옵니다.
- 자동 검색 결과는 TMDB 실제 응답에 따라 달라집니다. `어벤져스`, `기생충` 등으로 검색하고 결과 없음은 임의의 긴 문자열을 사용합니다.
- 네트워크 오류는 Android 설정에서 Wi-Fi와 모바일 데이터를 모두 끄고 재현합니다. 다시 켠 뒤 재시도합니다. 로그인 상태는 유지돼야 합니다. 실제 네트워크 실패를 사용하며 성공/실패 데이터를 임의로 바꾸는 스위치는 없습니다.

## 챌린지 캡처 순서

### A. 입력만으로 검색 — `week09-A-debounce.mp4`

1. 하단 **영화** → 상단 **돋보기**를 누릅니다.
2. `어벤져스`를 연속 입력하고 **키보드 검색/돋보기 버튼을 누르지 않은 채** 약 1초 기다립니다.
3. 검색 결과가 자동으로 나타나는 장면을 찍습니다. 입력이 멈춘 뒤 500ms에 검색합니다.
4. 검색어를 `기생충`으로 바꿉니다. 이전 결과가 비워지고 새 결과만 표시되는 장면을 찍습니다.
5. 결과 카드를 눌러 상세로 이동합니다.
6. 추가 확인: 검색어를 지우면 안내 화면, 키보드 검색을 누르면 500ms를 기다리지 않고 바로 검색합니다.

코드 증거: `lib/screens/movie_search_screen.dart`의 `_changed`, `_search`, `dispose`. 타이머 취소와 500ms, 빈 검색어 차단을 함께 캡처합니다. 응답 역전은 `PagedMoviesViewModel.generation`과 자동 테스트로 확인합니다. 빠른 입력 영상만으로 응답 역전 검증이 끝났다고 쓰지는 않습니다.

### B. 무한 스크롤 — `week09-B-infinite-scroll.mp4`

1. **영화** → 오른쪽 점 세 개 → **무한 스크롤**을 선택합니다.
2. 목록을 아래로 스크롤합니다. 끝에서 500px 이내가 되면 다음 page를 자동 조회합니다.
3. 기존 영화 카드가 유지되면서 하단 spinner가 보이고 새 카드가 아래에 붙는 장면을 찍습니다. 빠른 연결에서는 spinner가 짧게 보일 수 있습니다.
4. 하단의 개수·다음 페이지 표시와 터미널 `[TMDB page] 2` 로그를 함께 증거로 사용합니다.
5. 실패/재시도 증거: 아직 다음 page에 도달하기 전에 네트워크를 끄고 끝까지 스크롤 → **같은 페이지 재시도** 오류 → 네트워크 켜기 → 재시도 → 같은 page가 성공하는 과정을 찍습니다. 실패 중 자동 요청을 반복하지 않습니다.

코드 증거: `lib/screens/movie_list_screen.dart`의 `_onScroll`, `initState`, `dispose`, `lib/view_models/paged_movies_view_model.dart`의 중복 요청 차단과 성공 시에만 `nextPage` 증가.

### C. 평점·즐겨찾기 통합 저장 — `week09-C-movie-records.mp4`

1. **아직 즐겨찾기하지 않았고 평점도 없는 영화**의 상세로 들어갑니다. 북마크가 빈 상태인지 확인합니다.
2. **평점 남기기** → 별점 선택 → 코멘트 입력 → **즐겨찾기에도 추가** 체크 → 확인을 누릅니다.
3. 확인 버튼 로딩 → Dialog 닫힘 → **평점을 저장했습니다.** Snackbar → 북마크가 채워지는 장면을 찍습니다.
4. 뒤로가기 → 마이페이지 → **내 즐겨찾기**에서 같은 영화가 있는 화면을 찍습니다.
5. 마이페이지 → **내가 등록한 평점**에서 별점·코멘트도 함께 보이는 화면을 찍습니다. 이 평점 목록은 현재 로그인 세션에서 생성한 기록만 표시합니다.
6. 터미널의 `POST /v8/movie-records`, `201`, `rating + favorite=있음` 로그를 캡처합니다.

추가 증거:

- 체크를 끄고 다른 새 영화에 저장 → `rating + favorite=null`이 정상이며 북마크는 빈 상태입니다.
- 이미 즐겨찾기한 다른 영화 → Dialog에 체크박스가 없음 → 저장 로그가 `POST /v8/ratings`인지 확인합니다.
- 평점 수정 → 체크박스 없음 → 기존 `PATCH /v8/ratings/:id` 유지.
- 네트워크를 끈 채 확인 → Dialog 안 오류와 별점·코멘트·체크 상태 유지 → 네트워크 복구 후 본인이 재시도합니다. 타임아웃은 서버에서 성공했을 수 있으므로 POST가 자동 재전송되지 않습니다.
- 이미 평점을 등록한 영화를 다시 등록 → Dialog가 닫히고 `RATING409_1` Snackbar. 같은 요청을 반복하지 않습니다.

통합 저장 코드: `lib/data/models/movie_record.dart`, `lib/data/services/favorite_api_service.dart`의 `createRecord`, `lib/view_models/auth_view_model.dart`의 `createMovieRecord`, `lib/screens/movie_detail_screen.dart`, `lib/widgets/rating_dialog.dart`.

## Required도 함께 촬영하기

| 파일 이름 권장 | 조작 순서 | 확인할 장면 |
| --- | --- | --- |
| `01-favorite-toggle.mp4` | 상세 → 북마크 등록 → 해제 | 아이콘 자리 로딩, 북마크 변경, Snackbar |
| `02-favorites-return.mp4` | 등록 → 마이페이지 → 내 즐겨찾기 → 상세 → 해제 → 뒤로 | 해제한 영화가 목록에서 사라짐 |
| `03-empty.jpg` | 내 즐겨찾기의 모든 항목을 해제 → 목록 복귀 | 빈 목록 안내 |
| `04-list-error.jpg` | 네트워크 끄기 → 내 즐겨찾기 진입 | 목록 전체 오류와 다시 시도 |
| `05-pagination-retry.mp4` | 영화 점 세 개 → 더 보기 버튼 → 목록 끝 → 네트워크 끄고 더 보기 → 복구 후 재시도 | 기존 카드 유지, 같은 page 재조회 |
| `06-search-states.mp4` | 정상 검색 → 임의 긴 문자열 → 네트워크 끄고 새 검색 | 검색 결과·없음·오류 구분 |
| `07-account-switch.mp4` | 계정 A 즐겨찾기 → 로그아웃 → 계정 B 로그인 → 내 즐겨찾기 | B의 서버 목록만 표시 |
| `08-safe-api-log.jpg` | 위 동작 직후 실행 터미널 로그만 캡처 | v8 경로, 상태 코드, 토큰 `***`, 본문 생략 |

영화 한 건 정보 실패는 즐겨찾기 목록 자체 조회는 성공하고 그 영화의 TMDB 상세만 실패해야 합니다. 이 경우 `영화 #ID`, 이미지 placeholder, **이 영화 다시 조회**가 표시되고 정상 카드는 유지됩니다. 전체 오프라인은 한 건 실패의 증거가 아닙니다. 실제 서버에서 해당 조건이 발생하지 않으면 억지로 정상 영화 ID를 바꾸지 말고 자동 테스트 결과와 미재현 사유를 기록합니다.

401/409/404는 실제로 해당 응답이 발생했을 때만 증거로 제출합니다. 정상 계정의 앱 재시작은 세션 유지가 정상입니다. 재시작만으로 만료 화면이 나타나야 하는 것은 아닙니다. 오래된 세션의 응답은 `auth.isCurrent(sessionVersion)`으로 무시합니다. `AUTH401_2/3/4`만 세션을 정리하며, 네트워크 실패·403·즐겨찾기 404는 로그아웃하지 않습니다.

## Android 영상·사진 저장 방법

에뮬레이터 오른쪽 **…**에서 녹화 기능을 이용하거나 아래 명령을 사용합니다. PATH에 adb가 없으면 `$HOME/Library/Android/sdk/platform-tools/adb`로 바꿉니다.

```sh
mkdir -p artifacts/week09/captures
adb shell screenrecord /sdcard/week09-A.mp4
# 앱에서 A 순서를 수행한 뒤 위 녹화 터미널에서 Ctrl+C
adb pull /sdcard/week09-A.mp4 artifacts/week09/captures/week09-A-debounce.mp4
adb shell screencap -p /sdcard/week09-screen.png
adb pull /sdcard/week09-screen.png artifacts/week09/captures/week09-screen.png
```

B/C는 원격 파일 이름과 로컬 이름을 바꾸어 각각 녹화합니다. Mac 전체 화면 촬영 시 `⌘⇧5`로 에뮬레이터 영역만 선택합니다. 로그인 비밀번호 입력과 마이페이지 이메일은 촬영에서 제외하거나 공유 전에 가립니다. DevTools Network 원본 헤더에는 실제 토큰이 있을 수 있으므로 Authorization/로그인 본문을 펼쳐 촬영하지 않습니다. 앱의 안전 로그를 사용합니다.

촬영 파일 위치:
`/Users/gyuri/development/movielog/artifacts/week09/captures`

현재 파일들은 사용자가 위 순서로 촬영하면 생성됩니다. 자동 테스트 로그를 실제 계정 영상으로 제출하지 않습니다.

## 학습 문법 한 문장씩

- Map: `movieId`를 키로 TMDB 영화 정보를 빠르게 찾아 즐겨찾기와 결합한다.
- Future.wait: 독립적인 영화 상세 요청들이 끝날 때까지 기다리며, 이번 구현은 동시에 최대 5개만 실행한다.
- record: 장르와 검색어 또는 영화 ID와 조회 결과처럼 관련된 여러 값을 이름 붙여 함께 전달한다.
- interface: 구현 방식과 관계없이 클래스가 제공할 메서드 계약을 선언한다.
- mixin: SafeNotify로 여러 ViewModel에 dispose 이후 알림 방지 기능을 공통 적용한다.
- ValueKey: 세션 번호가 바뀌면 이전 계정의 ViewModel을 버리고 새 상태로 만든다.
- generation: 요청 시점 번호와 현재 번호를 비교하여 오래된 응답·오류·finally가 새 목록을 바꾸지 못하게 한다.

## 검증 범위

2026-11-29: v8 즐겨찾기 비로그인 실제 GET은 HTTP 401 / AUTH401_2를 확인했습니다. 실제 로그인 계정의 전체 v8 동작·영상은 위 순서대로 수동 확인이 필요합니다. 자동 테스트는 별도 테스트 객체를 주입하며 실제 서버 결과로 표시하지 않습니다.

검증 로그: `artifacts/week09/flutter-test.txt`, `flutter-analyze.txt`, `android-build.txt`. Android APK: `build/app/outputs/flutter-apk/app-debug.apk`.

최종 자동 검증: `flutter analyze` 오류 없음, `flutter test` 50개 통과, Android 디버그 APK 빌드 성공. 기존 주차 fixture 도구에는 별도의 테스트 즐겨찾기 서비스를 주입하여 일반 앱의 실제 서버 경로와 분리했습니다. 실제 로그인 계정으로 촬영한 Week09 영상은 아직 생성하지 않았습니다.
