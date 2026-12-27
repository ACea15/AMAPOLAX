PY           := 3.12
VALAX_DIR    := external/valax
VALAX_BRANCH := main
CONTRACT     := tests/unit/test_valax_contract.py

.PHONY: setup lock test test-all lint suppressions docs refs bump-valax shas

# ---------------------------------------------------------------- environment

# One command from a fresh clone. uv handles the interpreter, the venv (.venv),
# resolution and the lock; VALAX comes from the submodule via [tool.uv.sources].
#   git clone --recurse-submodules <repo> && make setup
setup:
	uv python install $(PY)
	uv python pin $(PY)
	git submodule update --init --recursive
	uv sync --extra dev --extra analysis
	@$(MAKE) --no-print-directory shas

# uv sync keeps uv.lock in step by itself; this is the deliberate upgrade.
lock:
	uv lock --upgrade

# Third-party RL baselines in their own venv, so their pins never constrain ours.
refs:
	uv venv .venv-refs --python $(PY)
	uv pip install --python .venv-refs -e ".[rl-ref]"
	.venv-refs/bin/pytest -m ref

# ---------------------------------------------------------------- checks

test:
	uv run pytest -m "not slow and not ref"

test-all:
	uv run pytest -m "not ref"

lint: suppressions
	uv run ruff check . && uv run ruff format --check . \
		&& uv run pyrefly check --min-severity warn \
		&& uv run lint-imports

# Every suppression names the error kind it silences, so it is specific and reviewable.
suppressions:
	@if grep -rnE '#[[:space:]]*pyrefly:[[:space:]]*ignore([[:space:]]|$$)' src tests; then \
		echo "bare suppression above - name the kind, e.g. # pyrefly: ignore[bad-return]"; \
		exit 1; \
	fi

# Strict site build: a broken link, snippet path, marker or exec block fails it.
docs:
	uv run --extra docs zensical build --strict

# Both SHAs identify a result. Record this pair in every run folder.
shas:
	@echo "amapolax $$(git rev-parse --short HEAD)$$(git diff --quiet || echo ' (dirty)')"
	@echo "valax    $$(git -C $(VALAX_DIR) rev-parse --short HEAD)"

# ---------------------------------------------------------------- VALAX pin

# Move the VALAX pin and check it still works. Does not commit.
#   make bump-valax            -> latest origin/$(VALAX_BRANCH)
#   make bump-valax SHA=a1b2c3 -> that commit, tag or branch
bump-valax:
	@test -z "$$(git -C $(VALAX_DIR) status --porcelain)" \
		|| { echo "$(VALAX_DIR) has local changes - commit or stash them first"; exit 1; }
	@git -C $(VALAX_DIR) fetch --quiet --tags origin
	@set -e; \
	old=$$(git -C $(VALAX_DIR) rev-parse --short HEAD); \
	git -C $(VALAX_DIR) checkout --quiet --detach "$${SHA:-origin/$(VALAX_BRANCH)}"; \
	new=$$(git -C $(VALAX_DIR) rev-parse --short HEAD); \
	echo "VALAX $$old -> $$new"; \
	git -C $(VALAX_DIR) --no-pager log --oneline $$old..$$new | sed 's/^/    /'; \
	uv sync --extra dev --extra analysis; \
	uv run pytest -q "$(CONTRACT)"; \
	echo "ok - commit with: git add $(VALAX_DIR) && git commit"
