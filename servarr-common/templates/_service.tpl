{{- define "servarr-common.service" -}}
apiVersion: v1
kind: Service
metadata:
  name: {{ include "servarr-common.fullname" . }}
  labels:
    {{- include "servarr-common.labels" . | nindent 4 }}
  {{- with .Values.service.annotations }}
  annotations:
    {{- toYaml . | nindent 4 }}
  {{- end }}
spec:
  type: {{ .Values.service.type }}
  selector:
    {{- include "servarr-common.selectorLabels" . | nindent 4 }}
    app: {{ include "servarr-common.name" . }}
  ports:
    - port: {{ .Values.service.port }}
      targetPort: http
      protocol: TCP
      name: http
{{- end }}
