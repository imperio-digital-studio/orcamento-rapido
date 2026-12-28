#!/usr/bin/env bash
# TESTE 5 — Tela pequena + letra grande (adb wm/settings)
# Pega: botão cortado, texto estourando a tela, idoso com fonte grande sem conseguir usar.
set -euo pipefail
PACOTE="${PACOTE:?defina PACOTE}"
mkdir -p screenshots
restaurar() {
  adb shell wm size reset >/dev/null 2>&1 || true
  adb shell wm density reset >/dev/null 2>&1 || true
  adb shell settings put system font_scale 1.0 >/dev/null 2>&1 || true
}
trap restaurar EXIT
vivo() { adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app morreu: $1"; exit 1; }; }
# Celular simples: tela 720x1280 e letra 30% maior (acessibilidade)
adb shell wm size 720x1280; adb shell wm density 320
adb shell settings put system font_scale 1.3
adb shell am force-stop "$PACOTE"
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 4
vivo "tela pequena com letra grande"
adb exec-out screencap -p > screenshots/teste5-tela-pequena-letra-grande.png || true
# Rola a tela para ver se o conteúdo de baixo existe e não trava
adb shell input swipe 360 1000 360 400 300; sleep 1; vivo "rolar em tela pequena"
adb exec-out screencap -p > screenshots/teste5-rolado.png || true
restaurar; trap - EXIT
adb logcat -d | grep -E "FATAL EXCEPTION" && { echo "❌ crash em tela pequena"; exit 1; } || true
echo "✅ TESTE 5 passou: tela pequena e letra grande sem travar (print para conferir corte)"
