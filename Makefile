.PHONY: install debug seed build test docs clean

install:
	python -m pip install -r requirements.txt

debug:
	dbt debug

seed:
	dbt seed --full-refresh

build:
	dbt build --full-refresh

test:
	dbt test

docs:
	dbt docs generate

clean:
	dbt clean
