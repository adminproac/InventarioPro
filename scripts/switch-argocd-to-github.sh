#!/usr/bin/env bash
# Ejecutar despues de: gh auth login && git push origin main
set -euo pipefail
kubectl -n argocd patch app inventariopro --type=merge \
  -p='{"spec":{"source":{"repoURL":"https://github.com/adminproac/InventarioPro.git"}}}'
kubectl -n argocd annotate app inventariopro argocd.argoproj.io/refresh=hard --overwrite
echo "Argo CD ahora sincroniza directamente desde https://github.com/adminproac/InventarioPro.git"
