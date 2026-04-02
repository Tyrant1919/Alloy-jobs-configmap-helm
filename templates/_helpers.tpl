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

{{- define "alloy-config.defaultForwardTo" -}}
{{- $receivers := list -}}
{{- range .Values.alloy.metrics.remoteWrites -}}
  {{- $receivers = append $receivers (printf "prometheus.remote_write.%s.receiver" .name) -}}
{{- end -}}
[{{- range $index, $receiver := $receivers }}{{- if $index }}, {{ end }}{{ $receiver }}{{- end }}]
{{- end -}}
