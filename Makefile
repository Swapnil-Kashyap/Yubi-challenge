PY ?= python3

.PHONY: run test bench docker
run:            ## build venv, run tests, price the sample file (well under 3 min)
	$(PY) -m venv .venv
	.venv/bin/pip install -q -r requirements.txt
	.venv/bin/python -m pytest -q
	PYTHONPATH=src .venv/bin/python -m bondpricer run --input data/sample_bonds.csv --output out/results.csv

test:
	PYTHONPATH=src $(PY) -m pytest -q

bench:
	PYTHONPATH=src $(PY) -m bondpricer bench --n 20000 --seed 7

docker:
	docker build -t yubi-bond-engine . && docker run --rm yubi-bond-engine
