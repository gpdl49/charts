{{- define "servarr-common.cnpgDatabase" -}}
{{- if and (eq .Values.database.mode "cnpgExisting") .Values.database.cnpgExisting.createDatabases }}
apiVersion: postgresql.cnpg.io/v1
kind: Database
metadata:
  name: {{ include "servarr-common.fullname" . }}-main
  labels:
    {{- include "servarr-common.labels" . | nindent 4 }}
spec:
  cluster:
    name: {{ .Values.database.cnpgExisting.clusterName | default "servarr-pg" }}
  name: {{ .Values.database.cnpgExisting.mainDatabase }}
  owner: {{ .Values.database.cnpgExisting.owner | default "servarr" }}
---
apiVersion: postgresql.cnpg.io/v1
kind: Database
metadata:
  name: {{ include "servarr-common.fullname" . }}-log
  labels:
    {{- include "servarr-common.labels" . | nindent 4 }}
spec:
  cluster:
    name: {{ .Values.database.cnpgExisting.clusterName | default "servarr-pg" }}
  name: {{ .Values.database.cnpgExisting.logDatabase }}
  owner: {{ .Values.database.cnpgExisting.owner | default "servarr" }}
{{- end }}
{{- end }}
