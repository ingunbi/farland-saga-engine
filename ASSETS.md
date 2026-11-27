# 로컬 게임 리소스

원본 게임과 패치는 사용자가 별도로 준비합니다. 저장소에는 다운로드 링크나 재배포용 리소스를 포함하지 않습니다.

## 입력

`FARLAND_ASSET_SOURCE`를 원본 설치 폴더로 지정합니다. 다음 항목이 필요합니다.

- `FS.exe`
- `Data/`
- `MAP/`
- `Sprite/`
- `WAVE/`

현재 해독기의 EXE 주소와 데이터 구조는 개발에 사용한 원본 파일을 기준으로 합니다. 다른 언어판·패치판과의 호환성은 검증하지 않았습니다.

기존 개발 환경의 기본 위치는 `local_private/work/extracted/Farland Saga/`입니다. 원본 분할 압축 파일의 보관 위치는 `local_private/archives/`입니다. 두 디렉터리는 모두 Git에서 제외합니다.

## 생성 파일

`python3 tools/prepare_assets.py`는 입력을 해독해 로컬 파일을 생성합니다. 첫 맵 데이터가 이미 있으면 기존 검증본을 보존합니다. 없는 경우 원본에서 새로 해독합니다. 초기 해독 결과의 기능적 동등성과 전체 시각적 일치는 별개의 검증 대상입니다.

다음 자료는 전부 로컬 전용입니다.

- `animations/`, `audio/`, `portraits/`, `sprites/`, `stages/`, `terrain/`
- 루트의 `*.json`, `map.png`와 기타 이미지·텍스트 추출물
- `*.exe`, `*.dll`, `*.dat`, `*.map`, `*.apd`, 압축 파일과 디스어셈블리
- `builds/`의 앱, PCK 및 리소스가 들어 있는 배포 묶음
- `local_private/`의 원본·과거 분석 자료·이전 웹 시제품·비공개 검사 기록

이 자료들은 원본을 확보했거나 직접 추출했다고 해서 오픈소스 라이선스로 공개할 수 있는 것으로 취급하지 않습니다. CI나 GitHub Releases에도 첨부하지 않습니다.

## 로컬 배경음과 사용자 작성 대사

앱에 없는 배경음은 직접 만든 음원이나 사용할 권한이 있는 Ogg Vorbis 파일로 채울 수 있습니다. macOS에서는 `~/Library/Application Support/FarlandTacticsRemake/campaign-audio/`에 번호가 맞는 파일(예: `bgm15.ogg`)을 넣으세요. 앱에 같은 번호의 음원이 있으면 앱의 음원을 먼저 사용합니다. 이 폴더의 음원은 빌드나 Git에 포함되지 않습니다.

같은 사용자 데이터 폴더의 `campaign-additions.json`에 직접 작성한 도입·승리 대사를 넣을 수 있습니다. 다음 예시는 30장 승리 후 표시할 대사를 추가합니다.

```json
{"chapters":{"30":{"outro":[{"name":"작전 기록","text":"모든 전투를 마쳤습니다."}]}}}
```

## 보존과 안전장치

이전 작업 폴더에서 옮긴 원본 파일의 SHA-256 목록은 `local_private/original-resource-manifest.json`에 있습니다. Git에는 올리지 않습니다. 원본 자료가 담긴 입력과 출력은 별도로 백업하세요.

허용 목록 방식의 `.gitignore`, `tools/check_public_tree.py`, 커밋 훅과 CI를 함께 사용합니다. 파일 확장자 검사만으로 자료의 권리나 내용을 판정할 수는 없으므로, 소스 파일 안에도 원본 대사나 데이터 덤프를 붙여 넣지 마세요.
