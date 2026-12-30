#!/usr/bin/env bash
set -e

echo "Current directory: $(pwd)"
echo "Listing files: $(ls -la)"

# Determine Python command
if command -v python3 &> /dev/null; then
    SYSTEM_PYTHON="python3"
else
    SYSTEM_PYTHON="python"
fi
echo "Using Python command: $SYSTEM_PYTHON"

# Clean up any existing site directory
echo "Cleaning up existing site directory..."
rm -rf site

# Install dependencies in a local virtual environment. Homebrew Python rejects
# system installs, and the docs build should not mutate the machine Python.
VENV_DIR="${VENV_DIR:-.venv}"
if command -v uv &> /dev/null; then
    echo "Preparing docs virtual environment with uv..."
    if [ ! -x "$VENV_DIR/bin/python" ]; then
        uv venv "$VENV_DIR"
    fi
    uv pip install --python "$VENV_DIR/bin/python" -r requirements.txt
else
    echo "Preparing docs virtual environment with venv..."
    if [ ! -x "$VENV_DIR/bin/python" ]; then
        "$SYSTEM_PYTHON" -m venv "$VENV_DIR"
    fi
    "$VENV_DIR/bin/python" -m pip install -r requirements.txt
fi
PYTHON_CMD="$VENV_DIR/bin/python"
FILES_TO_PROMPT="$VENV_DIR/bin/files-to-prompt"
echo "Using docs environment: $PYTHON_CMD"

# Copy assets from root assets folder to site/assets
echo "Copying assets from root directory to site/assets..."
mkdir -p site/assets
cp -r assets/* site/assets/ || echo "Warning: Assets copy failed"

# Build public documentation
echo "Building public documentation..."
$PYTHON_CMD -m mkdocs build

echo "Copying robots.txt to site/..."
cp robots.txt site/robots.txt

echo "Generating LLM-friendly documentation (llms.txt, llms-full.txt, and llm.txt)..."
"$FILES_TO_PROMPT" docs -e md > site/llms-full.txt
cp site/llms-full.txt site/llm.txt
"$PYTHON_CMD" - <<'PYGEN'
from pathlib import Path
import re

site_url = "https://docs.theproxycompany.com/"
docs_dir = Path("docs")
sections = []
for md in sorted(docs_dir.rglob("*.md")):
    rel = md.relative_to(docs_dir)
    raw = md.read_text(encoding="utf-8", errors="replace")
    title = rel.stem.replace("-", " ").title()
    for line in raw.splitlines():
        m = re.match(r"^#\s+(.+)$", line.strip())
        if m:
            title = m.group(1).strip()
            break
    if rel.name == "index.md":
        url_path = "" if rel.parent == Path(".") else f"{rel.parent.as_posix()}/"
    else:
        url_path = f"{rel.with_suffix('').as_posix()}/"
    sections.append((title, f"{site_url}{url_path}"))

lines = [
    "# Proxy Documentation",
    "",
    "> Official technical documentation for Proxy (a harness for the human by The Proxy Company), Orchard by The Proxy Company (local C++ and Metal inference engine with open-source Python, Rust, and Swift SDKs), Life Map, Moves, Parties, and .proxy.ing addresses.",
    "",
    "## Full Documentation Bundle",
    "",
    "- [Complete Documentation (Markdown)](https://docs.theproxycompany.com/llms-full.txt)",
    "- [Main Website](https://theproxycompany.com/)",
    "- [Download Proxy](https://theproxycompany.com/download/)",
    "- [Pricing](https://theproxycompany.com/pricing/)",
    "",
    "## Documentation Pages",
    "",
]
for title, url in sections:
    lines.append(f"- [{title}]({url})")
lines.append("")
Path("site/llms.txt").write_text("\n".join(lines), encoding="utf-8")
PYGEN
echo "LLM-friendly documentation generated successfully"

echo "Documentation build complete."
echo "Listing final site directory:"
ls -la site
