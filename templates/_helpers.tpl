{{- define "alloy-config.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "alloy-config.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name (include "alloy-config.name" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}

{{- define "alloy-config.configMapName" -}}
{{- if .Values.alloy.configMap.name -}}
{{- .Values.alloy.configMap.name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- include "alloy-config.fullname" . -}}
{{- end -}}
{{- end -}}

{{- define "alloy-config.labels" -}}
app.kubernetes.io/name: {{ include "alloy-config.name" . }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "alloy-config.componentLabel" -}}
{{- $name := printf "%v" . -}}
{{- $sanitized := regexReplaceAll "[^A-Za-z0-9_]" $name "_" -}}
{{- if regexMatch "^[0-9]" $sanitized -}}
{{- printf "_%s" $sanitized -}}
{{- else -}}
{{- $sanitized -}}
{{- end -}}
{{- end -}}

{{- define "alloy-config.defaultForwardTo" -}}
{{- $receivers := list -}}
{{- with .Values.alloy.metrics.prometheusWrite -}}
{{- if and .enabled .name .url -}}
  {{- $receivers = append $receivers (printf "prometheus.remote_write.%s.receiver" (include "alloy-config.componentLabel" .name)) -}}
{{- end -}}
{{- end -}}
[{{- range $index, $receiver := $receivers }}{{- if $index }}, {{ end }}{{ $receiver }}{{- end }}]
{{- end -}}

{{- define "alloy-config.scrapeJobsList" -}}
{{- $jobs := .Values.alloy.metrics.scrapeJobs | default (dict) -}}
{{- if kindIs "slice" $jobs -}}
{{- toYaml $jobs -}}
{{- else if kindIs "map" $jobs -}}
{{- $normalized := list -}}
{{- range $name := keys $jobs | sortAlpha -}}
  {{- $job := deepCopy (index $jobs $name) -}}
  {{- $_ := set $job "name" $name -}}
  {{- $normalized = append $normalized $job -}}
{{- end -}}
{{- toYaml $normalized -}}
{{- else -}}
{{- fail "alloy.metrics.scrapeJobs must be either a list or a map keyed by scrape job name" -}}
{{- end -}}
{{- end -}}

{{- define "alloy-config.blackboxExportersList" -}}
{{- $exporters := .Values.alloy.metrics.blackboxExporters | default (dict) -}}
{{- if kindIs "map" $exporters -}}
{{- $normalized := list -}}
{{- range $name := keys $exporters | sortAlpha -}}
  {{- $exporter := deepCopy (index $exporters $name) -}}
  {{- $_ := set $exporter "name" $name -}}
  {{- $normalized = append $normalized $exporter -}}
{{- end -}}
{{- toYaml $normalized -}}
{{- else -}}
{{- fail "alloy.metrics.blackboxExporters must be a map keyed by exporter name" -}}
{{- end -}}
{{- end -}}

{{- define "alloy-config.renderAuthorization" -}}
{{- if and . .credentials }}
authorization {
  type        = {{ .type | default "Bearer" | quote }}
  {{- with .credentials }}
  credentials = {{ . | quote }}
  {{- end }}
}
{{- end -}}
{{- end -}}

{{- define "alloy-config.renderTlsConfig" -}}
{{- if and . (or .caFile .certFile .keyFile .serverName .minVersion (and (hasKey . "insecureSkipVerify") .insecureSkipVerify)) }}
tls_config {
  {{- with .caFile }}
  ca_file = {{ . | quote }}
  {{- end }}
  {{- with .certFile }}
  cert_file = {{ . | quote }}
  {{- end }}
  {{- with .keyFile }}
  key_file = {{ . | quote }}
  {{- end }}
  {{- with .serverName }}
  server_name = {{ . | quote }}
  {{- end }}
  {{- with .minVersion }}
  min_version = {{ . | quote }}
  {{- end }}
  {{- if hasKey . "insecureSkipVerify" }}
  insecure_skip_verify = {{ .insecureSkipVerify }}
  {{- end }}
}
{{- end -}}
{{- end -}}

{{- define "alloy-config.renderQueueConfig" -}}
{{- if and . (or .capacity .minShards .maxShards .maxSamplesPerSend .batchSendDeadline .minBackoff .maxBackoff (and (hasKey . "retryOnHttp429") .retryOnHttp429)) }}
queue_config {
  {{- with .capacity }}
  capacity = {{ . }}
  {{- end }}
  {{- with .minShards }}
  min_shards = {{ . }}
  {{- end }}
  {{- with .maxShards }}
  max_shards = {{ . }}
  {{- end }}
  {{- with .maxSamplesPerSend }}
  max_samples_per_send = {{ . }}
  {{- end }}
  {{- with .batchSendDeadline }}
  batch_send_deadline = {{ . | quote }}
  {{- end }}
  {{- with .minBackoff }}
  min_backoff = {{ . | quote }}
  {{- end }}
  {{- with .maxBackoff }}
  max_backoff = {{ . | quote }}
  {{- end }}
  {{- if and (hasKey . "retryOnHttp429") .retryOnHttp429 }}
  retry_on_http_429 = {{ .retryOnHttp429 }}
  {{- end }}
}
{{- end -}}
{{- end -}}

{{- define "alloy-config.renderMetadataConfig" -}}
{{- if and . (or (hasKey . "send") .sendInterval .maxSamplesPerSend) }}
metadata_config {
  {{- if hasKey . "send" }}
  send = {{ .send }}
  {{- end }}
  {{- with .sendInterval }}
  send_interval = {{ . | quote }}
  {{- end }}
  {{- with .maxSamplesPerSend }}
  max_samples_per_send = {{ . }}
  {{- end }}
}
{{- end -}}
{{- end -}}

{{- define "alloy-config.renderBlackboxExporter" -}}
{{- $exporter := . -}}
{{- if not (or $exporter.configFile $exporter.config) -}}
{{- fail (printf "alloy.metrics.blackboxExporters[%s] must set either configFile or config" $exporter.name) -}}
{{- end -}}
prometheus.exporter.blackbox "{{ include "alloy-config.componentLabel" $exporter.name }}" {
  {{- with $exporter.configFile }}
  config_file = {{ . | quote }}
  {{- end }}
  {{- with $exporter.config }}
  config = {{ . | toJson }}
  {{- end }}
  {{- with $exporter.probeTimeoutOffset }}
  probe_timeout_offset = {{ . | quote }}
  {{- end }}
  {{- with $exporter.targets }}
  targets = [
    {{- range . }}
    {
      {{- range $key, $value := . }}
      {{ $key | quote }} = {{ $value | quote }},
      {{- end }}
    },
    {{- end }}
  ]
  {{- else }}
  {{- range $target := $exporter.targetBlocks }}
  target {
    name    = {{ $target.name | quote }}
    address = {{ $target.address | quote }}
    {{- with $target.module }}
    module  = {{ . | quote }}
    {{- end }}
    {{- with $target.labels }}
    labels = {
      {{- range $key, $value := . }}
      {{ $key | quote }} = {{ $value | quote }},
      {{- end }}
    }
    {{- end }}
  }
  {{- end }}
  {{- end }}
}
{{- end -}}

{{- define "alloy-config.renderScrapeTargets" -}}
{{- $job := .job -}}
{{- if $job.targetsFrom }}
targets = {{ $job.targetsFrom }}
{{- else if $job.blackboxExporter }}
targets = prometheus.exporter.blackbox.{{ include "alloy-config.componentLabel" $job.blackboxExporter }}.targets
{{- else if $job.targets }}
targets = [
  {{- range $target := $job.targets }}
  {
    "__address__" = {{ $target.address | quote }},
    {{- range $key, $value := $target.labels }}
    {{ $key | quote }} = {{ $value | quote }},
    {{- end }}
  },
  {{- end }}
]
{{- else }}
{{- fail (printf "alloy.metrics.scrapeJobs[%s] must set one of targetsFrom, blackboxExporter, or targets" ($job.name | default "unknown")) }}
{{- end }}
{{- end -}}

{{- define "alloy-config.renderRemoteWrite" -}}
{{- $remoteWrite := . -}}
{{- if not $remoteWrite.name -}}
{{- fail "prometheus remote write entries must set name" -}}
{{- end -}}
{{- if not $remoteWrite.url -}}
{{- fail (printf "prometheus remote write entry %q must set url" $remoteWrite.name) -}}
{{- end -}}
{{- $componentLabel := include "alloy-config.componentLabel" $remoteWrite.name -}}
{{- $authorization := include "alloy-config.renderAuthorization" $remoteWrite.authorization | trim -}}
{{- $tlsConfig := include "alloy-config.renderTlsConfig" $remoteWrite.tlsConfig | trim -}}
{{- $queueConfig := include "alloy-config.renderQueueConfig" $remoteWrite.queueConfig | trim -}}
{{- $metadataConfig := include "alloy-config.renderMetadataConfig" $remoteWrite.metadataConfig | trim -}}
prometheus.remote_write "{{ $componentLabel }}" {
  endpoint {
    url = {{ $remoteWrite.url | quote }}
    {{- with $remoteWrite.endpointName }}
    name = {{ . | quote }}
    {{- end }}
    {{- with $remoteWrite.remoteTimeout }}
    remote_timeout = {{ . | quote }}
    {{- end }}
    {{- with $remoteWrite.headers }}
    headers = {
      {{- range $key, $value := . }}
      {{ $key | quote }} = {{ $value | quote }},
      {{- end }}
    }
    {{- end }}
    {{- if and $remoteWrite.basicAuth (or $remoteWrite.basicAuth.username $remoteWrite.basicAuth.password) }}
    basic_auth {
      {{- with $remoteWrite.basicAuth.username }}
      username = {{ . | quote }}
      {{- end }}
      {{- with $remoteWrite.basicAuth.password }}
      password = {{ . | quote }}
      {{- end }}
    }
    {{- end }}
    {{- with $authorization }}
    {{ . | nindent 4 }}
    {{- end }}
    {{- with $remoteWrite.bearerToken }}
    bearer_token = {{ . | quote }}
    {{- end }}
    {{- with $remoteWrite.bearerTokenFile }}
    bearer_token_file = {{ . | quote }}
    {{- end }}
    {{- with $tlsConfig }}
    {{ . | nindent 4 }}
    {{- end }}
    {{- with $queueConfig }}
    {{ . | nindent 4 }}
    {{- end }}
    {{- with $metadataConfig }}
    {{ . | nindent 4 }}
    {{- end }}
  }
  {{- with $remoteWrite.externalLabels }}
  external_labels = {
    {{- range $key, $value := . }}
    {{ $key | quote }} = {{ $value | quote }},
    {{- end }}
  }
  {{- end }}
  {{- range $relabel := $remoteWrite.writeRelabelConfigs }}
  write_relabel_config {
    {{- with $relabel.sourceLabels }}
    source_labels = [{{- range $index, $label := . }}{{- if $index }}, {{ end }}{{ $label | quote }}{{- end }}]
    {{- end }}
    {{- with $relabel.separator }}
    separator = {{ . | quote }}
    {{- end }}
    {{- with $relabel.targetLabel }}
    target_label = {{ . | quote }}
    {{- end }}
    {{- with $relabel.regex }}
    regex = {{ . | quote }}
    {{- end }}
    {{- with $relabel.replacement }}
    replacement = {{ . | quote }}
    {{- end }}
    {{- with $relabel.modulus }}
    modulus = {{ . }}
    {{- end }}
    {{- with $relabel.action }}
    action = {{ . | quote }}
    {{- end }}
  }
  {{- end }}
  {{- with $remoteWrite.wal }}
  wal {
    {{- with .truncateFrequency }}
    truncate_frequency = {{ . | quote }}
    {{- end }}
    {{- with .minKeepaliveTime }}
    min_keepalive_time = {{ . | quote }}
    {{- end }}
    {{- with .maxKeepaliveTime }}
    max_keepalive_time = {{ . | quote }}
    {{- end }}
  }
  {{- end }}
}
{{- end -}}
