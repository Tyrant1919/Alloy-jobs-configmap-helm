# alloy-config

This chart renders a single Kubernetes `ConfigMap` containing a `config.alloy` key.

The default values are oriented around `prometheus.scrape` for targets outside the cluster, while still leaving room to append other Grafana Alloy components through `alloy.extraConfig`.

The chart can also render `prometheus.exporter.blackbox` components using either repeated `target {}` blocks or a raw `targets = [...]` list.

To send scraped metrics to a Prometheus server, use `alloy.metrics.prometheusWrite`. Alloy's writer component is `prometheus.remote_write`, so the chart renders that block for Prometheus-compatible remote write receivers.

## Example

```yaml
alloy:
  metrics:
    prometheusWrite:
      enabled: true
      name: prometheus
      url: "http://prometheus.monitoring.svc.cluster.local:9090/api/v1/write"
      remoteTimeout: "30s"
      externalLabels:
        cluster: prod
      queueConfig:
        capacity: 2500
        maxShards: 10
        minShards: 1
        maxSamplesPerSend: 500
        batchSendDeadline: "5s"
      metadataConfig:
        send: true
        sendInterval: "1m"
      wal:
        truncateFrequency: "2h"

    blackboxExporters:
      http-probe:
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
      external-node:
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
        bearerToken: "replace-me"
        tlsConfig:
          minVersion: "TLS13"
          insecureSkipVerify: true
        clustering:
          enabled: false
      http-probe:
        enabled: true
        blackboxExporter: http-probe

  extraConfig: |
    logging {
      level  = "info"
      format = "logfmt"
    }
```

## Notes

- If a scrape job omits `forwardTo`, the chart automatically forwards to `alloy.metrics.prometheusWrite` when it is enabled.
- If you want to forward somewhere else, set `forwardTo` explicitly with Alloy receiver references.
- `alloy.metrics.blackboxExporters` is merge-friendly as a map keyed by exporter name, so multiple Helm values files can contribute exporters without replacing the whole collection.
- Scrape jobs default to enabled; set `enabled: false` only when you want to suppress rendering a specific job.
- `alloy.metrics.scrapeJobs` is merge-friendly as a map keyed by scrape job name, so multiple Helm values files can contribute jobs without replacing the whole collection.
- A scrape job can source targets from `targets` (static list), `blackboxExporter` (named `prometheus.exporter.blackbox` component), or `targetsFrom` (raw Alloy expression).
- A scrape job can set `bearerToken` or `bearerTokenFile` when the scrape endpoint requires bearer-token authentication.
- A scrape job can set `tlsConfig.insecureSkipVerify: true` for HTTPS endpoints with self-signed certificates.
- A scrape job `tlsConfig` supports `caFile`, `certFile`, `keyFile`, `serverName`, `minVersion`, and `insecureSkipVerify`.
- For backward compatibility, the chart still accepts the older list form of `scrapeJobs`, but the map form is recommended.
- Prometheus must have remote write ingest enabled for this to work, typically by exposing `/api/v1/write` with the Prometheus remote write receiver turned on.
- `alloy.metrics.prometheusWrite` supports common writer options such as `remoteTimeout`, `headers`, `basicAuth`, `authorization`, `bearerToken`, `bearerTokenFile`, `tlsConfig`, `queueConfig`, `metadataConfig`, `writeRelabelConfigs`, `externalLabels`, and `wal`.
- Each enabled `prometheus.exporter.blackbox` entry must set either `configFile` or `config`.
- Blackbox exporters default to enabled; set `enabled: false` only when you want to suppress rendering a specific exporter.
- For `prometheus.exporter.blackbox`, use either `targetBlocks` or `targets`; the template prefers `targets` when both are set.
- `alloy.extraConfig` is appended verbatim to the generated `config.alloy`.