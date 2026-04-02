# alloy-config

This chart renders a single Kubernetes `ConfigMap` containing a `config.alloy` key.

The default values are oriented around `prometheus.scrape` for targets outside the cluster, while still leaving room to append other Grafana Alloy components through `alloy.extraConfig`.

The chart can also render `prometheus.exporter.blackbox` components using either repeated `target {}` blocks or a raw `targets = [...]` list.

## Example

```yaml
alloy:
  metrics:
    remoteWrites:
      - name: mimir
        url: "http://mimir-distributor.mimir.svc.cluster.local:8080/api/v1/push"
        headers:
          X-Scope-OrgID: "tenant"
        externalLabels:
          cluster: apps

    blackboxExporters:
      - name: http-probe
        enabled: true
        config: |
          modules:
            http_2xx:
              prober: http
              timeout: 5s
        targetBlocks:
          - name: grafana
            address: "https://grafana.com"
            module: "http_2xx"
            labels:
              env: dev
          - name: example
            address: "https://example.com"
            module: "http_2xx"

    scrapeJobs:
      - name: external-node
        enabled: true
        targets:
          - address: "server-1.example.net:9100"
            labels:
              job: external-node
              site: dc1
          - address: "server-2.example.net:9100"
            labels:
              job: external-node
              site: dc2
        scrapeInterval: "30s"
        scrapeTimeout: "10s"
        metricsPath: "/metrics"
        scheme: "http"
        clustering:
          enabled: false

  extraConfig: |
    logging {
      level  = "info"
      format = "logfmt"
    }
```

## Notes

- If a scrape job omits `forwardTo`, the chart automatically forwards to every configured `prometheus.remote_write.<name>.receiver`.
- If you want to forward somewhere else, set `forwardTo` explicitly with Alloy receiver references.
- Each enabled `prometheus.exporter.blackbox` entry must set either `configFile` or `config`.
- For `prometheus.exporter.blackbox`, use either `targetBlocks` or `targets`; the template prefers `targets` when both are set.
- `alloy.extraConfig` is appended verbatim to the generated `config.alloy`.
