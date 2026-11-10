{{- define "servarr-common.statefulset" -}}
{{- $prefix := include "servarr-common.envPrefix" . }}
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: {{ include "servarr-common.fullname" . }}
  labels:
    {{- include "servarr-common.labels" . | nindent 4 }}
    app: {{ include "servarr-common.name" . }}
spec:
  serviceName: {{ include "servarr-common.fullname" . }}
  replicas: {{ .Values.replicaCount }}
  selector:
    matchLabels:
      {{- include "servarr-common.selectorLabels" . | nindent 6 }}
      app: {{ include "servarr-common.name" . }}
  template:
    metadata:
      labels:
        {{- include "servarr-common.labels" . | nindent 8 }}
        app: {{ include "servarr-common.name" . }}
    spec:
      {{- with .Values.nodeSelector }}
      nodeSelector:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.affinity }}
      affinity:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      {{- with .Values.tolerations }}
      tolerations:
        {{- toYaml . | nindent 8 }}
      {{- end }}
      initContainers:
        # Up to chart 0.1.x a read-only ConfigMap was bind-mounted over
        # /config/config.xml, which left an empty placeholder file on the PVC.
        # The app refuses to start on an empty config.xml, so remove it and let
        # the app write its own.
        - name: config-xml-placeholder
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          command:
            - sh
            - -c
            - '[ -s /config/config.xml ] || rm -f /config/config.xml'
          resources:
            {{- toYaml .Values.initContainer.resources | nindent 12 }}
          volumeMounts:
            - name: config
              mountPath: /config
      {{- if eq (include "servarr-common.waitForPostgres" .) "true" }}
        - name: wait-for-postgres
          image: "{{ .Values.waitForPostgres.image.repository }}:{{ .Values.waitForPostgres.image.tag }}"
          imagePullPolicy: {{ .Values.waitForPostgres.image.pullPolicy }}
          resources:
            {{- toYaml .Values.initContainer.resources | nindent 12 }}
          env:
            {{- if eq .Values.database.mode "postgresExternal" }}
            - name: POSTGRES_HOST
              value: {{ .Values.database.postgresExternal.host | quote }}
            - name: POSTGRES_PORT
              {{- if .Values.database.postgresExternal.existingSecret }}
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.postgresExternal.existingSecret }}
                  key: {{ .Values.database.postgresExternal.existingSecretKeys.port }}
              {{- else }}
              value: {{ .Values.database.postgresExternal.port | quote }}
              {{- end }}
            - name: POSTGRES_USER
              {{- if .Values.database.postgresExternal.existingSecret }}
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.postgresExternal.existingSecret }}
                  key: {{ .Values.database.postgresExternal.existingSecretKeys.username }}
              {{- else }}
              value: {{ .Values.database.postgresExternal.username | quote }}
              {{- end }}
            {{- else if eq .Values.database.mode "cnpgExisting" }}
            - name: POSTGRES_HOST
              value: {{ .Values.database.cnpgExisting.host | quote }}
            - name: POSTGRES_PORT
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.cnpgExisting.existingSecret }}
                  key: {{ .Values.database.cnpgExisting.existingSecretKeys.port }}
            - name: POSTGRES_USER
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.cnpgExisting.existingSecret }}
                  key: {{ .Values.database.cnpgExisting.existingSecretKeys.username }}
            {{- else if eq .Values.database.mode "postgresBitnami" }}
            - name: POSTGRES_HOST
              value: {{ include "servarr-common.fullname" . }}-postgresql.{{ .Release.Namespace }}.svc.cluster.local
            - name: POSTGRES_PORT
              value: "5432"
            - name: POSTGRES_USER
              valueFrom:
                secretKeyRef:
                  name: {{ include "servarr-common.fullname" . }}-postgresql
                  key: user
            {{- end }}
          command:
            - sh
            - -c
            - |
              until pg_isready -h "$POSTGRES_HOST" -p "$POSTGRES_PORT" -U "$POSTGRES_USER"; do
                echo "Waiting for Postgres to be ready..."
                sleep 2
              done
              echo "Postgres is ready!"
      {{- end }}
      containers:
        - name: {{ include "servarr-common.name" . }}
          image: "{{ .Values.image.repository }}:{{ .Values.image.tag }}"
          imagePullPolicy: {{ .Values.image.pullPolicy }}
          env:
            - name: TZ
              value: {{ .Values.env.TZ | quote }}
            # config.xml is app-owned and writable; these keys are pinned from Git
            # instead. The app reads every one of them from env ahead of the file,
            # so upstream-added keys and UI settings persist while auth, API key,
            # port and URL base cannot drift.
            - name: {{ $prefix }}__AUTH__METHOD
              value: {{ .Values.config.authenticationMethod | quote }}
            - name: {{ $prefix }}__AUTH__REQUIRED
              value: {{ .Values.config.authenticationRequired | quote }}
            - name: {{ $prefix }}__AUTH__APIKEY
              {{- if .Values.config.apiKeySecret.name }}
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.config.apiKeySecret.name }}
                  key: {{ .Values.config.apiKeySecret.key }}
              {{- else }}
              value: {{ required "config.apiKey or config.apiKeySecret is required: without it the app generates a new key" .Values.config.apiKey | quote }}
              {{- end }}
            - name: {{ $prefix }}__SERVER__BINDADDRESS
              value: {{ .Values.config.bindAddress | quote }}
            - name: {{ $prefix }}__SERVER__PORT
              value: {{ .Values.config.port | quote }}
            - name: {{ $prefix }}__SERVER__URLBASE
              value: {{ .Values.config.urlBase | quote }}
            - name: {{ $prefix }}__SERVER__ENABLESSL
              value: {{ .Values.config.enableSsl | quote }}
            - name: {{ $prefix }}__SERVER__SSLPORT
              value: {{ .Values.config.sslPort | quote }}
            {{- with .Values.config.sslCertPath }}
            - name: {{ $prefix }}__SERVER__SSLCERTPATH
              value: {{ . | quote }}
            {{- end }}
            {{- with .Values.config.sslCertPassword }}
            - name: {{ $prefix }}__SERVER__SSLCERTPASSWORD
              value: {{ . | quote }}
            {{- end }}
            {{- with .Values.config.allowedHosts }}
            - name: {{ $prefix }}__SERVER__ALLOWEDHOSTS
              value: {{ . | quote }}
            {{- end }}
            {{- with .Values.config.trustedNetworks }}
            - name: {{ $prefix }}__SERVER__TRUSTEDNETWORKS
              value: {{ . | quote }}
            {{- end }}
            - name: {{ $prefix }}__APP__INSTANCENAME
              value: {{ .Values.config.instanceName | quote }}
            - name: {{ $prefix }}__APP__LAUNCHBROWSER
              value: {{ .Values.config.launchBrowser | quote }}
            - name: {{ $prefix }}__UPDATE__MECHANISM
              value: {{ .Values.config.updateMechanism | quote }}
            - name: {{ $prefix }}__UPDATE__BRANCH
              value: {{ .Values.config.branch | quote }}
            - name: {{ $prefix }}__LOG__LEVEL
              value: {{ .Values.config.logLevel | quote }}
            {{- if eq (include "servarr-common.usePostgres" .) "true" }}
            {{- if eq .Values.database.mode "postgresExternal" }}
            - name: {{ $prefix }}__POSTGRES__HOST
              value: {{ .Values.database.postgresExternal.host | quote }}
            - name: {{ $prefix }}__POSTGRES__PORT
              {{- if .Values.database.postgresExternal.existingSecret }}
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.postgresExternal.existingSecret }}
                  key: {{ .Values.database.postgresExternal.existingSecretKeys.port }}
              {{- else }}
              value: {{ .Values.database.postgresExternal.port | quote }}
              {{- end }}
            - name: {{ $prefix }}__POSTGRES__USER
              {{- if .Values.database.postgresExternal.existingSecret }}
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.postgresExternal.existingSecret }}
                  key: {{ .Values.database.postgresExternal.existingSecretKeys.username }}
              {{- else }}
              value: {{ .Values.database.postgresExternal.username | quote }}
              {{- end }}
            - name: {{ $prefix }}__POSTGRES__PASSWORD
              {{- if .Values.database.postgresExternal.existingSecret }}
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.postgresExternal.existingSecret }}
                  key: {{ .Values.database.postgresExternal.existingSecretKeys.password }}
              {{- else }}
              value: {{ .Values.database.postgresExternal.password | quote }}
              {{- end }}
            - name: {{ $prefix }}__POSTGRES__MAINDB
              value: {{ .Values.database.postgresExternal.mainDatabase | quote }}
            - name: {{ $prefix }}__POSTGRES__LOGDB
              value: {{ .Values.database.postgresExternal.logDatabase | quote }}
            {{- else if eq .Values.database.mode "cnpgExisting" }}
            - name: {{ $prefix }}__POSTGRES__HOST
              value: {{ .Values.database.cnpgExisting.host | quote }}
            - name: {{ $prefix }}__POSTGRES__PORT
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.cnpgExisting.existingSecret }}
                  key: {{ .Values.database.cnpgExisting.existingSecretKeys.port }}
            - name: {{ $prefix }}__POSTGRES__USER
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.cnpgExisting.existingSecret }}
                  key: {{ .Values.database.cnpgExisting.existingSecretKeys.username }}
            - name: {{ $prefix }}__POSTGRES__PASSWORD
              valueFrom:
                secretKeyRef:
                  name: {{ .Values.database.cnpgExisting.existingSecret }}
                  key: {{ .Values.database.cnpgExisting.existingSecretKeys.password }}
            - name: {{ $prefix }}__POSTGRES__MAINDB
              value: {{ .Values.database.cnpgExisting.mainDatabase | quote }}
            - name: {{ $prefix }}__POSTGRES__LOGDB
              value: {{ .Values.database.cnpgExisting.logDatabase | quote }}
            {{- else if eq .Values.database.mode "postgresBitnami" }}
            - name: {{ $prefix }}__POSTGRES__HOST
              value: {{ include "servarr-common.fullname" . }}-postgresql.{{ .Release.Namespace }}.svc.cluster.local
            - name: {{ $prefix }}__POSTGRES__PORT
              value: "5432"
            - name: {{ $prefix }}__POSTGRES__USER
              valueFrom:
                secretKeyRef:
                  name: {{ include "servarr-common.fullname" . }}-postgresql
                  key: user
            - name: {{ $prefix }}__POSTGRES__PASSWORD
              valueFrom:
                secretKeyRef:
                  name: {{ include "servarr-common.fullname" . }}-postgresql
                  key: password
            - name: {{ $prefix }}__POSTGRES__MAINDB
              value: {{ .Values.database.postgresBitnami.auth.database | quote }}
            - name: {{ $prefix }}__POSTGRES__LOGDB
              value: {{ .Values.database.postgresBitnami.auth.database }}-log
            {{- end }}
            {{- end }}
            {{- range .Values.extraEnv }}
            - name: {{ .name }}
              {{- if .value }}
              value: {{ .value | quote }}
              {{- else if .valueFrom }}
              valueFrom:
                {{- toYaml .valueFrom | nindent 16 }}
              {{- end }}
            {{- end }}
          {{- with .Values.extraEnvFrom }}
          envFrom:
            {{- toYaml . | nindent 12 }}
          {{- end }}
          ports:
            - containerPort: {{ .Values.config.port }}
              name: http
          livenessProbe:
            httpGet:
              path: /ping
              port: http
            {{- toYaml .Values.probes.liveness | nindent 12 }}
          readinessProbe:
            httpGet:
              path: /ping
              port: http
            {{- toYaml .Values.probes.readiness | nindent 12 }}
          volumeMounts:
            - name: config
              mountPath: /config
            {{- if .Values.mediaMount.enabled }}
            - name: media
              mountPath: {{ .Values.mediaMount.mountPath }}
            {{- end }}
          resources:
            {{- toYaml .Values.resources | nindent 12 }}
      volumes:
        - name: config
          {{- if .Values.persistence.enabled }}
          persistentVolumeClaim:
            claimName: {{ .Values.persistence.existingClaim | default (printf "%s-config" (include "servarr-common.fullname" .)) }}
          {{- else }}
          emptyDir: {}
          {{- end }}
        {{- if .Values.mediaMount.enabled }}
        - name: media
          persistentVolumeClaim:
            claimName: {{ .Values.mediaMount.existingClaim }}
        {{- end }}
{{- end }}
