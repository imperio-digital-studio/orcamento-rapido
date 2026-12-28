#!/usr/bin/env bash
# TESTE 8 — Permissões (aapt + adb pm revoke)
# Pega: app pedindo permissão que não precisa (assusta o usuário e a loja reprova)
# e app que quebra quando a pessoa nega a permissão.
# PERMISSOES_PERMITIDAS="CAMERA RECORD_AUDIO" lista o que ESTE app pode pedir;
# qualquer outra permissão perigosa reprova. Sem a lista, só relata.
set -euo pipefail
APK="${APK:?defina APK}"; PACOTE="${PACOTE:?defina PACOTE}"
AAPT=$(find "$ANDROID_HOME/build-tools" -name aapt | sort | tail -1)
"$AAPT" dump permissions "$APK" | tee permissoes.txt
# App de loja nunca pode ir "debuggable" (aberto para fuçar)
if "$AAPT" dump badging "$APK" | grep -q "application-debuggable"; then
  echo "❌ APK debuggable — não pode publicar assim"; exit 1
fi
PERIGOSAS="CAMERA RECORD_AUDIO ACCESS_FINE_LOCATION ACCESS_COARSE_LOCATION READ_CONTACTS WRITE_CONTACTS READ_SMS SEND_SMS CALL_PHONE READ_CALL_LOG READ_EXTERNAL_STORAGE WRITE_EXTERNAL_STORAGE READ_MEDIA_IMAGES READ_MEDIA_VIDEO POST_NOTIFICATIONS"
FALHOU=0
for p in $PERIGOSAS; do
  if grep -q "android.permission.$p" permissoes.txt; then
    case " ${PERMISSOES_PERMITIDAS:-} " in
      *" $p "*) echo "permissão permitida neste app: $p" ;;
      *) if [ -n "${PERMISSOES_PERMITIDAS:-}" ]; then echo "❌ permissão não autorizada: $p"; FALHOU=1;
         else echo "⚠️ permissão perigosa (declarar em PERMISSOES_PERMITIDAS se for necessária): $p"; fi ;;
    esac
  fi
done
[ "$FALHOU" = 0 ] || exit 1
# Nega tudo que dá para negar e abre: tem que funcionar (ou pedir com educação), sem crash
for p in $PERIGOSAS; do adb shell pm revoke "$PACOTE" "android.permission.$p" >/dev/null 2>&1 || true; done
adb shell am force-stop "$PACOTE"
adb shell monkey -p "$PACOTE" -c android.intent.category.LAUNCHER 1 >/dev/null; sleep 4
adb shell pidof "$PACOTE" >/dev/null || { echo "❌ app quebrou com permissões negadas"; exit 1; }
adb logcat -d | grep -E "FATAL EXCEPTION" && { echo "❌ crash com permissões negadas"; exit 1; } || true
echo "✅ TESTE 8 passou: permissões sob controle e app vive com tudo negado"
