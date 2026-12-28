#!/usr/bin/env bash
# TESTE 9 — Tempo de abertura + tamanho do APK (adb am start -W)
# Pega: app que demora para abrir (a pessoa desiste) e APK gigante que não baixa
# no celular simples / internet fraca. Bateria: abertura rápida = menos gasto.
# Limites ajustáveis: ABERTURA_MAX_MS (padrão 12000 no emulador, que é lento)
# e APK_MAX_MB (padrão 100; acima de 60 só avisa).
set -euo pipefail
APK="${APK:?defina APK}"; PACOTE="${PACOTE:?defina PACOTE}"
ABERTURA_MAX_MS="${ABERTURA_MAX_MS:-12000}"; APK_MAX_MB="${APK_MAX_MB:-100}"
TAMANHO_MB=$(( $(stat -c%s "$APK") / 1048576 ))
echo "tamanho do APK: ${TAMANHO_MB} MB (limite ${APK_MAX_MB} MB)"
[ "$TAMANHO_MB" -le 60 ] || echo "⚠️ APK grande: pensar em enxugar para celular simples"
[ "$TAMANHO_MB" -le "$APK_MAX_MB" ] || { echo "❌ APK grande demais"; exit 1; }
ATIVIDADE=$(adb shell cmd package resolve-activity --brief "$PACOTE" | tail -1 | tr -d '\r')
echo "tela inicial: $ATIVIDADE"
TEMPOS=""
for i in 1 2 3; do
  adb shell am force-stop "$PACOTE"; sleep 1
  SAIDA=$(adb shell am start -W -n "$ATIVIDADE" 2>/dev/null || true)
  MS=$(echo "$SAIDA" | awk -F': ' '/TotalTime/{print $2; exit}' | tr -d '\r')
  echo "abertura $i: ${MS:-?} ms"
  [ -n "${MS:-}" ] && TEMPOS="$TEMPOS $MS"
  sleep 2
done
# Usa o melhor dos 3 (emulador oscila); reprova só se até o melhor for lento
MELHOR=$(echo $TEMPOS | tr ' ' '\n' | sort -n | head -1)
[ -n "${MELHOR:-}" ] || { echo "❌ não mediu a abertura"; exit 1; }
[ "$MELHOR" -le "$ABERTURA_MAX_MS" ] || { echo "❌ abertura lenta demais: ${MELHOR} ms"; exit 1; }
adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app morreu na abertura"; exit 1; }
echo "✅ TESTE 9 passou: abre em ${MELHOR} ms e APK de ${TAMANHO_MB} MB"
