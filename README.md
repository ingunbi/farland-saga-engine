# Farland Saga Engine

파랜드 택틱스 1의 전투 규칙을 분석하며 만드는 Godot 기반 macOS 리메이크 엔진입니다. 원작 규칙을 유지하면서 마우스·키보드 조작과 화면 구성을 개선하는 것이 목표입니다.

현재 개발 버전은 **0.13.0**입니다. 로컬 데이터로 전투 1~30장을 잇는 경로와 장 시작 자동 기록을 지원합니다. Mac에서는 전장의 픽셀 정렬, 체력 표시, 마법 대상 표시를 개선했습니다. 전체 캠페인의 플레이 검증과 후반 일부 연출·음원은 남아 있습니다. [검증 범위와 남은 작업](docs/STATUS.md)을 확인해 주세요.

## 코드와 게임 자료

이 저장소에는 직접 작성한 구현 코드·해독 도구·검사 코드만 포함합니다. **원본 게임, 패치, 이미지, 음원, 대사, 맵·캐릭터·마법 데이터, 그 자료에서 생성한 JSON·이미지, 리소스가 포함된 앱은 배포하지 않습니다.**

게임을 실행하려면 별도로 보유한 원본 설치 자료로 로컬 리소스를 생성해야 합니다. [ASSETS.md](ASSETS.md)의 경로와 제외 정책을 참고해 주세요. 저장소를 복제하는 것만으로 게임이 바로 실행되지는 않습니다.

## 개발 환경

- Godot 4.7 계열, GL Compatibility 렌더러
- Python 3.10 이상
- macOS 앱 빌드에는 설치된 Godot 실행 파일과 `codesign` 필요. 기본 빌드에서 로컬 배경음을 준비할 때는 `swiftc`와 `ffmpeg`도 필요

```sh
python3 -m venv local_private/venv
. local_private/venv/bin/activate
python3 -m pip install -r requirements.txt
export FARLAND_ASSET_SOURCE="/absolute/path/to/Farland Saga"
python3 tools/prepare_assets.py
python3 build_native.py
```

`GODOT_BIN`으로 Godot 실행 파일을 지정할 수 있습니다. 기본값은 `/Applications/Godot.app/Contents/MacOS/Godot`입니다. 앱은 `builds/FarlandTacticsRemake.app`에 만들어집니다. 이미 준비한 리소스로 다시 빌드하려면 `python3 build_native.py --reuse-prepared-assets`를 사용하세요. 빌드 스크립트는 앱을 실행하지 않습니다.

Mac판 설정에서 전장 정수 배율과 게임 UI 크기(85%, 100%, 115%)를 따로 지정할 수 있습니다. 전체 지도(`M`)는 화면에 한꺼번에 표시하기 위해 필요할 때 소수 배율로 축소합니다.

## 검사

리소스 없이 가능한 검사는 다음과 같습니다.

```sh
python3 test_apd_parser.py
python3 tools/test_public_tree.py
python3 tools/check_public_tree.py
```

원본 자료와 로컬 생성 참조 데이터가 있으면 `test_mac07.gd`부터 `test_mac12.gd`, `test_campaign_data.gd`를 Godot headless 모드에서 실행할 수 있습니다. `tools/prove_*.py`는 제한된 원본 루틴을 CPU 에뮬레이터에서 실행해 참조값을 만듭니다. 이 검사는 실제 앱 플레이 검증을 대신하지 않습니다.

```sh
"${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}" --headless --path . --script test_mac12.gd
```

자동 전투·UI 재생용 개발 플래그는 테스트나 플레이 의도가 있을 때만 사용하세요. 현재 개발 검증은 사용자의 실제 플레이와 구분합니다.

## 기여와 커밋

```sh
git config core.hooksPath .githooks
```

`.gitignore`는 허용한 소스 파일만 포함하는 방식입니다. 커밋 훅과 CI에서 인덱스의 경로·텍스트·심볼릭 링크·바이너리 및 일부 자격 증명 패턴을 검사합니다. 원본 자료에서 추출한 데이터는 검사 통과 여부와 관계없이 커밋하지 마세요. 버그 제보에도 원본 자료가 들어간 스크린샷·세이브·로그를 무심코 첨부하지 않도록 내용을 먼저 확인해 주세요.

## 라이선스

직접 작성한 코드는 [MIT License](LICENSE)입니다. 이 라이선스는 원본 게임이나 그 리소스에 적용되지 않습니다. 원작 권리자와 무관한 비공식 개발 프로젝트입니다.
