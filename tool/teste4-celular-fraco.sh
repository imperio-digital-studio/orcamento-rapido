#!/usr/bin/env bash
# TESTE 4 — Celular fraco / pouca memória (adb)
# Pega: app pesado que o Android mata, crash quando falta memória, tela que não volta.
# Rápido: simula pressão de memória no mesmo emulador, sem baixar nada.
set -euo pipefail
PACOTE="${PACOTE:?defina PACOTE}"; MEMORIA_MAX_KB="${MEMORIA_MAX_KB:-512000}"
mkdir -p screenshots
vivo() { adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app morreu: $1"; exit 1; }; }
abrir() { adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 4; vivo "$1"; }
abrir "abertura"
# Memória que o app está usando (PSS total, em KB)
PSS=$(adb shell dumpsys meminfo "$PACOTE" | awk '/TOTAL PSS:/{print $3; exit}')
echo "memória do app: ${PSS:-?} KB (limite ${MEMORIA_MAX_KB} KB)"
if [ -n "${PSS:-}" ] && [ "$PSS" -gt "$MEMORIA_MAX_KB" ]; then
  echo "❌ app pesado demais para celular fraco"; exit 1
fi
# Pressão de memória: Android avisa "falta memória" e depois mata app em segundo plano
adb shell am send-trim-memory "$PACOTE" RUNNING_CRITICAL || true
sleep 2; vivo "pressão de memória"
adb shell input keyevent KEYCODE_HOME; sleep 1
adb shell am kill "$PACOTE" || true   # mata em segundo plano, como celular fraco faz
abrir "reabrir depois de ser morto por falta de memória"
adb exec-out screencap -p > screenshots/teste4-celular-fraco.png || true
adb logcat -d | grep -E "FATAL EXCEPTION" && { echo "❌ crash no celular fraco"; exit 1; } || true
echo "✅ TESTE 4 passou: leve na memória e volta depois de ser morto"
