{{/*
Expand the name of the chart.
*/}}
{{- define "servarr-common.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "servarr-common.fullname" -}}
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
Prefix of the environment variables the app reads its config from
(SONARR__AUTH__APIKEY, ...). The app chart's name, not nameOverride: renaming
the release must not change which variables the app reads.
*/}}
{{- define "servarr-common.envPrefix" -}}
{{- .Chart.Name | upper }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "servarr-common.labels" -}}
helm.sh/chart: {{ include "servarr-common.name" . }}
app.kubernetes.io/name: {{ include "servarr-common.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "servarr-common.selectorLabels" -}}
app.kubernetes.io/name: {{ include "servarr-common.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Whether to use Postgres (any mode except sqlite)
*/}}
{{- define "servarr-common.usePostgres" -}}
{{- if ne (default "sqlite" .Values.database.mode) "sqlite" -}}
true
{{- end -}}
{{- end }}

{{/*
Whether to run wait-for-postgres init container
*/}}
{{- define "servarr-common.waitForPostgres" -}}
{{- if eq (include "servarr-common.usePostgres" .) "true" -}}
  {{- if eq .Values.database.mode "postgresExternal" -}}
    {{- if .Values.database.postgresExternal.waitForPostgres -}}
true
    {{- end -}}
  {{- else if eq .Values.database.mode "cnpgExisting" -}}
    {{- if .Values.database.cnpgExisting.waitForPostgres -}}
true
    {{- end -}}
  {{- else if eq .Values.database.mode "postgresBitnami" -}}
true
  {{- end -}}
{{- end -}}
{{- end }}
