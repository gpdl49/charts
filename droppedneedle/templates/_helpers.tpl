{{/*
Expand the name of the chart.
*/}}
{{- define "droppedneedle.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "droppedneedle.fullname" -}}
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
{{- define "droppedneedle.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{ include "droppedneedle.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "droppedneedle.selectorLabels" -}}
app.kubernetes.io/name: {{ include "droppedneedle.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
DATA_ENC_KEY env entry, shared by the seed-config init container and the app
so both use the same Fernet key.
*/}}
{{- define "droppedneedle.dataEncKeyEnv" -}}
{{- if .Values.dataEncKey.secretName }}
- name: DATA_ENC_KEY
  valueFrom:
    secretKeyRef:
      name: {{ .Values.dataEncKey.secretName }}
      key: {{ .Values.dataEncKey.secretKey }}
{{- end }}
{{- end }}
