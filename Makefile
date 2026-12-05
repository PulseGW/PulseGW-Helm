CHARTS := charts/pulsegw charts/pulsegw-admin
RELEASE ?= pulsegw
ADMIN_RELEASE ?= pulsegw-ui
NAMESPACE ?= pulsegw

.PHONY: lint template package install install-admin uninstall uninstall-admin

lint:
	@for c in $(CHARTS); do echo "==> lint $$c"; helm lint $$c; done

template:
	helm template $(RELEASE) charts/pulsegw --namespace $(NAMESPACE)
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

uninstall:
	helm uninstall $(RELEASE) --namespace $(NAMESPACE) || true

uninstall-admin:
	helm uninstall $(ADMIN_RELEASE) --namespace $(NAMESPACE) || true
