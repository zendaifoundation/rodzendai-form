#!/usr/bin/env bash
# Interactive deploy wizard: choose env → confirm → choose customer → build → deploy
set -euo pipefail

# ─── Colours ──────────────────────────────────────────────────────────────────
BOLD='\033[1m'
CYAN='\033[1;36m'
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
RED='\033[1;31m'
RESET='\033[0m'

header()  { echo -e "\n${BOLD}${CYAN}$*${RESET}"; }
success() { echo -e "${GREEN}✓ $*${RESET}"; }
warn()    { echo -e "${YELLOW}⚠ $*${RESET}"; }
error()   { echo -e "${RED}✗ $*${RESET}" >&2; exit 1; }
info()    { echo -e "  $*"; }

# ─── Generic menu picker ──────────────────────────────────────────────────────
# Usage: pick_option "Prompt" "opt1" "opt2" ...
# Sets PICKED to the chosen value.
pick_option() {
  local prompt="$1"; shift
  local options=("$@")
  local i

  echo -e "\n${BOLD}${prompt}${RESET}"
  for i in "${!options[@]}"; do
    printf "  ${CYAN}%2d)${RESET} %s\n" "$((i+1))" "${options[$i]}"
  done
  echo ""

  while true; do
    read -rp "  Enter number [1-${#options[@]}]: " choice
    if [[ "$choice" =~ ^[0-9]+$ ]] && (( choice >= 1 && choice <= ${#options[@]} )); then
      PICKED="${options[$((choice-1))]}"
      return 0
    fi
    warn "Invalid choice, try again."
  done
}

# ─── Step 1: choose environment ───────────────────────────────────────────────
header "Step 1 — Select environment"
pick_option "Which environment?" "production" "staging" "sandbox"
ENV_TIER="$PICKED"

# ─── Step 2: choose customer ──────────────────────────────────────────────────
ALL_CUSTOMERS=(
  "bangkok"
  "samed"
  "pattaya"
  "tessaban_angsila"
  "tessaban_saensuk"
  "kanchanaburi"
  "pathumthani"
  "tessaban_makhamkhu"
  "tessaban_raikhing"
  "tessaban_songpeenong"
  "tessaban_sampran"
  "tessaban_nongtumlueng"
  "loghealth_bophloi"
  "loghealth_chongdan"
  "loghealth_lumrang"
  "loghealth_nongkum"
)
ALL_LABEL="all (ทุก customer ทีละตัว)"

# เลือกได้หลายตัว: "13,14,15,16" / "13 14" / "13-16" / ผสมกัน "1,13-16"
pick_customers() {
  local options=("${ALL_CUSTOMERS[@]}" "$ALL_LABEL")
  local n=${#options[@]}
  local i input tokens tok a b k valid
  local -a picked_idx

  echo -e "\n${BOLD}Which customer? ${RESET}(เลือกหลายตัวได้ เช่น 13,14,15,16 หรือ 13-16)"
  for i in "${!options[@]}"; do
    printf "  ${CYAN}%2d)${RESET} %s\n" "$((i+1))" "${options[$i]}"
  done
  echo ""

  while true; do
    read -rp "  Enter number [1-${n}]: " input
    IFS=', ' read -ra tokens <<< "$input"
    picked_idx=()
    valid=1
    for tok in "${tokens[@]}"; do
      [[ -z "$tok" ]] && continue
      if [[ "$tok" =~ ^([0-9]+)-([0-9]+)$ ]]; then
        a=$((10#${BASH_REMATCH[1]})); b=$((10#${BASH_REMATCH[2]}))
      elif [[ "$tok" =~ ^[0-9]+$ ]]; then
        a=$((10#$tok)); b=$a
      else
        valid=0; break
      fi
      if (( a < 1 || b > n || a > b )); then valid=0; break; fi
      for ((k=a; k<=b; k++)); do picked_idx+=("$k"); done
    done
    if (( valid )) && (( ${#picked_idx[@]} > 0 )); then break; fi
    warn "Invalid choice, try again."
  done

  CUSTOMERS=()
  for k in "${picked_idx[@]}"; do
    if (( k == n )); then CUSTOMERS=("${ALL_CUSTOMERS[@]}"); return 0; fi
  done
  # ตัดตัวซ้ำ คงลำดับตามที่พิมพ์
  local seen=" " c
  for k in "${picked_idx[@]}"; do
    c="${options[$((k-1))]}"
    [[ "$seen" == *" $c "* ]] && continue
    seen+="$c "
    CUSTOMERS+=("$c")
  done
}

header "Step 2 — Select customer"
pick_customers

# ─── Step 2b: choose deploy channel (production only) ─────────────────────────
DEPLOY_CHANNEL=""
if [[ "$ENV_TIER" == "production" ]]; then
  header "Step 2b — Select deploy channel"
  pick_option "Which channel?" "live" "preview"
  if [[ "$PICKED" == "preview" ]]; then
    DEPLOY_CHANNEL="preview"
  fi
fi

# ─── Resolve env file and firebase site ───────────────────────────────────────
# Usage: resolve_target <env-tier> <customer>
# Sets ENV_FILE, SPLASH_CONFIG, FIREBASE_SITE
resolve_target() {
case "${1}:${2}" in
  # ── production ──────────────────────────────────────────────────────────────
  production:bangkok)
    ENV_FILE=".env"
    SPLASH_CONFIG="flutter_native_splash.yaml"
    FIREBASE_SITE="rodzendai-form"
    ;;
  production:samed)
    ENV_FILE=".env_samed"
    SPLASH_CONFIG="flutter_native_splash_samed.yaml"
    FIREBASE_SITE="rodzendai-form-samed"
    ;;
  production:pattaya)
    ENV_FILE=".env_pattaya"
    SPLASH_CONFIG="flutter_native_splash_pattaya.yaml"
    FIREBASE_SITE="rodzendai-form-pattaya"
    ;;
  production:tessaban_angsila)
    ENV_FILE=".env_tessaban_angsila"
    SPLASH_CONFIG="flutter_native_splash_tessaban_angsila.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-angsila"
    ;;
  production:tessaban_saensuk)
    ENV_FILE=".env_tessaban_saensuk"
    SPLASH_CONFIG="flutter_native_splash_tessaban_saensuk.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-saensuk"
    ;;
  production:kanchanaburi)
    ENV_FILE=".env_kanchanaburi"
    SPLASH_CONFIG="flutter_native_splash_kanchanaburi.yaml"
    FIREBASE_SITE="rodzendai-form-kanchanaburi"
    ;;
  production:pathumthani)
    ENV_FILE=".env_pathumthani"
    SPLASH_CONFIG="flutter_native_splash_pathumthani.yaml"
    FIREBASE_SITE="rodzendai-form-pathumthani"
    ;;
  production:tessaban_makhamkhu)
    ENV_FILE=".env_tessaban_makhamkhu"
    SPLASH_CONFIG="flutter_native_splash_tessaban_makhamkhu.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-makhamkhu"
    ;;
  production:tessaban_raikhing)
    ENV_FILE=".env_tessaban_raikhing"
    SPLASH_CONFIG="flutter_native_splash_tessaban_raikhing.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-raikhing"
    ;;
  production:tessaban_songpeenong)
    ENV_FILE=".env_tessaban_songpeenong"
    SPLASH_CONFIG="flutter_native_splash_tessaban_songpeenong.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-songpeenong"
    ;;
  production:tessaban_sampran)
    ENV_FILE=".env_tessaban_sampran"
    SPLASH_CONFIG="flutter_native_splash_tessaban_sampran.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-sampran"
    ;;
  production:tessaban_nongtumlueng)
    ENV_FILE=".env_tessaban_nongtumlueng"
    SPLASH_CONFIG="flutter_native_splash_tessaban_nongtumlueng.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-nongtumlueng"
    ;;
  production:loghealth_bophloi)
    ENV_FILE=".env_loghealth_bophloi"
    SPLASH_CONFIG="flutter_native_splash_loghealth_bophloi.yaml"
    FIREBASE_SITE="rodzendai-form-loghealth-bophloi"
    ;;
  production:loghealth_chongdan)
    ENV_FILE=".env_loghealth_chongdan"
    SPLASH_CONFIG="flutter_native_splash_loghealth_chongdan.yaml"
    FIREBASE_SITE="rodzendai-form-loghealth-chongdan"
    ;;
  production:loghealth_lumrang)
    ENV_FILE=".env_loghealth_lumrang"
    SPLASH_CONFIG="flutter_native_splash_loghealth_lumrang.yaml"
    FIREBASE_SITE="rodzendai-form-loghealth-lumrang"
    ;;
  production:loghealth_nongkum)
    ENV_FILE=".env_loghealth_nongkum"
    SPLASH_CONFIG="flutter_native_splash_loghealth_nongkum.yaml"
    FIREBASE_SITE="rodzendai-form-loghealth-nongkum"
    ;;
  # ── staging ─────────────────────────────────────────────────────────────────
  staging:bangkok)
    ENV_FILE=".env.staging"
    SPLASH_CONFIG="flutter_native_splash.yaml"
    FIREBASE_SITE="rodzendai-form-staging"
    ;;
  staging:samed)
    ENV_FILE=".env.staging_samed"
    SPLASH_CONFIG="flutter_native_splash_samed.yaml"
    FIREBASE_SITE="rodzendai-form-samed-staging"
    ;;
  staging:pattaya)
    ENV_FILE=".env.staging_pattaya"
    SPLASH_CONFIG="flutter_native_splash_pattaya.yaml"
    FIREBASE_SITE="rodzendai-form-pattaya-staging"
    ;;
  staging:tessaban_angsila)
    ENV_FILE=".env.staging_angsila"
    SPLASH_CONFIG="flutter_native_splash_tessaban_angsila.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-angsila-staging"
    ;;
  staging:tessaban_saensuk)
    ENV_FILE=".env.staging_saensuk"
    SPLASH_CONFIG="flutter_native_splash_tessaban_saensuk.yaml"
    FIREBASE_SITE="rodzendai-form-saensuk-staging"
    ;;
  staging:kanchanaburi)
    ENV_FILE=".env.staging_kanchanaburi"
    SPLASH_CONFIG="flutter_native_splash_kanchanaburi.yaml"
    FIREBASE_SITE="rodzendai-form-kanchanaburi-staging"
    ;;
  staging:pathumthani)
    ENV_FILE=".env.staging_pathumthani"
    SPLASH_CONFIG="flutter_native_splash_pathumthani.yaml"
    FIREBASE_SITE="rodzendai-form-pathumthani-staging"
    ;;
  staging:tessaban_makhamkhu)
    ENV_FILE=".env.staging_tessaban_makhamkhu"
    SPLASH_CONFIG="flutter_native_splash_tessaban_makhamkhu.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-makhamkhu-staging"
    ;;
  staging:tessaban_raikhing)
    ENV_FILE=".env.staging_tessaban_raikhing"
    SPLASH_CONFIG="flutter_native_splash_tessaban_raikhing.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-raikhing-staging"
    ;;
  staging:tessaban_songpeenong)
    ENV_FILE=".env.staging_tessaban_songpeenong"
    SPLASH_CONFIG="flutter_native_splash_tessaban_songpeenong.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-songpeenong-staging"
    ;;
  staging:tessaban_sampran)
    ENV_FILE=".env.staging_tessaban_sampran"
    SPLASH_CONFIG="flutter_native_splash_tessaban_sampran.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-sampran-staging"
    ;;
  staging:tessaban_nongtumlueng)
    ENV_FILE=".env.staging_tessaban_nongtumlueng"
    SPLASH_CONFIG="flutter_native_splash_tessaban_nongtumlueng.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-nongtumlueng-staging"
    ;;
  # ── sandbox ─────────────────────────────────────────────────────────────────
  sandbox:bangkok)
    ENV_FILE=".env.sandbox"
    SPLASH_CONFIG="flutter_native_splash.yaml"
    FIREBASE_SITE="rodzendai-form-sandbox"
    ;;
  sandbox:samed)
    ENV_FILE=".env.sandbox_samed"
    SPLASH_CONFIG="flutter_native_splash_samed.yaml"
    FIREBASE_SITE="rodzendai-form-samed-sandbox"
    ;;
  sandbox:pattaya)
    ENV_FILE=".env.sandbox_pattaya"
    SPLASH_CONFIG="flutter_native_splash_pattaya.yaml"
    FIREBASE_SITE="rodzendai-form-pattaya-sandbox"
    ;;
  sandbox:tessaban_angsila)
    ENV_FILE=".env.sandbox_tessaban_angsila"
    SPLASH_CONFIG="flutter_native_splash_tessaban_angsila.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-angsila-sandbox"
    ;;
  sandbox:tessaban_saensuk)
    ENV_FILE=".env.sandbox_tessaban_saensuk"
    SPLASH_CONFIG="flutter_native_splash_tessaban_saensuk.yaml"
    FIREBASE_SITE="rodzendai-form-saensuk-sandbox"
    ;;
  sandbox:kanchanaburi)
    ENV_FILE=".env.sandbox_kanchanaburi"
    SPLASH_CONFIG="flutter_native_splash_kanchanaburi.yaml"
    FIREBASE_SITE="rodzendai-form-kanchanaburi-sandbox"
    ;;
  sandbox:pathumthani)
    ENV_FILE=".env.sandbox_pathumthani"
    SPLASH_CONFIG="flutter_native_splash_pathumthani.yaml"
    FIREBASE_SITE="rodzendai-form-pathumthani-sandbox"
    ;;
  sandbox:tessaban_makhamkhu)
    ENV_FILE=".env.sandbox_tessaban_makhamkhu"
    SPLASH_CONFIG="flutter_native_splash_tessaban_makhamkhu.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-makhamkhu-sandbox"
    ;;
  sandbox:tessaban_raikhing)
    ENV_FILE=".env.sandbox_tessaban_raikhing"
    SPLASH_CONFIG="flutter_native_splash_tessaban_raikhing.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-raikhing-sandbox"
    ;;
  sandbox:tessaban_songpeenong)
    ENV_FILE=".env.sandbox_tessaban_songpeenong"
    SPLASH_CONFIG="flutter_native_splash_tessaban_songpeenong.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-songpeenong-sandbox"
    ;;
  sandbox:tessaban_sampran)
    ENV_FILE=".env.sandbox_tessaban_sampran"
    SPLASH_CONFIG="flutter_native_splash_tessaban_sampran.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-sampran-sandbox"
    ;;
  sandbox:tessaban_nongtumlueng)
    ENV_FILE=".env.sandbox_tessaban_nongtumlueng"
    SPLASH_CONFIG="flutter_native_splash_tessaban_nongtumlueng.yaml"
    FIREBASE_SITE="rodzendai-form-tessaban-nongtumlueng-sandbox"
    ;;
  *)
    error "Unhandled combination: ${ENV_TIER}:${CUSTOMER}"
    ;;
