{{/*
Common name/label helpers. The Service names are consumed by the nginx
ConfigMap, so they must stay stable per release.
*/}}
{{- define "gpo-apps.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "gpo-apps.fullname" -}}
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

{{- define "gpo-apps.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/name: {{ include "gpo-apps.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "gpo-apps.selectorLabels" -}}
app.kubernetes.io/name: {{ include "gpo-apps.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "gpo-apps.componentLabels" -}}
{{ include "gpo-apps.labels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{- define "gpo-apps.componentSelectorLabels" -}}
{{ include "gpo-apps.selectorLabels" .root }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{- define "gpo-apps.imageTag" -}}
{{- .Values.image.tag | default (printf "v%s" .Chart.AppVersion) }}
{{- end }}

{{- define "gpo-apps.apiImage" -}}
{{ .Values.image.registry }}/{{ .Values.image.namespace }}/gpo-api:{{ include "gpo-apps.imageTag" . }}
{{- end }}

{{- define "gpo-apps.webImage" -}}
{{ .Values.image.registry }}/{{ .Values.image.namespace }}/gpo-web:{{ include "gpo-apps.imageTag" . }}
{{- end }}

{{- define "gpo-apps.dbName" -}}
{{- printf "%s-db" (include "gpo-apps.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "gpo-apps.apiName" -}}
{{- printf "%s-api" (include "gpo-apps.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "gpo-apps.webName" -}}
{{- printf "%s-web" (include "gpo-apps.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/* DSN built from the db values; password is injected via Secret in the pod. */}}
{{- define "gpo-apps.dbDSN" -}}
postgres://{{ .Values.db.auth.username }}:$(GPO_DB_PASSWORD)@{{ include "gpo-apps.dbName" . }}:5432/{{ .Values.db.auth.database }}?sslmode=disable&timezone=UTC
{{- end }}
