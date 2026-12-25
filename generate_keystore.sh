#!/usr/bin/env bash
set -euo pipefail

echo "=============================================="
echo "  مولد مفتاح التوقيع (Keystore) لتطبيق حساب العدادات"
echo "=============================================="

# Install openjdk-17 in Termux if keytool is missing
if ! command -v keytool >/dev/null 2>&1; then
  if command -v pkg >/dev/null 2>&1; then
    echo "جاري تثبيت openjdk-17 داخل Termux..."
    pkg update -y && pkg install -y openjdk-17
  else
    echo "خطأ: الأمر keytool غير موجود. ثبّت Java JDK 17 أولاً."
    exit 1
  fi
fi

KEY_DIR="$HOME/keys"
mkdir -p "$KEY_DIR"
chmod 700 "$KEY_DIR"

KS_PATH="$KEY_DIR/count-counters-release.jks"
B64_PATH="$KEY_DIR/keystore_base64.txt"

if [ -f "$KS_PATH" ]; then
  echo "تحذير: يوجد ملف مفتاح مسبق في: $KS_PATH"
  read -r -p "هل تريد استبداله بملف جديد؟ (y/N): " OVERWRITE
  if [[ ! "${OVERWRITE:-}" =~ ^[Yy]$ ]]; then
    echo "تم الإلغاء لحماية مفتاحك الحالي."
    exit 0
  fi
  rm -f "$KS_PATH"
fi

read -r -p "اسم المفتاح Alias [الافتراضي: count_counters_key]: " KEY_ALIAS
KEY_ALIAS="${KEY_ALIAS:-count_counters_key}"

while true; do
  read -r -s -p "كلمة مرور Keystore (6 أحرف على الأقل): " KS_PASS
  echo ""
  if [ "${#KS_PASS}" -ge 6 ]; then
    break
  fi
  echo "كلمة المرور قصيرة جداً، يجب أن تكون 6 أحرف أو أكثر."
done

read -r -s -p "أعد إدخال كلمة مرور Keystore للتأكيد: " KS_PASS_CONFIRM
echo ""
if [ "$KS_PASS" != "$KS_PASS_CONFIRM" ]; then
  echo "خطأ: كلمتا المرور غير متطابقتين."
  exit 1
fi

read -r -p "الاسم الكامل / المالك [الافتراضي: Ebrahim Nooh]: " OWNER_NAME
OWNER_NAME="${OWNER_NAME:-Ebrahim Nooh}"

read -r -p "رمز الدولة (حرفان) [الافتراضي: YE]: " COUNTRY_CODE
COUNTRY_CODE="${COUNTRY_CODE:-YE}"

export KS_PASS
keytool -genkeypair -v   -keystore "$KS_PATH"   -keyalg RSA   -keysize 2048   -validity 10000   -alias "$KEY_ALIAS"   -storepass:env KS_PASS   -keypass:env KS_PASS   -dname "CN=${OWNER_NAME}, OU=Mobile, O=CountCounters, C=${COUNTRY_CODE}"
unset KS_PASS

chmod 600 "$KS_PATH"

if command -v base64 >/dev/null 2>&1; then
  base64 "$KS_PATH" | tr -d '\n\r' > "$B64_PATH"
elif command -v python3 >/dev/null 2>&1; then
  python3 -c "import base64, pathlib; print(base64.b64encode(pathlib.Path('$KS_PATH').read_bytes()).decode(), end='')" > "$B64_PATH"
else
  echo "خطأ: لم يُعثر على base64 أو python3 لتحويل الملف."
  exit 1
fi
chmod 600 "$B64_PATH"

echo ""
echo "=============================================="
echo "تم إنشاء مفتاح التوقيع بنجاح (خارج مجلد المستودع لحمايته):"
echo "  ملف المفتاح:   $KS_PATH"
echo "  ملف Base64:    $B64_PATH"
echo "=============================================="
echo "أضف هذه الأسرار في GitHub:"
echo "  Settings -> Secrets and variables -> Actions -> New repository secret"
echo ""
echo "  1) ANDROID_KEYSTORE_BASE64  = محتوى الملف $B64_PATH"
echo "  2) KEYSTORE_PASSWORD        = كلمة المرور التي أدخلتها"
echo "  3) KEY_ALIAS                = $KEY_ALIAS"
echo "  4) KEY_PASSWORD             = نفس كلمة المرور"
echo ""
echo "لنسخ محتوى Base64 في Termux (إن كان termux-api مثبتاً):"
echo "  cat $B64_PATH | termux-clipboard-set"
echo "أو لعرضه ونسخه يدوياً:"
echo "  cat $B64_PATH"
echo ""
echo "تنبيه مهم: احتفظ بنسخة احتياطية آمنة من $KS_PATH وكلمة المرور!"
