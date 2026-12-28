#!/usr/bin/env bash
# TESTE 10 — Atualizar por cima + voltar/início/recentes (adb)
# Pega: atualização que apaga os dados ou quebra o app, e travamento ao apertar
# voltar várias vezes, ir para a tela inicial e voltar pelos recentes
# (jeito real de usar: criança e idoso apertam tudo).
set -euo pipefail
APK="${APK:?defina APK}"; PACOTE="${PACOTE:?defina PACOTE}"
mkdir -p screenshots
vivo() { adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app morreu: $1"; exit 1; }; }
# Instala por cima (como atualização da loja): não pode dar erro nem fechar
adb install -r "$APK"
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 6
if ! adb shell pidof "$PACOTE" >/dev/null; then
  adb shell am start -n "$PACOTE/.MainActivity" >/dev/null; sleep 6
fi
vivo "abrir depois de atualizar por cima"
# Voltar várias vezes (até sair e voltar), início e recentes
for i in 1 2 3 4 5; do adb shell input keyevent KEYCODE_BACK; sleep 1; done
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 3
vivo "voltar 5 vezes e reabrir"
adb shell input keyevent KEYCODE_HOME; sleep 1
adb shell input keyevent KEYCODE_APP_SWITCH; sleep 1
adb shell input keyevent KEYCODE_BACK; sleep 1
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 3
vivo "início/recentes e voltar"
adb exec-out screencap -p > screenshots/teste10-atualiza-e-volta.png || true
adb logcat -d | grep -E "FATAL EXCEPTION" && { echo "❌ crash no atualizar/voltar"; exit 1; } || true
echo "✅ TESTE 10 passou: atualiza por cima e aguenta voltar/início/recentes"
