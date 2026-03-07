{{/*
Expand the name of the chart.
*/}}
{{- define "readarr.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "readarr.fullname" -}}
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
Common labels
*/}}
{{- define "readarr.labels" -}}
helm.sh/chart: {{ include "readarr.name" . }}
app.kubernetes.io/name: {{ include "readarr.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "readarr.selectorLabels" -}}
app.kubernetes.io/name: {{ include "readarr.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "readarr.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "readarr.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Whether to use Postgres (any mode except sqlite)
*/}}
{{- define "readarr.usePostgres" -}}
{{- if ne (default "sqlite" .Values.database.mode) "sqlite" -}}
true
{{- end -}}
{{- end }}

{{/*
Whether to run wait-for-postgres init container
*/}}
{{- define "readarr.waitForPostgres" -}}
{{- if eq (include "readarr.usePostgres" .) "true" -}}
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
