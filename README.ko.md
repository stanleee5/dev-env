# dev-env

[English](README.md) | **한국어**

호스트나 Ubuntu 기반 ML 이미지에 Zsh, tmux, Neovim, 모니터링 도구와 코딩 에이전트를 설치합니다. 기존 Python 패키지와 pip 설정은 그대로 유지합니다.

## 호스트

전체 설치에는 Bash 5 이상, Zsh, tmux, Git, curl, jq, ripgrep, Python 3, C 컴파일러, ImageMagick이 필요합니다. macOS에서는 누락된 모니터링 도구와 언어 서버를 Homebrew로 설치합니다.

```bash
bash install.sh                    # 전체 설치
bash install.sh monitoring         # 모니터링만 설치
bash install.sh zsh tmux nvim      # 원하는 모듈 선택
bash install.sh agents             # claude, agy, codex 개별 선택 가능
```

- **모니터링** — macOS와 Linux에 btop을 설치합니다. Linux에는 NVIDIA GPU용 nvitop을, Docker에는 htop도 포함합니다.
- **Neovim** — npm과 Node.js 20 이상이 있으면 재사용하고, 없으면 Node.js 24를 설치합니다. Ghostty나 Herdr에서는 `nvim image.png`로 이미지를 열 수 있습니다.
- **Python** — nvitop과 Neovim용 Ruff가 없으면 각각 독립된 `uv tool` 환경에 설치합니다. 노트북과 프로젝트 의존성은 프로젝트별로 관리하세요.
- **Codex** — [상태줄](config/codex/config.toml)에 모델·추론 수준, 남은 컨텍스트, 경로, 브랜치, 사용 한도를 표시합니다. 기존 설정이 있으면 격리된 TOML 편집기로 상태줄만 병합합니다.

## Docker

저장소 루트에서 빌드하세요. GPU가 없으면 `--gpus all`을 빼고, Herdr에서는 `-e HC_TERMINAL_ID`를 추가하세요.

```bash
bash build.sh lmsysorg/sglang:v0.5.9
docker run -it --gpus all -v "$PWD:/repo" -w /repo dice/sglang:v0.5.9 zsh
```

`IMAGE_PREFIX`로 태그의 `dice`를 바꿀 수 있습니다. 이미지 설정을 가리지 않도록 저장소는 `/repo`에 마운트하세요. `/workspace`에 기존 볼륨을 재사용하면 다시 빌드해도 이전 설정이 유지됩니다.

사내 TLS 프록시를 쓰면 `DEV_ENV_CA_BUNDLE`에 신뢰할 전체 PEM 인증서 묶음의 경로를 지정하세요. BuildKit이 설치 중에만 마운트합니다.

## 검증

새 셸을 열고 저장소 루트에서 `bash scripts/verify.sh`를 실행하세요. `bash scripts/verify.sh monitoring agents`처럼 일부 모듈만 확인할 수도 있습니다. 로그인은 각 에이전트에서 따로 진행하세요.

[도구별 설정](config/) · [설치 스크립트](scripts/) · [기여 가이드](AGENTS.md)