esac
}

# LIFF_ID ว่าง/placeholder → LiffService เข้า mock mode (ข้าม LINE login)
# อนุญาตให้ deploy ได้ (เช่น LINE OA ยังไม่พร้อม ให้แอดมินเข้าผ่าน web-admin ?token=...)
# แต่เตือนชัด ๆ เพราะคนที่เปิด URL ตรง ๆ จะเข้าเป็น mock user (LIFF_DEV_USER)
liff_missing() {
  local value
  value=$(grep -E '^LIFF_ID=' "$1" | head -1 | cut -d'=' -f2- | sed 's/[[:space:]]*#.*$//' | tr -d '[:space:]')
  [[ -z "$value" || "$value" == "YOUR_LIFF_ID_HERE" ]]
}

# ─── Validate every target before building anything ──────────────────────────
LIFF_MISSING_LIST=()
for c in "${CUSTOMERS[@]}"; do
  resolve_target "$ENV_TIER" "$c"
  [ -f "$ENV_FILE" ]               || error "[$c] Env file not found: $ENV_FILE"
  [ -f "$SPLASH_CONFIG" ]          || error "[$c] Splash config not found: $SPLASH_CONFIG"
  [ -f "web/og/og-${c}.png" ]      || error "[$c] OG image not found: web/og/og-${c}.png"
  if liff_missing "$ENV_FILE"; then LIFF_MISSING_LIST+=("$c"); fi
