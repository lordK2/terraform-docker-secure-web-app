#!/bin/sh
# Verify the secure web app end-to-end. Exits non-zero on any failure.
set -e
echo "== curl /health through Nginx =="
curl -fsS http://127.0.0.1:8080/health
echo
echo "== curl / through Nginx =="
curl -fsS http://127.0.0.1:8080/
echo
echo "== security headers present? =="
curl -sI http://127.0.0.1:8080/health | grep -i "x-content-type-options"
echo "== Flask is NOT exposed on the host (expect connection refused) =="
if curl -fsS --max-time 3 http://127.0.0.1:5000/health >/dev/null 2>&1; then
  echo "FAIL: Flask port 5000 is reachable from the host"
  exit 1
else
  echo "OK: Flask port 5000 is not reachable from the host"
fi
echo "ALL CHECKS PASSED"
