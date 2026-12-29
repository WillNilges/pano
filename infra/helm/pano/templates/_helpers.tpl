{{/*
Expand the name of the chart.
*/}}
{{- define "pano.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "pano.fullname" -}}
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
{{- define "pano.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "pano.labels" -}}
helm.sh/chart: {{ include "pano.chart" . }}
{{ include "pano.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "pano.selectorLabels" -}}
app.kubernetes.io/name: {{ include "pano.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "pano.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "pano.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
OpenBao agent-injector annotations.

Rendered into pod metadata (deployment and cronjob) so the injector sidecar
writes each configured secret to <secretVolumePath>/<KEY> before the container
starts. The consul templates themselves come from .Values.openbao.secrets,
which Helm never processes.

Callers must nindent the result to match their pod metadata depth.
*/}}
{{- define "pano.openbaoAnnotations" -}}
vault.hashicorp.com/agent-inject: "true"
vault.hashicorp.com/role: {{ .Values.openbao.role | quote }}
vault.hashicorp.com/secret-volume-path: {{ .Values.openbao.secretVolumePath | quote }}
{{- range $name, $template := .Values.openbao.secrets }}
vault.hashicorp.com/agent-inject-secret-{{ $name }}: {{ $.Values.openbao.secretPath | quote }}
vault.hashicorp.com/agent-inject-file-{{ $name }}: {{ $name }}
vault.hashicorp.com/agent-inject-perms-{{ $name }}: "0600"
vault.hashicorp.com/agent-inject-template-{{ $name }}: |
{{- $template | nindent 2 }}
{{- end }}
{{- end }}
