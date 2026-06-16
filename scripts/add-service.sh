#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <service-name> [image-repository] [image-tag]"
  exit 1
fi

SERVICE_NAME="$1"
IMAGE_REPOSITORY="${2:-nginx}"
IMAGE_TAG="${3:-latest}"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CHART_DIR="${REPO_ROOT}/charts/${SERVICE_NAME}"

if [[ -e "${CHART_DIR}" ]]; then
  echo "Service '${SERVICE_NAME}' already exists: ${CHART_DIR}"
  exit 1
fi

mkdir -p "${CHART_DIR}"

cat > "${CHART_DIR}/Chart.yaml" <<EOF
apiVersion: v2
name: ${SERVICE_NAME}
description: ${SERVICE_NAME} service chart
type: application
version: 0.1.0
appVersion: "1.0.0"
dependencies:
  - name: base-service
    version: 0.1.0
    repository: file://../base-service
    alias: base
EOF

cat > "${CHART_DIR}/values.yaml" <<EOF
base:
  nameOverride: ${SERVICE_NAME}
  deployment:
    replicaCount: 1
  image:
    repository: ${IMAGE_REPOSITORY}
    tag: "${IMAGE_TAG}"
    pullPolicy: IfNotPresent
  service:
    port: 80
EOF

for env in dev stage prod; do
  cat > "${CHART_DIR}/values-${env}.yaml" <<EOF
base:
  deployment:
    replicaCount: 1
  image:
    repository: ${IMAGE_REPOSITORY}
    tag: "${IMAGE_TAG}"
    pullPolicy: IfNotPresent
EOF
done

(cd "${CHART_DIR}" && helm dependency update .)

echo "Created service scaffold:"
echo "  - ${CHART_DIR}"
echo ""
echo "Next steps:"
echo "  1) Edit ${CHART_DIR}/values*.yaml with per-env image tags and replica counts"
echo "  2) Ensure target clusters have labels: gitops.argoproj.io/enabled=true, env=<env>, clusterName=<name>"
echo "  3) Commit and push — the services-multi-env ApplicationSet will pick it up automatically"
