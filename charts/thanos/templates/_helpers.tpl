{{/*
Expand the name of the chart.
*/}}
{{- define "thanos.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "thanos.fullname" -}}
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
{{- define "thanos.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "thanos.labels" -}}
helm.sh/chart: {{ include "thanos.chart" . }}
{{ include "thanos.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- with .Values.commonLabels }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "thanos.selectorLabels" -}}
app.kubernetes.io/name: {{ include "thanos.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Objstore secret name
*/}}
{{- define "thanos.objstoreConfigSecretName" -}}
{{- if .Values.objstoreConfig.create -}}
{{- default (printf "%s-objstore-config" (include "thanos.fullname" .)) .Values.objstoreConfig.name }}
{{- else -}}
{{- .Values.objstoreConfig.name }}
{{- end -}}
{{- end -}}

{{/*
Objstore config hash
*/}}
{{- define "thanos.objstoreConfigHash" -}}
{{- with .Values.objstoreConfig.value }}
{{- if kindIs "string" . }}
{{- sha256sum . }}
{{- else }}
{{- toYaml . | sha256sum }}
{{- end }}
{{- end }}
{{- end -}}

{{/*
The Thanos image to use
*/}}
{{- define "thanos.image" -}}
{{- $tag := ternary (printf ":%s" (default (printf "v%s" .Chart.AppVersion) .Values.image.tag)) "" (ne .Values.image.tag "-") }}
{{- $digest := ternary (printf "@%s" .Values.image.digest) "" (not (empty .Values.image.digest)) }}
{{- printf "%s%s%s" .Values.image.repository $tag $digest }}
{{- end }}

{{/*
The config reloader image to use
*/}}
{{- define "thanos.configReloaderImage" -}}
{{- $tag := ternary (printf ":%s" .Values.rule.configReloader.image.tag) "" (not (empty .Values.rule.configReloader.image.tag)) }}
{{- $digest := ternary (printf "@%s" .Values.rule.configReloader.image.digest) "" (not (empty .Values.rule.configReloader.image.digest)) }}
{{- printf "%s%s%s" .Values.rule.configReloader.image.repository $tag $digest }}
{{- end }}

{{/* Get Ingress API Version */}}
{{- define "thanos.ingress.apiVersion" -}}
  {{- if and (.Capabilities.APIVersions.Has "networking.k8s.io/v1") (semverCompare ">= 1.19-0" .Capabilities.KubeVersion.Version) -}}
      {{- print "networking.k8s.io/v1" -}}
  {{- else -}}
    {{- print "extensions/v1beta1" -}}
  {{- end -}}
{{- end -}}

{{/* Check Ingress stability */}}
{{- define "thanos.ingress.isStable" -}}
  {{- eq (include "thanos.ingress.apiVersion" .) "networking.k8s.io/v1" -}}
{{- end -}}

{{/* Check Ingress supports pathType */}}
{{/* pathType was added to networking.k8s.io/v1beta1 in Kubernetes 1.18 */}}
{{- define "thanos.ingress.supportsPathType" -}}
  {{- or (eq (include "thanos.ingress.isStable" .) "true") (and (eq (include "thanos.ingress.apiVersion" .) "networking.k8s.io/v1beta1") (semverCompare ">= 1.18-0" .Capabilities.KubeVersion.Version)) -}}
{{- end -}}

{{/* Get HorizontalPodAutoscaler API Version */}}
{{- define "thanos.hpa.apiVersion" -}}
  {{- if and (.Capabilities.APIVersions.Has "autoscaling/v2") (semverCompare ">= 1.23-0" .Capabilities.KubeVersion.Version) -}}
      {{- print "autoscaling/v2" -}}
  {{- else -}}
    {{- print "autoscaling/v2beta2" -}}
  {{- end -}}
{{- end -}}

{{/* Get PodDisruptionBudget API Version */}}
{{- define "thanos.pdb.apiVersion" -}}
  {{- if and (.Capabilities.APIVersions.Has "policy/v1") (semverCompare ">= 1.21-0" .Capabilities.KubeVersion.Version) -}}
      {{- print "policy/v1" -}}
  {{- else -}}
    {{- print "policy/v1beta1" -}}
  {{- end -}}
{{- end -}}

{{/* Check if we have query ingress */}}
{{- define "thanos.queryIngress.enabled" -}}
  {{- or (and .Values.query.enabled .Values.query.ingress.enabled) (and .Values.queryFrontend.enabled .Values.queryFrontend.ingress.enabled) -}}
{{- end -}}

{{/* Get the query ingress url */}}
{{- define "thanos.queryIngress.url" -}}
  {{- if and .Values.queryFrontend.enabled .Values.queryFrontend.ingress.enabled -}}
    {{- if .Values.queryFrontend.ingress.tls -}}
      {{- printf "https://%s%s" (first (first .Values.queryFrontend.ingress.tls).hosts) .Values.queryFrontend.ingress.path -}}
    {{- else -}}
      {{- printf "http://%s%s" (first .Values.queryFrontend.ingress.hosts) .Values.queryFrontend.ingress.path -}}
    {{- end -}}
  {{- else if .Values.query.ingress.enabled -}}
    {{- if .Values.query.ingress.tls -}}
      {{- printf "https://%s%s" (first (first .Values.query.ingress.tls).hosts) .Values.query.ingress.path -}}
    {{- else -}}
      {{- printf "http://%s%s" (first .Values.query.ingress.hosts) .Values.query.ingress.path -}}
    {{- end -}}
  {{- else -}}
    {{- print "" -}}
  {{- end -}}
{{- end -}}

{{/*
Patch the label selector on an object
*/}}
{{- define "thanos.patchLabelSelector" -}}
{{- if not (hasKey ._target "labelSelector") }}
{{- $selectorLabels := (include ._selectorLabelsTemplate .) | fromYaml }}
{{- $_ := set ._target "labelSelector" (dict "matchLabels" $selectorLabels) }}
{{- end }}
{{- end }}

{{/*
Patch pod affinity
*/}}
{{- define "thanos.patchPodAffinity" -}}
{{- if (hasKey ._podAffinity "requiredDuringSchedulingIgnoredDuringExecution") }}
{{- range $term := ._podAffinity.requiredDuringSchedulingIgnoredDuringExecution }}
{{- include "thanos.patchLabelSelector" (merge (dict "_target" $term) $) }}
{{- end }}
{{- end }}
{{- if (hasKey ._podAffinity "preferredDuringSchedulingIgnoredDuringExecution") }}
{{- range $weightedTerm := ._podAffinity.preferredDuringSchedulingIgnoredDuringExecution }}
{{- include "thanos.patchLabelSelector" (merge (dict "_target" $weightedTerm.podAffinityTerm) $) }}
{{- end }}
{{- end }}
{{- end }}

{{/*
The SPIFFE helper image to use
*/}}
{{- define "thanos.spiffeHelperImage" -}}
{{- $tag := ternary (printf ":%s" .Values.spiffe.helper.image.tag) "" (not (empty .Values.spiffe.helper.image.tag)) }}
{{- $digest := ternary (printf "@%s" .Values.spiffe.helper.image.digest) "" (not (empty .Values.spiffe.helper.image.digest)) }}
{{- printf "%s%s%s" .Values.spiffe.helper.image.repository $tag $digest }}
{{- end }}

{{/*
Returns "true" if SPIFFE workload identity is configured for a component; expects a dict with "root" and "component" keys
*/}}
{{- define "thanos.spiffe.enabled" -}}
{{- if and .root.Values.spiffe.enabled ((.component.spiffe).roleArn) -}}
true
{{- end -}}
{{- end }}

{{/*
Returns "true" if SPIFFE workload identity is configured for any component
*/}}
{{- define "thanos.spiffe.anyEnabled" -}}
{{- $components := list (list .Values.compact.enabled .Values.compact) (list .Values.storeGateway.enabled .Values.storeGateway) (list .Values.rule.enabled .Values.rule) (list .Values.receive.enabled .Values.receive.ingestor) }}
{{- range $component := $components }}
{{- if and (index $component 0) (include "thanos.spiffe.enabled" (dict "root" $ "component" (index $component 1))) -}}
true
{{- end }}
{{- end }}
{{- end }}

{{/*
SPIFFE helper config map name
*/}}
{{- define "thanos.spiffe.configMapName" -}}
{{- printf "%s-spiffe-helper" (include "thanos.fullname" .) | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
SPIFFE helper config
*/}}
{{- define "thanos.spiffe.helperConfig" -}}
agent_address = {{ printf "/spiffe-workload-api/%s" .Values.spiffe.agentSocketName | quote }}
cert_dir = "/run/identity"
daemon_mode = true
jwt_svids = [{jwt_audience = {{ .Values.spiffe.audience | quote }}, jwt_svid_file_name = "token"}]
jwt_svid_file_mode = 0644
health_checks {
  listener_enabled = true
  bind_port = {{ .Values.spiffe.helper.healthPort | int }}
}
{{- end }}

{{/*
SPIFFE environment variables for a component default container; expects a dict with "root" and "component" keys
*/}}
{{- define "thanos.spiffe.env" -}}
- name: AWS_ROLE_ARN
  value: {{ .component.spiffe.roleArn | quote }}
- name: AWS_WEB_IDENTITY_TOKEN_FILE
  value: /run/identity/token
{{- end }}

{{/*
SPIFFE volume mounts for a component default container
*/}}
{{- define "thanos.spiffe.volumeMounts" -}}
- mountPath: /run/identity
  name: spiffe-identity
  readOnly: true
{{- end }}

{{/*
SPIFFE helper native sidecar container (init container with restartPolicy Always) for a component pod; the startup probe only passes once the JWT-SVID has been written, so the default container doesn't start without a token; expects a dict with "root" and "component" keys
*/}}
{{- define "thanos.spiffe.container" -}}
- name: spiffe-helper
  {{- with .root.Values.spiffe.helper.securityContext }}
  securityContext:
    {{- toYaml . | nindent 4 }}
  {{- end }}
  image: {{ include "thanos.spiffeHelperImage" .root }}
  imagePullPolicy: {{ .root.Values.spiffe.helper.image.pullPolicy }}
  restartPolicy: Always
  args:
    - -config
    - /etc/spiffe-helper/helper.conf
  ports:
    - name: spiffe-health
      protocol: TCP
      containerPort: {{ .root.Values.spiffe.helper.healthPort }}
  startupProbe:
    httpGet:
      path: /ready
      port: spiffe-health
    periodSeconds: 2
    failureThreshold: 60
  livenessProbe:
    httpGet:
      path: /live
      port: spiffe-health
  volumeMounts:
    - mountPath: /etc/spiffe-helper
      name: spiffe-helper-config
      readOnly: true
    - mountPath: /spiffe-workload-api
      name: spiffe-workload-api
      readOnly: true
    - mountPath: /run/identity
      name: spiffe-identity
      readOnly: false
  {{- with .root.Values.spiffe.helper.resources }}
  resources:
    {{- toYaml . | nindent 4 }}
  {{- end }}
{{- end }}

{{/*
SPIFFE volumes for a component pod; expects a dict with "root" and "component" keys
*/}}
{{- define "thanos.spiffe.volumes" -}}
- name: spiffe-helper-config
  configMap:
    name: {{ include "thanos.spiffe.configMapName" .root }}
- name: spiffe-workload-api
  csi:
    driver: {{ .root.Values.spiffe.csiDriver }}
    readOnly: true
- name: spiffe-identity
  emptyDir:
    medium: Memory
{{- end }}
