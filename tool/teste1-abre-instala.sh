#!/usr/bin/env bash
# TESTE 1 — Abre e instala (ferramenta: adb + aapt, já vem no GitHub Actions)
# Pega: APK que não instala, ícone/nome errado, app que fecha ao abrir (lição Orçamento v1.0.0)
set -euo pipefail
APK="${APK:?defina APK}"; PACOTE="${PACOTE:?defina PACOTE}"; NOME="${NOME:?defina NOME}"
AAPT=$(find "$ANDROID_HOME/build-tools" -name aapt | sort | tail -1)
"$AAPT" dump badging "$APK" | tee badging.txt
grep -q "application-label:'$NOME'" badging.txt
grep -qE "application: label='$NOME' icon='[^']+'" badging.txt
adb install -r "$APK"
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1
sleep 5
adb shell pidof "$PACOTE" || { echo "❌ app fechou ao abrir"; exit 1; }
adb logcat -d | grep -E "FATAL EXCEPTION|Process: $PACOTE.*died" && { echo "❌ crash no log"; exit 1; } || true
adb exec-out screencap -p > screenshots/teste1-inicio.png || true
echo "✅ TESTE 1 passou: instala, ícone/nome certos, abre e fica vivo"
