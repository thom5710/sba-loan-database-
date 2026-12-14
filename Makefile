# make setup    create the virtual environment
# make pull     download the SBA FOIA files (lender fields dropped in memory) + Census references
# make build    build and test every dbt model
# make analyze  run the showcase queries and redraw the README chart
# make docs     open the dbt docs site with the lineage graph
PY := .venv/bin/python
DBT := cd dbt && DBT_PROFILES_DIR=. ../.venv/bin/dbt

.PHONY: setup pull build analyze docs all
setup:
	python3 -m venv .venv && .venv/bin/pip install -q -r requirements.txt
pull:
	$(PY) scripts/pull_sba_foia.py
	$(PY) scripts/pull_reference.py
build:
	$(DBT) build
analyze:
	$(PY) scripts/run_showcase_queries.py
	$(PY) scripts/make_figures.py
docs:
	$(DBT) docs generate && $(DBT) docs serve
all: setup pull build analyze
