# LangChain SQL Database Project

This repository demonstrates how to interact with an SQL database (`chinook.db`) using LangChain and Ollama. It queries a sample SQLite database and retrieves information using a LangChain SQL agent.

## Project: SQL Database Interaction

**Notebook**: `langchain_sql.ipynb`

### Key Components
- **ChatOllama**: Connects to Ollama (local or remote/cloud via `OLLAMA_API_KEY` and `OLLAMA_BASE_URL`).
- **SQLDatabase**: Connects to the SQLite database (`chinook.db`).
- **create_sql_agent**: Creates an agent (`tool-calling`) for interacting with the SQL database.

**Example Output**:
```plaintext
> Question: List the total sales per country. Which country's customers spent the most?
> Entering new SQL Agent Executor chain...
Final Answer: The country whose customers spent the most is the USA, with a total sales amount of $523.06.
> Finished chain.
```

## Required Tools

### System Tools
- **Python (3.10+)** — includes `sqlite3` in the standard library, so no separate database server is needed for `chinook.db`.
- **`uv` (or `pip`)** — to create `.venv` and install Python packages.
- **Ollama** *(for local models)* — on an **NVIDIA RTX 4060** PC, install **`ollama-cuda`** (not the CPU-only `ollama` package) along with the NVIDIA driver (`nvidia-utils`), then enable the service and pull a tool-calling model. Not required locally if pointing `OLLAMA_BASE_URL` and `OLLAMA_API_KEY` at Ollama Cloud or a remote server.
- **Notebook Runner** — VS Code (with the Jupyter extension) or `jupyterlab` to execute `.ipynb` files.

### Python Packages
- `langchain`, `langchain-core`, `langchain-community`, `langchain-ollama`, `ollama`, `sqlalchemy`, `python-dotenv`
- `ipykernel` — required in `.venv` if selecting it as a Jupyter / VS Code notebook kernel.

### Minimal Setup Commands
```bash
# 1. System tools (Arch / CachyOS with NVIDIA RTX 4060)
sudo pacman -S python uv nvidia-utils ollama-cuda
sudo systemctl enable --now ollama

# Pull a tool-calling model that fits comfortably in 8 GB VRAM:
ollama pull llama3.2      # ~2.0 GB (fastest)
# or: ollama pull qwen2.5:7b  # ~4.7 GB (stronger SQL accuracy, fits in 8 GB VRAM)

# 2. Virtual environment and Python packages
uv venv .venv
uv pip install --python .venv/bin/python langchain langchain-core langchain-community langchain-ollama ollama sqlalchemy python-dotenv ipykernel
```

### NVIDIA RTX 4060 (8 GB VRAM) Optimization Tips
- **Verify GPU offload**: Run `nvidia-smi` (driver check) and `ollama ps` during a query — `PROCESSOR` should show `100% GPU`.
- **Optional KV-cache / Flash Attention settings** (helpful for 7B/8B models in 8 GB VRAM, e.g., via `systemctl edit ollama`):
  ```ini
  [Service]
  Environment="OLLAMA_FLASH_ATTENTION=1"
  Environment="OLLAMA_KV_CACHE_TYPE=q8_0"
  ```
- **Model selection**: Update `OLLAMA_MODEL` in `.env` (e.g., `qwen2.5:7b` or `llama3.1:8b`) for more reliable complex SQL joins while staying within 8 GB VRAM.

## Getting Started

### Drop-In Setup (Recommended)
```bash
git clone <your-repo-url>
cd langchain-sample-projects
./setup.sh
```
`setup.sh` will automatically:
1. Install missing system dependencies on Arch/CachyOS (`python`, `uv`, and `ollama-cuda` + `nvidia-utils` when an NVIDIA GPU is detected, or `ollama` otherwise).
2. Start the Ollama service and pull `OLLAMA_MODEL` (defaults to `llama3.2`).
3. Create `.venv`, install all Python dependencies (including `ipykernel`), and register the `Python (langchain-sql)` Jupyter kernel.
4. Generate a default `.env` file if one does not already exist.

Then open `langchain_sql.ipynb`, select the **`Python (langchain-sql)`** (`.venv`) kernel, and run the cells.

### Manual Setup
1. Install the [Required Tools](#required-tools) above or run `init.ipynb` to create `requirements.txt` and `.env`.
2. Update `.env` with your Ollama configuration if needed:
   ```env
   OLLAMA_API_KEY=your-ollama-api-key
   OLLAMA_BASE_URL=http://localhost:11434
   OLLAMA_MODEL=llama3.2
   ```
   - For Ollama Cloud or an authenticated remote Ollama server, set `OLLAMA_API_KEY` and the corresponding `OLLAMA_BASE_URL` (e.g. `https://ollama.com`).
   - For a local Ollama instance, leave `OLLAMA_API_KEY` blank and keep `http://localhost:11434` (using a tool-calling capable model such as `llama3.2` or `qwen2.5:7b`).
3. Open and run `langchain_sql.ipynb`.
