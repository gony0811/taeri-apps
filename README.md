# 태리의 놀이터

태리를 위한 iPad 놀이 모음 앱이에요. 홈은 초록 플레이매트 위 S자 선로를 달리는 기차에서 칸(놀이)을 고르는 화면이에요. (iPad A16 기준, 가로·세로 모두 지원)

## 놀이
- **색칠공부** — [taeri-coloring](../taeri-coloring)의 색칠공부를 그대로 옮겨 왔어요 (`TaeriApps.swiftpm/Coloring/`).
- **숨은그림 찾기** — 큰 그림을 손가락으로 끌고 두 손가락으로 벌려 확대하며 숨은 친구들을 찾아요.
  - 장소 3곳: 숲속 캠핑장(10개), 북적북적 시장 마을(10개), 눈 오는 겨울 마을(9개)
  - 모든 장소에 **태리**(노란 원피스 + 빨간 리본)가 한 번씩 숨어 있어요
  - 빨간 열매 덤불·텐트·집 문·상자·눈 더미·선물·이글루는 톡 누르면 열려요. 안에 목표물이 숨어 있기도 해요
  - 사람·동물을 누르면 폴짝 뛰어요
  - 아래 목록에서 그림을 누르면 힌트가 나오고, **어디쯤?** 을 누르면 그쪽으로 데려가 주황 동그라미로 알려 줘요
  - 찾은 것은 빨간 동그라미로 표시되고 자동 저장돼요. 다 찾으면 축하 화면이 나와요
- **그림 그리기** — 빈 도화지에 연필·브러시·마커·크레용으로 자유롭게 그려요 (`TaeriApps.swiftpm/Drawing/`).
  - 손가락·Apple Pencil·마우스 지원, 필압이 있으면 선 굵기에 반영돼요
  - 레이어·되돌리기/다시 실행·도화지 색·채우기·확대/이동
  - 그리는 내용은 자동 저장되고, **저장**으로 사진 앨범·공유로 보낼 수 있어요
  - 홈 타일 아이콘: `Assets.xcassets/PlayDrawing.imageset` (반짝이는 연필+색 낙서)

## 실행 (Swift Playgrounds)
1. `TaeriApps.swiftpm` 폴더를 압축해서 iPad의 **파일** 앱에 넣고 압축을 풀어요.
2. `TaeriApps.swiftpm`을 누르면 Swift Playgrounds에서 열려요. ▶︎(실행)를 눌러요.

Mac에서는 Xcode로 `TaeriApps.swiftpm`을 열어 실행할 수 있어요.

## 고치는 곳
- 홈(기차 런처): `TrainHome.swift` — 칸은 `PlayKind.allCases`를 따라가요
- 새 놀이 추가: `App.swift`의 `PlayKind`에 한 줄 + `RootView`에 화면 연결 (홈 칸은 자동 추가)
- 새 장소 추가: `Seek/SeekScenes.swift`에 함수를 만들고 `all`에 추가
- 그림 그리기 도구·저장: `Drawing/DrawingStore.swift`, 화면은 `Drawing/DrawingView.swift`
- 색칠 그림을 바꿨다면: taeri-coloring에서 `node tools/make-swift-pictures.js` 실행 후
  생긴 `PictureData.swift`를 `TaeriApps.swiftpm/Coloring/`에도 복사해요
