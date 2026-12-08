.PHONY: infra-up infra-down server-test mobile-test dashboard-dev

infra-up:
	docker compose -f infra/docker/compose.yaml up -d

infra-down:
	docker compose -f infra/docker/compose.yaml down

server-test:
	cd apps/server && php artisan test

mobile-test:
	cd apps/mobile && flutter test

dashboard-dev:
	cd apps/dashboard && npm run dev
