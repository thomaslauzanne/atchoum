#!/bin/zsh
# Capture portfolio screenshots of Atchoum on the booted simulator.
# Usage: scripts/screenshots.sh   (build first with ./run.sh)
set -euo pipefail
cd "$(dirname "$0")/.."
OUT=Portfolio
mkdir -p "$OUT"
BUNDLE=com.thomas.atchoum

shot() {  # shot <name> <launch arguments…>
  local name=$1; shift
  xcrun simctl launch --terminate-running-process booted $BUNDLE "$@" >/dev/null
  sleep 4
  xcrun simctl io booted screenshot --type=png "$OUT/$name.png" >/dev/null 2>&1
  echo "✓ $OUT/$name.png"
}

shot 01-onboarding      -demoOnboarding YES -AppleLanguages "(fr)"
shot 02-aujourdhui      -demoCity paris -demoSeason spring -demoAllergens birch,grass -demoTab today -demoOnboarding NO -AppleLanguages "(fr)"
shot 03-marseille       -demoCity marseille -demoSeason lateWinter -demoAllergens cypress,olive -demoTab today -demoOnboarding NO -AppleLanguages "(fr)"
shot 04-lyon-ambroisie  -demoCity lyon -demoSeason lateSummer -demoAllergens ragweed,mugwort -demoTab today -demoOnboarding NO -AppleLanguages "(fr)"
shot 05-journal         -demoCity paris -demoSeason spring -demoAllergens birch,grass -demoTab journal -demoOnboarding NO -AppleLanguages "(fr)"
shot 06-reglages        -demoOnboarding NO -demoTab settings -AppleLanguages "(fr)"
shot 07-today-english   -demoCity paris -demoSeason spring -demoAllergens birch,grass -demoOnboarding NO -demoTab today -AppleLanguages "(en)" -AppleLocale en_US
shot 08-saisie          -demoCity paris -demoSeason spring -demoAllergens birch,grass -demoOnboarding NO -demoLogSymptoms YES -AppleLanguages "(fr)"
shot 09-donnees-reelles -demoCity paris -demoSource openMeteo -demoAllergens birch,grass,ragweed -demoOnboarding NO -demoTab today -AppleLanguages "(fr)"

# Demo arguments are never saved: relaunch normally with the user's own settings.
xcrun simctl launch --terminate-running-process booted $BUNDLE >/dev/null
