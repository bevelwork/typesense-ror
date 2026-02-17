.PHONY: start setup up down

# If "make setup" fails (e.g. permission errors), run in your shell:
#   export BUNDLE_PATH=vendor/bundle && bundle install
# Then: make start
setup:
	BUNDLE_PATH=vendor/bundle ruby -S bundle install

start:
	BUNDLE_PATH=vendor/bundle ruby -S bundle exec rails server -b 0.0.0.0

up:
	docker compose up -d

down:
	docker compose down
