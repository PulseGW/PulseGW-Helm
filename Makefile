CHART := charts/pulsegw
RELEASE ?= pulsegw
NAMESPACE ?= pulsegw

.PHONY: lint template package install uninstall docs

lint:
	helm lint $(CHART)

template:
	helm template $(RELEASE) $(CHART) --namespace $(NAMESPACE)

package:
	helm package $(CHART) -d dist

install:
	kubectl get ns $(NAMESPACE) >/dev/null 2>&1 || kubectl create ns $(NAMESPACE)
	helm upgrade --install $(RELEASE) $(CHART) --namespace $(NAMESPACE)

uninstall:
	helm uninstall $(RELEASE) --namespace $(NAMESPACE) || true
