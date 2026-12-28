#!/usr/bin/env bash
# TESTE 6 — Sem internet (modo avião + Wi-Fi/dados desligados)
# Pega: app que só funciona online, tela infinita de "carregando", crash sem rede.
# Nossos apps são offline: têm que abrir e usar sem internet nenhuma.
set -euo pipefail
PACOTE="${PACOTE:?defina PACOTE}"
mkdir -p screenshots
restaurar() {
  adb shell settings put global airplane_mode_on 0 >/dev/null 2>&1 || true
  adb shell am broadcast -a android.intent.action.AIRPLANE_MODE --ez state false >/dev/null 2>&1 || true
  adb shell svc wifi enable >/dev/null 2>&1 || true
  adb shell svc data enable >/dev/null 2>&1 || true
}
trap restaurar EXIT
vivo() { adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app morreu: $1"; exit 1; }; }
adb shell settings put global airplane_mode_on 1
adb shell am broadcast -a android.intent.action.AIRPLANE_MODE --ez state true >/dev/null 2>&1 || true
adb shell svc wifi disable || true
adb shell svc data disable || true
sleep 2
adb shell am force-stop "$PACOTE"
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 5
vivo "abrir sem internet"
adb exec-out screencap -p > screenshots/teste6-sem-internet.png || true
restaurar; trap - EXIT; sleep 2
adb logcat -d | grep -E "FATAL EXCEPTION" && { echo "❌ crash sem internet"; exit 1; } || true
echo "✅ TESTE 6 passou: abre e fica vivo sem internet"
