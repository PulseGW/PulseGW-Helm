{{/*
Expand the name of the chart.
*/}}
{{- define "pulsegw.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "pulsegw.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "pulsegw.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "pulsegw.labels" -}}
helm.sh/chart: {{ include "pulsegw.chart" . }}
{{ include "pulsegw.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "pulsegw.selectorLabels" -}}
app.kubernetes.io/name: {{ include "pulsegw.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Service account name
*/}}
{{- define "pulsegw.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "pulsegw.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Admin bearer used in probes and Secret.
*/}}
{{- define "pulsegw.probeToken" -}}
{{- if .Values.adminToken.existingSecret -}}
{{- /* Probe token unavailable when using an opaque existingSecret; prefer /healthz. */ -}}
{{- else if not .Values.adminToken.value -}}
{{- fail "adminToken.value must be set (or adminToken.existingSecret). Generate with: openssl rand -hex 32" -}}
{{- else if or (eq .Values.adminToken.value "pulsegw-dev-token") (eq .Values.adminToken.value "changeme") (eq .Values.adminToken.value "secret") -}}
{{- fail "adminToken.value must not be a well-known insecure default" -}}
{{- else -}}
{{- .Values.adminToken.value -}}
{{- end -}}
{{- end }}

{{/*
Secret name holding the admin API token.
*/}}
{{- define "pulsegw.adminSecretName" -}}
{{- if .Values.adminToken.existingSecret -}}
{{- .Values.adminToken.existingSecret -}}
{{- else -}}
{{- printf "%s-admin" (include "pulsegw.fullname" .) -}}
{{- end -}}
{{- end }}
