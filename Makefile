.PHONY: deploy help

# ─── Colour helpers ───────────────────────────────────────────────────────────
BOLD  := \033[1m
CYAN  := \033[1;36m
GREEN := \033[1;32m
YELLOW:= \033[1;33m
RED   := \033[1;31m
RESET := \033[0m

# ─── Customer / env / firebase-site matrix ────────────────────────────────────
#
#  customer          env file                             firebase site
#  ───────────────── ──────────────────────────────────── ──────────────────────────────────
#  bangkok           .env                                 rodzendai-form
#  bangkok           .env.staging                         rodzendai-form-staging
#  bangkok           .env.sandbox                         rodzendai-form-sandbox
#  samed             .env_samed                           rodzendai-form-samed
#  samed             .env.staging_samed                   rodzendai-form-samed-staging
#  samed             .env.sandbox_samed                   rodzendai-form-samed-sandbox
#  pattaya           .env_pattaya                         rodzendai-form-pattaya
#  pattaya           .env.sandbox_pattaya                 rodzendai-form-pattaya-sandbox
#  pattaya           .env.staging_pattaya                 rodzendai-form-pattaya-staging
#  tessaban_angsila  .env_tessaban_angsila                rodzendai-form-tessaban-angsila
#  tessaban_angsila  .env.staging_angsila                 rodzendai-form-tessaban-angsila-staging
#  tessaban_angsila  .env.sandbox_tessaban_angsila        rodzendai-form-tessaban-angsila-sandbox
#  tessaban_saensuk  .env_tessaban_saensuk                rodzendai-form-tessaban-saensuk
#  tessaban_saensuk  .env.staging_saensuk                 rodzendai-form-saensuk-staging
#  tessaban_saensuk  .env.sandbox_tessaban_saensuk        rodzendai-form-tessaban-saensuk-sandbox
#  kanchanaburi      .env_kanchanaburi                    rodzendai-form-kanchanaburi
#  kanchanaburi      .env.staging_kanchanaburi            rodzendai-form-kanchanaburi-staging
#  kanchanaburi      .env.sandbox_kanchanaburi            rodzendai-form-kanchanaburi-sandbox
#  pathumthani       .env_pathumthani                     rodzendai-form-pathumthani
#  pathumthani       .env.staging_pathumthani             rodzendai-form-pathumthani-staging
#  pathumthani       .env.sandbox_pathumthani             rodzendai-form-pathumthani-sandbox
#  tessaban_makhamkhu .env_tessaban_makhamkhu              rodzendai-form-tessaban-makhamkhu
#  tessaban_makhamkhu .env.staging_tessaban_makhamkhu      rodzendai-form-tessaban-makhamkhu-staging
#  tessaban_makhamkhu .env.sandbox_tessaban_makhamkhu      rodzendai-form-tessaban-makhamkhu-sandbox
#  tessaban_raikhing  .env_tessaban_raikhing               rodzendai-form-tessaban-raikhing
#  tessaban_raikhing  .env.staging_tessaban_raikhing       rodzendai-form-tessaban-raikhing-staging
#  tessaban_raikhing  .env.sandbox_tessaban_raikhing       rodzendai-form-tessaban-raikhing-sandbox
#  tessaban_songpeenong  .env_tessaban_songpeenong               rodzendai-form-tessaban-songpeenong
#  tessaban_songpeenong  .env.staging_tessaban_songpeenong       rodzendai-form-tessaban-songpeenong-staging
#  tessaban_songpeenong  .env.sandbox_tessaban_songpeenong       rodzendai-form-tessaban-songpeenong-sandbox
#  tessaban_sampran  .env_tessaban_sampran               rodzendai-form-tessaban-sampran
#  tessaban_sampran  .env.staging_tessaban_sampran       rodzendai-form-tessaban-sampran-staging
#  tessaban_sampran  .env.sandbox_tessaban_sampran       rodzendai-form-tessaban-sampran-sandbox
#  tessaban_nongtumlueng  .env_tessaban_nongtumlueng               rodzendai-form-tessaban-nongtumlueng
#  tessaban_nongtumlueng  .env.staging_tessaban_nongtumlueng       rodzendai-form-tessaban-nongtumlueng-staging
#  tessaban_nongtumlueng  .env.sandbox_tessaban_nongtumlueng       rodzendai-form-tessaban-nongtumlueng-sandbox
#  loghealth_bophloi    .env_loghealth_bophloi               rodzendai-form-loghealth-bophloi
#  loghealth_chongdan   .env_loghealth_chongdan              rodzendai-form-loghealth-chongdan
#  loghealth_lumrang    .env_loghealth_lumrang               rodzendai-form-loghealth-lumrang
#  loghealth_nongkum    .env_loghealth_nongkum               rodzendai-form-loghealth-nongkum

help:
	@echo ""
	@echo "$(BOLD)$(CYAN)rodzendai-form deploy$(RESET)"
	@echo ""
	@echo "  $(BOLD)make deploy$(RESET)   — interactive deploy wizard"
	@echo ""

deploy:
	@bash scripts/deploy_interactive.sh
