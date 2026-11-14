{{/*
Expand the name of the chart.
*/}}
{{- define "seerr.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
*/}}
{{- define "seerr.fullname" -}}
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
{{- define "seerr.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{ include "seerr.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels. Immutable on the StatefulSet: changing nameOverride on an
existing release fails the upgrade.
*/}}
{{- define "seerr.selectorLabels" -}}
app.kubernetes.io/name: {{ include "seerr.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "seerr.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "seerr.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "seerr.configPersistenceName" -}}
{{- default (printf "%s-config" (include "seerr.fullname" .)) .Values.config.persistence.name }}
{{- end }}

{{/*
Image reference: registry/repository:tag[@sha256:digest].
The tag may already carry a digest (Renovate pins chart defaults as
`tag: latest@sha256:…`); a separate `digest` value replaces it.
*/}}
{{- define "seerr.imageRef" -}}
{{- $digest := trimPrefix "sha256:" (.digest | default "") -}}
{{- if $digest -}}
{{- printf "%s/%s:%s@sha256:%s" .registry .repository (regexReplaceAll "@sha256:.*$" .tag "") $digest -}}
{{- else -}}
{{- printf "%s/%s:%s" .registry .repository .tag -}}
{{- end -}}
{{- end }}

{{- define "seerr.image" -}}
{{- $i := .Values.image -}}
{{- include "seerr.imageRef" (dict "registry" $i.registry "repository" $i.repository "tag" ($i.tag | default .Chart.AppVersion) "digest" $i.digest) -}}
{{- end }}

{{- define "seerr.volumePermissions.image" -}}
{{- include "seerr.imageRef" .Values.volumePermissions.image -}}
{{- end }}

{{- define "seerr.settings.helmEnabled" -}}
{{- eq (.Values.settings.management | default "ui") "helm" -}}
{{- end }}

{{/*
Sorted, de-duplicated Secret names referenced by settings.secretRefs.
*/}}
{{- define "seerr.settings.secretNames" -}}
{{- $names := list }}
{{- range .Values.settings.secretRefs }}
{{- $names = append $names .secret }}
{{- end }}
{{- $names | uniq | sortAlpha | join "," }}
{{- end }}