done

# ─── Step 3: confirm ──────────────────────────────────────────────────────────
header "Step 3 — Confirm deploy"
echo ""
printf "  %-18s ${BOLD}%s${RESET}\n" "Environment:" "$ENV_TIER"
if [[ -n "$DEPLOY_CHANNEL" ]]; then
  printf "  %-18s ${BOLD}%s${RESET}\n" "Channel:" "$DEPLOY_CHANNEL"
fi
if [[ "$DEPLOY_CHANNEL" == "preview" ]]; then
  printf "  %-18s ${BOLD}%s${RESET}\n" "LIFF override:" "2007700198-vhYX2Xrj"
  printf "  %-18s ${BOLD}%s${RESET}\n" "Test UI mode:"  "enabled"
fi
echo ""
printf "  ${BOLD}%-24s %-42s %s${RESET}\n" "Customer" "Env file" "Firebase site"
for c in "${CUSTOMERS[@]}"; do
  resolve_target "$ENV_TIER" "$c"
  printf "  %-24s %-42s %s\n" "$c" "$ENV_FILE" "$FIREBASE_SITE"
done
echo ""
if [[ "$DEPLOY_CHANNEL" != "preview" && ${#LIFF_MISSING_LIST[@]} -gt 0 ]]; then
  warn "ไม่มี LIFF_ID → mock mode (ไม่มี LINE login, ใครเปิด URL ตรง ๆ จะเข้าเป็น 'LIFF_DEV_USER'):"
  for c in "${LIFF_MISSING_LIST[@]}"; do info "  - $c"; done
  echo ""
fi
if (( ${#CUSTOMERS[@]} > 1 )); then
  warn "จะ build + deploy ${#CUSTOMERS[@]} customer ต่อกันทีละตัว (ใช้เวลานาน) — ถ้าตัวไหนพังจะหยุดทันที"
  echo ""
fi

read -rp "  Proceed? [y/N] " confirm
case "$confirm" in
  [yY]|[yY][eE][sS]) ;;
  *) warn "Aborted."; exit 0 ;;
esac

# ─── Build & Deploy ───────────────────────────────────────────────────────────
header "Building & deploying…"
echo ""

read -rp "  Bump build number in pubspec.yaml? [y/N] " bump_confirm
case "$bump_confirm" in
  [yY]|[yY][eE][sS])
    CURRENT_VERSION=$(grep '^version:' pubspec.yaml | sed 's/version: //')
    VERSION_NAME=$(echo "$CURRENT_VERSION" | cut -d'+' -f1)
    BUILD_NUM=$(echo "$CURRENT_VERSION" | cut -d'+' -f2)
    NEW_BUILD_NUM=$((BUILD_NUM + 1))
    NEW_VERSION="${VERSION_NAME}+${NEW_BUILD_NUM}"
    sed -i '' "s/^version: .*/version: ${NEW_VERSION}/" pubspec.yaml
    success "Version: ${CURRENT_VERSION} → ${NEW_VERSION}"
    ;;
  *)
    info "→ Skipping version bump, using current pubspec.yaml version"
    ;;
esac

# Preview channel uses a dedicated LIFF endpoint (different hosting URL),
# so override LIFF_ID at build time without touching the .env files.
PREVIEW_LIFF_ID="2007700198-vhYX2Xrj"
EXTRA_DEFINES=()
if [[ "$DEPLOY_CHANNEL" == "preview" ]]; then
  EXTRA_DEFINES+=(--dart-define=LIFF_ID="$PREVIEW_LIFF_ID")
  EXTRA_DEFINES+=(--dart-define=TEST_UI_MODE=true)
  info "→ Preview channel: overriding LIFF_ID=${PREVIEW_LIFF_ID}"
  info "→ Preview channel: enabling TEST_UI_MODE=true (test UI without LINE auth)"
fi

# ทุก customer ใช้ web/ และ build/web ร่วมกัน → ต้องทำทีละตัว ห้ามรันขนาน
DONE=()
CURRENT=""
on_exit() {
  local code=$?
  if (( ${#CUSTOMERS[@]} > 1 )); then
    echo ""
    header "Summary"
    for c in "${DONE[@]+"${DONE[@]}"}"; do success "$c"; done
    if (( code != 0 )) && [[ -n "$CURRENT" ]]; then
      echo -e "${RED}✗ ${CURRENT} — ล้มเหลว (ตัวที่เหลือยังไม่ได้ deploy)${RESET}"
    fi
  fi
}
trap on_exit EXIT

deploy_one() {
  local customer="$1"
  resolve_target "$ENV_TIER" "$customer"
  local og_image_file="og/og-${customer}.png"

  info "→ Generating splash from ${SPLASH_CONFIG}"
  dart run flutter_native_splash:create --path="$SPLASH_CONFIG"

  info "→ flutter clean"
  fvm flutter clean

  info "→ Building web with ${ENV_FILE}"
  fvm flutter build web --release --dart-define-from-file="$ENV_FILE" "${EXTRA_DEFINES[@]+"${EXTRA_DEFINES[@]}"}"

  info "→ Stamping build id (auto update สำหรับผู้ใช้ที่ไม่ล้างแคช)"
  bash scripts/stamp_build.sh build/web

  info "→ Injecting OG meta tags for LINE link preview (${og_image_file})"
  # Preview channel URLs include a random hash suffix only known after deploy
  # (e.g. https://site--preview-xxxxx.web.app), so og:url/og:image fall back to
  # the main site URL for preview builds — the logo/site name still resolve correctly.
  local og_url="https://${FIREBASE_SITE}.web.app/"
  local og_image_url="https://${FIREBASE_SITE}.web.app/${og_image_file}"
  sed -i '' \
    -e "s|__OG_URL__|${og_url}|g" \
    -e "s|__OG_IMAGE__|${og_image_url}|g" \
    build/web/index.html
  success "OG image: ${og_image_url}"

  info "→ Deploying to Firebase hosting: ${FIREBASE_SITE}"
  if [[ -n "$DEPLOY_CHANNEL" ]]; then
    firebase hosting:channel:deploy "$DEPLOY_CHANNEL" --only "${FIREBASE_SITE}"
  else
    firebase deploy --only "hosting:${FIREBASE_SITE}"
  fi

  echo ""
  if [[ -n "$DEPLOY_CHANNEL" ]]; then
    success "Deploy complete → https://${FIREBASE_SITE}--${DEPLOY_CHANNEL}-*.web.app"
  else
    success "Deploy complete → https://${FIREBASE_SITE}.web.app"
  fi
}

TOTAL=${#CUSTOMERS[@]}
i=0
for c in "${CUSTOMERS[@]}"; do
  i=$((i + 1))
  CURRENT="$c"
  header "[$i/$TOTAL] $c"
  deploy_one "$c"
  DONE+=("$c")
done
CURRENT=""
