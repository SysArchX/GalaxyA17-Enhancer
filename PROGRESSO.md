# Progresso — GalaxyA17-Enhancer v2.0 (refactor com correções obrigatórias)

Data: 2026-12-25
Escopo: refatoração integral do repositório **GalaxyA17-Enhancer** para Galaxy A17 (SM-A175F), One UI 8.5, Temp Root (DFRoot).

---

## 1. Arquivos entregues

| Arquivo | Descrição |
|---|---|
| `module.prop` | Metadados v2.0 |
| `post-fs-data.sh` | Motor POSIX sh idempotente (bind mounts, resetprop, ZRAM, XML flags, fail-safe) |
| `start_webui.sh` | Micro-servidor HTTP (127.0.0.1:8080) com endpoint `__ksu_exec` |
| `webroot/index.html` | WebUI dark mode (bateria, presets, spoofer, ZRAM, 38 toggles, barra de ação) |
| `scripts/generate_dual_speaker.sh` | Patch de áudio estéreo calibrado (60-65% do ganho) |
| `README.md` | Documentação completa |
| `PROGRESSO.md` | Este arquivo |

---

## 2. Checklist das regras obrigatórias — TODOS OK

### 2.1 Systemless estrito via bind + SELinux
- [x] Bind idempotente (checagem em `/proc/mounts`)
- [x] `chmod 0644` no patch antes do bind
- [x] `chcon --reference="<alvo>" "<patch>"` preservando contexto SELinux

### 2.2 Flags SEC_FLOATING_FEATURE_* via XML (não setprop)
- [x] Detecção de `/system/etc/floating_feature.xml` ou `/vendor/etc/floating_feature.xml`
- [x] Cópia para `/sdcard/A17_Enhancer/patches/floating_feature.xml`
- [x] Injeção/substituição dinâmica de todas as tags `<SEC_FLOATING_FEATURE_...>VALOR</SEC_FLOATING_FEATURE_...>` do `config.env`
- [x] Validação fail-safe da tag `</SecFloatingFeatureSet>` (abortar sem montar em caso de erro)
- [x] Bind do patch sobre o arquivo original

### 2.3 Spoofer nativo via resetprop (sem LSPosed, Play Integrity preservado)
- [x] `resetprop` (não `setprop`) para `ro.product.model`, `ro.product.vendor.model`, `ro.product.odm.model`, `ro.product.system.model` (códigos comerciais: SM-A175F, SM-S948B, SM-S946B, SM-S941B, SM-S938B, SM-S928B)
- [x] `ro.product.device` / `ro.product.vendor.device` = codinomes (a175f, e3q, e2q, e1q, pa3q, e3s)
- [x] `ro.product.vendor.marketname` = nomes comerciais (Galaxy A17, Galaxy S26 Ultra, Galaxy S26+, Galaxy S26, Galaxy S25 Ultra, Galaxy S24 Ultra)
- [x] `ro.build.fingerprint` e propriedades de verified boot intocadas

### 2.4 Densidade
- [x] `wm density 420` / `wm density 390` (nunca `420dpi`)
- [x] `wm density reset` para `Padrão`

### 2.5 ZRAM real
- [x] Sequência real sobre `/sys/block/zram0`: swapoff → reset → comp_algorithm=zstd → disksize → mkswap → swapon -p 32758
- [x] Tamanhos: 0 (Stock), 2048, 4096, 6144, 8192 MB

### 2.6 Dual speaker (MT6789)
- [x] Busca de mixers reais (`*mixer*`, `*audio_device*`, `*audio_param*`)
- [x] Backup em `/sdcard/A17_Enhancer/backup_audio/`
- [x] Detecção de `Receiver`, `Handset`, `HPL`, `Ear_Gain`
- [x] Ganho limitado a 60%-65% do máximo (implementado como 65%)
- [x] Gravação do caminho real do mixer em `/sdcard/A17_Enhancer/patches/audio_target.path`

### 2.7 Auto-criação de patches
- [x] `hosts` criado a partir de `/system/etc/hosts` + bloqueio de telemetria (se ausente)
- [x] `visual_bind` modelo comentado criado (se ausente)
- [x] Bind do audio em `audio_target.path`; bind do hosts em `/system/etc/hosts`

---

## 3. Toggles (38 no total)

- 24 toggles originais ([1]..[97]) com chaves corrigidas para XML real (ex.: `[16,17]` usa `SEC_FLOATING_FEATURE_COMMON_SUPPORT_DEX_WIRELESS`; `[31,33]` usa `SEC_FLOATING_FEATURE_GENAI_SUPPORT_SHADOW_ERASER` e versão `1.9,3`; `[61,62]` usa `SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE` e `SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS`).
- 14 toggles extras descobertos ([98]..[111]): MULTIWINDOW_TRAY, DYN_RESOLUTION_CONTROL, ULTRA_POWER_SAVING=FALSE, COMMON_CONFIG_EDGE, FRAMEWORK_CONFIG_AOD_ITEM, FLASH_NOTIFICATION, DEFAULT_ON_DOLBY_IN_GAME, WLAN_SUPPORT_SECURE_WIFI, GRAPHICS_SUPPORT_TOUCH_FAST_RESPONSE, GRAPHICS_SUPPORT_3D_SURFACE_TRANSITION_FLAG, GENAI_SUPPORT_REFLECTION_ERASER, SAIV_SUPPORT_AI_REVITAL, COMMON_CONFIG_DEX_MODE, COMMON_SUPPORT_DEX_WIRELESS.

---

## 4. Verificações

| Verificação | Resultado |
|---|---|
| `sh -n post-fs-data.sh` | OK |
| `sh -n scripts/generate_dual_speaker.sh` | OK |
| `sh -n start_webui.sh` | OK |
| `node --check` no JS da WebUI | OK |
| Smoke test: 38 toggles renderizam | OK |
| Smoke test: bateria (123 ciclos, 90% saúde) | OK |
| Smoke test: preset Gamer gera `ZRAM_SIZE_MB=6144`, `vm.swappiness=60`, ramplus off | OK |
