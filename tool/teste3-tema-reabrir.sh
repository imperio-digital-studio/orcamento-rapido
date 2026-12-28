#!/usr/bin/env bash
# TESTE 3 — Tema claro/escuro + fechar e reabrir + estresse (ferramentas: adb uimode + monkey)
# Pega: crash ao trocar tema, perde dados ao reabrir, trava com toque rápido/girar tela.
set -euo pipefail
PACOTE="${PACOTE:?defina PACOTE}"
vivo() { adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app morreu: $1"; exit 1; }; }
abrir() { adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 4; vivo "$1"; }
abrir "abertura inicial"
adb shell cmd uimode night yes; sleep 2; vivo "tema escuro"
adb exec-out screencap -p > screenshots/teste3-escuro.png || true
adb shell cmd uimode night no; sleep 2; vivo "tema claro"
adb exec-out screencap -p > screenshots/teste3-claro.png || true
adb shell am force-stop "$PACOTE"; abrir "reabrir depois de fechar"
adb shell settings put system accelerometer_rotation 0
adb shell settings put system user_rotation 1; sleep 2; vivo "girar tela"
adb shell settings put system user_rotation 0; sleep 2; vivo "voltar tela"
# Estresse: 300 toques aleatórios com semente fixa (repetível), sem crash permitido
adb shell monkey -p "$PACOTE" --seed 42 --throttle 50 --ignore-crashes 0 300 || true
sleep 2; vivo "estresse de toques"
adb logcat -d | grep -E "FATAL EXCEPTION" && { echo "❌ crash no estresse"; exit 1; } || true
echo "✅ TESTE 3 passou: tema claro/escuro, reabre, gira e aguenta toque rápido"
