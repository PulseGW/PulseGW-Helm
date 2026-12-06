CHARTS := charts/pulsegw charts/pulsegw-admin
RELEASE ?= pulsegw
ADMIN_RELEASE ?= pulsegw-ui
NAMESPACE ?= pulsegw

.PHONY: lint template package install install-admin install-enterprise \
	uninstall uninstall-admin smoke-k8s

lint:
	@for c in $(CHARTS); do echo "==> lint $$c"; helm lint $$c --set adminToken.value=lint-only-token-not-for-prod; done
	helm lint charts/pulsegw -f charts/pulsegw/values-enterprise.yaml \
		--set adminToken.value=lint-only-token-not-for-prod \
		--set persist.postgresUrl=postgres://pulsegw:secret@postgres:5432/pulsegw

template:
	helm template $(RELEASE) charts/pulsegw --namespace $(NAMESPACE) \
		--set adminToken.value=lint-only-token-not-for-prod
	helm template $(ADMIN_RELEASE) charts/pulsegw-admin --namespace $(NAMESPACE)

package:
	mkdir -p dist
	@for c in $(CHARTS); do helm package $$c -d dist; done

install:
	kubectl get ns $(NAMESPACE) >/dev/null 2>&1 || kubectl create ns $(NAMESPACE)
	helm upgrade --install $(RELEASE) charts/pulsegw --namespace $(NAMESPACE)

install-admin:
	kubectl get ns $(NAMESPACE) >/dev/null 2>&1 || kubectl create ns $(NAMESPACE)
	helm upgrade --install $(ADMIN_RELEASE) charts/pulsegw-admin --namespace $(NAMESPACE)

# Requires POSTGRES_URL in the environment (literal postgres://...).
install-enterprise:
	@test -n "$${POSTGRES_URL}" || (echo "POSTGRES_URL is required" >&2; exit 1)
	kubectl get ns $(NAMESPACE) >/dev/null 2>&1 || kubectl create ns $(NAMESPACE)
	helm upgrade --install $(RELEASE) charts/pulsegw \
		--namespace $(NAMESPACE) \
		-f charts/pulsegw/values-enterprise.yaml \
		--set adminToken.value="$$(openssl rand -hex 32)" \
		--set persist.postgresUrl="$${POSTGRES_URL}" \
		--set persist.allowInsecurePostgres="$${ALLOW_INSECURE_POSTGRES:-false}"

uninstall:
	helm uninstall $(RELEASE) --namespace $(NAMESPACE) || true

uninstall-admin:
	helm uninstall $(ADMIN_RELEASE) --namespace $(NAMESPACE) || true

# Port-forwards Admin API briefly and checks health + persist backend field.
smoke-k8s:
	@TOKEN="$${PULSEGW_ADMIN_TOKEN}"; \
	if [ -z "$$TOKEN" ]; then \
		SECRET=$$(kubectl get secret -n $(NAMESPACE) -o name 2>/dev/null | grep 'pulsegw.*-admin$$' | head -1 | cut -d/ -f2); \
		test -n "$$SECRET" || (echo "PULSEGW_ADMIN_TOKEN or chart admin Secret required" >&2; exit 1); \
		TOKEN=$$(kubectl get secret -n $(NAMESPACE) $$SECRET -o jsonpath='{.data.token}' | base64 -d); \
		echo "using token from Secret $$SECRET"; \
	fi; \
	kubectl -n $(NAMESPACE) port-forward svc/$(RELEASE)-admin 9180:9180 >/tmp/pulsegw-pf-admin.log 2>&1 & \
	PF=$$!; \
	trap 'kill $$PF 2>/dev/null || true' EXIT; \
	i=0; \
	until curl -fsS -H "Authorization: Bearer $$TOKEN" \
		http://127.0.0.1:9180/admin/health >/dev/null 2>&1; do \
		i=$$((i+1)); \
		if [ "$$i" -gt 30 ]; then echo "admin health timeout" >&2; exit 1; fi; \
		sleep 1; \
	done; \
	curl -fsS -H "Authorization: Bearer $$TOKEN" \
		http://127.0.0.1:9180/admin/health | grep -q '"status":"ok"'; \
	curl -fsS -H "Authorization: Bearer $$TOKEN" \
		http://127.0.0.1:9180/admin/config | tee /dev/stderr | grep -q '"backend"'; \
	echo "smoke-k8s ok"
