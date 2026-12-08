# 소소 (SOSO)

> 소중한 사람과 목소리로 안부를 주고받는 iOS 앱

소소는 부모님, 연인, 친구처럼 가까운 관계끼리 짧은 목소리를 녹음해 주고받는 앱이에요.
"사랑해" 같은 큰 말보다, 오늘 뭐 먹었는지 묻는 한 마디처럼 소소한 안부를 나누는 데 초점을 맞췄어요.

## 주요 기능

- **캐릭터·배경 꾸미기**: 처음 시작할 때 나를 대신할 캐릭터 '소곤이'의 색과 배경을 골라요.
- **관계 카드 홈**: 연결된 상대의 캐릭터 카드를 넘겨 가며 목소리를 보낼 사람을 골라요.
- **오늘의 질문 녹음**: 관계 종류(부모님, 연인, 친구, 형제자매 등)에 맞는 질문에 답하며 목소리를 녹음해 보내요.
- **가까운 폰과 주고받기**: MultipeerConnectivity로 주변 기기와 목소리 파일을 주고받아요.
- **감정 태그**: 받은 목소리를 듣고 느낀 감정을 태그로 남겨 나만 볼 수 있게 정리해요.
- **앨범·캘린더**: 주고받은 목소리를 태그별 앨범이나 날짜별 캘린더에서 다시 들어요.

## 기술 스택

- Swift, SwiftUI
- AVFoundation (녹음·재생)
- MultipeerConnectivity (기기 간 전송)
- Observation (`@Observable` 기반 상태 관리)

## 폴더 구조

```
Main/
├── App/          앱 시작, 화면 전환
├── Features/     화면별 기능 (Home, Album, Player, Onboarding, Customize, Settings 등)
├── Components/   여러 화면에서 같이 쓰는 UI 조각
├── Models/       데이터 모델, 앱 흐름(AppFlow)
├── Services/     녹음, 재생, 저장, 기기 연결
├── Resources/    질문 데이터 (questions.json)
└── Assets.xcassets
```

## 실행 방법

1. Xcode 16 이상을 준비해요. (최소 지원 버전: iOS 17.6)
2. 이 저장소를 내려받아요.
   ```bash
   git clone https://github.com/<계정>/SOSO.git
   ```
3. `Main.xcodeproj`를 Xcode로 열어요.
4. 스킴 `MyApp`을 고르고 시뮬레이터나 실기기에서 실행해요.
   - 실기기에서 실행할 때는 **Signing & Capabilities**에서 본인의 Team으로 바꿔 주세요.
   - 목소리 주고받기는 같은 와이파이·블루투스 범위 안의 실기기 2대에서 확인할 수 있어요.

## 만든 사람

- 이수민: 디자인 (캐릭터, 일러스트, UI, BI)
- 한민석: 기획, 개발

## Copyright
본 저장소의 디자인(캐릭터 '소곤이', 일러스트, UI 디자인, BI)의 저작권은 이수민에게 있으며,
사전 동의 없는 복제·수정·사용을 금합니다.
© 2026 이수민, 한민석. All rights reserved.
