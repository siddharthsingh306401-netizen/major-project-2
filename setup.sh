#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

MODEL="${OLLAMA_MODEL:-llama3.2}"
BASE_URL="${OLLAMA_BASE_URL:-http://localhost:11434}"
IS_LOCAL=0
if [[ "$BASE_URL" == http://localhost* || "$BASE_URL" == http://127.0.0.1* ]]; then
  IS_LOCAL=1
fi

echo "==> Checking system dependencies..."
if command -v pacman >/dev/null 2>&1; then
  pkgs=()
  command -v python3 >/dev/null 2>&1 || pkgs+=(python)
  command -v uv >/dev/null 2>&1 || pkgs+=(uv)

  if ((IS_LOCAL)) && ! command -v ollama >/dev/null 2>&1; then
    if lspci 2>/dev/null | grep -qi nvidia || command -v nvidia-smi >/dev/null 2>&1; then
      pkgs+=(nvidia-utils ollama-cuda)
    else
      pkgs+=(ollama)
    fi
  fi

  if ((${#pkgs[@]} > 0)); then
    echo "Installing missing system packages: ${pkgs[*]}"
    sudo pacman -S --needed --noconfirm "${pkgs[@]}"
  fi
else
  if ! command -v python3 >/dev/null 2>&1; then
    echo "Error: 'python3' is required. Please install it and re-run." >&2
    exit 1
  fi
  if ((IS_LOCAL)) && ! command -v ollama >/dev/null 2>&1; then
    echo "Error: 'ollama' is required for local inference. Please install it and re-run." >&2
    exit 1
  fi
fi

if ((IS_LOCAL)); then
  echo "==> Ensuring local Ollama server is running..."
  if ! OLLAMA_HOST="$BASE_URL" ollama list >/dev/null 2>&1; then
    if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files ollama.service >/dev/null 2>&1; then
      sudo systemctl enable --now ollama
    else
      OLLAMA_HOST="$BASE_URL" nohup ollama serve >/tmp/ollama.log 2>&1 &
    fi

    for _ in {1..15}; do
      if OLLAMA_HOST="$BASE_URL" ollama list >/dev/null 2>&1; then
        break
      fi
      sleep 1
    done

    if ! OLLAMA_HOST="$BASE_URL" ollama list >/dev/null 2>&1; then
      echo "Error: Ollama server did not respond at $BASE_URL" >&2
      exit 1
    fi
  fi

  echo "==> Ensuring Ollama model '$MODEL' is available..."
  if ! OLLAMA_HOST="$BASE_URL" ollama list | awk -v m="$MODEL" 'NR>1 && ($1==m || $1==m":latest") {found=1} END {exit !found}'; then
    OLLAMA_HOST="$BASE_URL" ollama pull "$MODEL"
  fi
fi

echo "==> Setting up Python virtual environment (.venv)..."
if [[ ! -d .venv ]]; then
  if command -v uv >/dev/null 2>&1; then
    uv venv .venv
  else
    python3 -m venv .venv
  fi
fi

PKGS=(
  langchain
  langchain-core
  langchain-community
  langchain-ollama
  ollama
  sqlalchemy
  python-dotenv
  ipykernel
)

if command -v uv >/dev/null 2>&1; then
  uv pip install --python .venv/bin/python "${PKGS[@]}"
else
  .venv/bin/pip install --upgrade pip
  .venv/bin/pip install "${PKGS[@]}"
fi

.venv/bin/python -m ipykernel install --user --name langchain-sql --display-name "Python (langchain-sql)" >/dev/null

if [[ ! -f .env ]]; then
  echo "==> Creating default .env..."
  cat > .env <<EOF
OLLAMA_API_KEY=
OLLAMA_BASE_URL=$BASE_URL
OLLAMA_MODEL=$MODEL
EOF
fi

echo "==> Running smoke check..."
.venv/bin/python -c "
from langchain_ollama import ChatOllama
from langchain_community.utilities import SQLDatabase
db = SQLDatabase.from_uri('sqlite:///chinook.db')
print('SQLite tables:', len(db.get_usable_table_names()))
"

echo "Setup complete! Open langchain_sql.ipynb and select the 'Python (langchain-sql)' (.venv) kernel."
nano setup.sh

