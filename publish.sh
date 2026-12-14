#!/usr/bin/env bash
# Використання: bash publish.sh https://github.com/ЛОГІН/gorodky.git
set -e
cd "$(dirname "$0")"
[ -n "$1" ] || { echo "Вкажіть адресу репозиторію"; exit 1; }
[ -d .git ] || git init
git config user.name >/dev/null || git config user.name "Gorodky"
git config user.email >/dev/null || git config user.email "gorodky@users.noreply.github.com"
git add -A
git diff --cached --quiet || git commit -m "Городки"
git branch -M main
git remote remove origin 2>/dev/null || true
git remote add origin "$1"
git push -u origin main
echo "Готово! Відкрийте вкладку Actions у репозиторії."
