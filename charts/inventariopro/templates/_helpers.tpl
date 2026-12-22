{{- define "inventariopro.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "inventariopro.commonLabels" -}}
app.kubernetes.io/part-of: inventariopro
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ include "inventariopro.chart" . }}
{{- end -}}
