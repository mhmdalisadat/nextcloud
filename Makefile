.PHONY: bootstrap deploy status remove purge build-image help

help:
	@echo "Nextcloud Swarm — available targets:"
	@echo "  make bootstrap    Create secrets and configs"
	@echo "  make deploy       Bootstrap + stack deploy"
	@echo "  make status       Show stack health"
	@echo "  make remove       Remove stack (keep secrets/configs/volumes)"
	@echo "  make purge        Remove stack + secrets/configs"
	@echo "  make build-image  Build custom Nextcloud image (LDAP tools)"

bootstrap:
	./scripts/bootstrap.sh

deploy:
	./scripts/deploy.sh

status:
	./scripts/status.sh

remove:
	./scripts/remove.sh

purge:
	REMOVE_RESOURCES=true ./scripts/remove.sh

build-image:
	./scripts/build-image.sh
