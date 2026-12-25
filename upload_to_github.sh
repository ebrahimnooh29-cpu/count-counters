#!/usr/bin/env bash
set -euo pipefail

REPO_URL="https://github.com/ebrahimnooh29-cpu/count-counters.git"

echo "=============================================="
echo "  رفع المشروع عبر Termux إلى GitHub"
echo "  المستودع: $REPO_URL"
echo "=============================================="

if ! command -v git >/dev/null 2>&1; then
  if command -v pkg >/dev/null 2>&1; then
    pkg update -y && pkg install -y git
  else
    echo "خطأ: git غير مثبت."
    exit 1
  fi
fi

git config --global --add safe.directory "$(pwd)"

if [ ! -d ".git" ]; then
  git init -b main || { git init && git checkout -b main; }
else
  git branch -M main || true
fi

if [ -z "$(git config user.name || true)" ]; then
  git config user.name "ebrahimnooh29-cpu"
fi
if [ -z "$(git config user.email || true)" ]; then
  read -r -p "أدخل بريد حساب GitHub الخاص بك: " GH_EMAIL
  git config user.email "${GH_EMAIL:-ebrahimnooh29-cpu@users.noreply.github.com}"
fi

if git remote get-url origin >/dev/null 2>&1; then
  git remote set-url origin "$REPO_URL"
else
  git remote add origin "$REPO_URL"
fi

git add .
git status --short

if git diff --cached --quiet; then
  echo "لا توجد تغييرات جديدة للحفظ."
else
  git commit -m "Initial release: count-counters Flutter app with monthly & yearly reports and rollover"
fi

echo ""
echo "عند طلب اسم المستخدم: ebrahimnooh29-cpu"
echo "عند طلب كلمة المرور: الصق GitHub Personal Access Token (بصلاحية repo + workflow)"
git push -u origin main
