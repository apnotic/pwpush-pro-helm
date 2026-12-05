CHART_DIR := charts/pwpush-pro

.PHONY: lint template-starter template-advanced template-enterprise template package deps clean

lint:
	helm lint $(CHART_DIR) --set license.key=test --set license.region=test
	helm lint $(CHART_DIR) -f $(CHART_DIR)/values-advanced.yaml --set license.key=test --set license.region=test
	helm lint $(CHART_DIR) -f $(CHART_DIR)/values-enterprise.yaml --set license.key=test --set license.region=test --set postgresql.auth.existingSecret=test-release-pwpush-pro

deps:
	helm dependency update $(CHART_DIR)

template-starter:
	helm template test-release $(CHART_DIR) \
		--set license.key=test-key \
		--set license.region=test

template-advanced:
	helm template test-release $(CHART_DIR) \
		-f $(CHART_DIR)/values-advanced.yaml \
		--set license.key=test-key \
		--set license.region=test

template-enterprise:
	helm template test-release $(CHART_DIR) \
		-f $(CHART_DIR)/values-enterprise.yaml \
		--set license.key=test-key \
		--set license.region=test \
		--set postgresql.auth.existingSecret=test-release-pwpush-pro

template: template-starter template-advanced template-enterprise

package: deps
	helm package $(CHART_DIR)

clean:
	rm -f *.tgz
	rm -rf $(CHART_DIR)/charts/*.tgz
