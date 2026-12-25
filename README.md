# GalaxyA17-Enhancer v2.0

Módulo systemless **Galaxy A17 Enhancer v2.0** para o **Samsung Galaxy A17 4G (`SM-A175F`)**, rodando **One UI 8.5 (Android 16)**, com **Temp Root (DFRoot)** e **Soft Reboot** `setprop ctl.restart zygote`.

Hardware alvo: MediaTek Helio G99 (MT6789), GPU Mali-G57 MC2 (2 cores), 8GB RAM LPDDR4X, tela 6.7" FHD+ AMOLED (1080x2340, 90Hz).

> **Atenção:** o aparelho tem bootloader bloqueado com Temp Root (DFRoot). Todas as alterações em `/system` e `/vendor` são feitas **exclusivamente via `mount --bind` idempotente** — as partições reais nunca são modificadas.

---

## 1. Estrutura de arquivos

```
GalaxyA17-Enhancer/
├── module.prop                      # Metadados v2.0
├── post-fs-data.sh                 # Motor POSIX sh (bind mounts, resetprop, ZRAM, XML flags)
├── start_webui.sh                  # Micro-servidor HTTP local (127.0.0.1:8080) - fallback
├── webroot/
│   └── index.html                  # WebUI (bateria, presets, spoofer, ZRAM, toggles)
├── scripts/
│   └── generate_dual_speaker.sh    # Gera patch de áudio estéreo (MT6789)
└── README.md
PROGRESSO.md                        # Checklist de progresso
```

Runtime (`/sdcard/A17_Enhancer/`):

```
/sdcard/A17_Enhancer/
├── config.env
├── patches/
│   ├── floating_feature.xml       # cópia do floating_feature.xml com flags injetadas
│   ├── audio_dual_speaker.xml
│   ├── audio_target.path          # caminho real do mixer detectado
│   ├── hosts                      # /etc/hosts modificado (auto-criado se ausente)
│   └── visual_bind                # manifest de bind mounts (auto-criado se ausente)
└── backup_audio/                   # backups dos mixers originais
```

---

## 2. Regras técnicas obrigatórias (todas implementadas)

1. **Systemless estrito via `mount --bind`** — nenhuma escrita em `/system` ou `/vendor`.
   Todo bind é idempotente (checagem em `/proc/mounts`), aplica `chmod 0644` no patch e preserva o contexto SELinux via `chcon --reference="<alvo>" "<patch>"`.
2. **Flags `SEC_FLOATING_FEATURE_*` são aplicadas via XML** (não via `setprop`).
   O `post-fs-data.sh` localiza `/system/etc/floating_feature.xml` ou `/vendor/etc/floating_feature.xml`, copia para `/sdcard/A17_Enhancer/patches/floating_feature.xml`, injeta/substitui dinamicamente todas as tags `<SEC_FLOATING_FEATURE_...>VALOR</SEC_FLOATING_FEATURE_...>` presentes no `config.env`, valida a tag de fechamento `</SecFloatingFeatureSet>` (fail-safe: aborta e mantém o stock em caso de erro) e bind monta o patch sobre o arquivo original.
3. **Spoofer nativo via `resetprop`** (não `setprop`). Grava códigos comerciais em `ro.product.model`/`ro.product.vendor.model`/`ro.product.odm.model`/`ro.product.system.model`, codinomes em `ro.product.device`/`ro.product.vendor.device` e nomes comerciais em `ro.product.vendor.marketname`. `ro.build.fingerprint` **nunca** é alterado (Play Integrity preservado).

   | Opção | modelo | device | marketname |
   |---|---|---|---|
   | Desativado (A175F) | SM-A175F | a175f | Galaxy A17 |
   | Galaxy S26 Ultra (SM-S948B) | SM-S948B | e3q | Galaxy S26 Ultra |
   | Galaxy S26+ (SM-S946B) | SM-S946B | e2q | Galaxy S26+ |
   | Galaxy S26 (SM-S941B) | SM-S941B | e1q | Galaxy S26 |
   | Galaxy S25 Ultra (SM-S938B) | SM-S938B | pa3q | Galaxy S25 Ultra |
   | Galaxy S24 Ultra (SM-S928B) | SM-S928B | e3s | Galaxy S24 Ultra |

4. **Densidade**: `wm density 420` ou `wm density 390` (nunca `420dpi`); `wm density reset` para `Padrão`.
5. **ZRAM Inteligente**: sequência real do kernel sobre `/sys/block/zram0`:
   `swapoff /dev/block/zram0` → `echo 1 > /sys/block/zram0/reset` → `echo zstd > /sys/block/zram0/comp_algorithm` → `echo $((ZRAM_SIZE_MB * 1048576)) > /sys/block/zram0/disksize` → `mkswap /dev/block/zram0` → `swapon /dev/block/zram0 -p 32758`.
6. **Dual speaker (MT6789)**: ganho limitado a 60%-65% do máximo (-6dB a -8dB); o caminho real do mixer é gravado em `/sdcard/A17_Enhancer/patches/audio_target.path` para o bind correto.
7. **Auto-criação de patches**: se `hosts` ou `visual_bind` não existirem quando ativados, são criados automaticamente (hosts copia `/system/etc/hosts` e adiciona bloqueio de telemetria; `visual_bind` recebe um modelo comentado).

---

## 3. `config.env`

Formato: `KEY=VALUE` (aspas opcionais).

Variáveis:

| Variável | Descrição |
|---|---|
| `MODEL` | `Desativado (A175F)`, `Galaxy S26 Ultra (SM-S948B)`, `Galaxy S26+ (SM-S946B)`, `Galaxy S26 (SM-S941B)`, `Galaxy S25 Ultra (SM-S938B)`, `Galaxy S24 Ultra (SM-S928B)` |
| `DPI` | `Padrão`, `420 DPI (Flagship)`, `390 DPI (Compacto)` |
| `ZRAM_SIZE_MB` | 0 (Stock) ou 2048/4096/6144/8192 |
| `ZRAM_ALGO` | sempre `zstd` |
| `SEC_FLOATING_FEATURE_*` | flags injetadas no `floating_feature.xml` (ex.: `..._ANIMATION_TYPE=HighEnd`) |
| `persist.sys.ramplus.enable` | `false` desativa RAM Plus |
| `vm.swappiness` | padrão 60 |
| demais (`ADAPT_SOUND`, `QRCODE_SHARE`, `SMART_VIEW_PRIVACY`, `ro.surface_flinger.*`, etc.) | aplicadas via `setprop` |

---

## 4. Toggles (WebUI) — principais e extras descobertos

Os toggles [1]..[97] seguem a especificação; os extras [98]..[111] são flags reais encontradas na pesquisa (GitHub: `rushiranpise/samsung-csc-and-floating-features`, `el0xren`/`ravindu` tweaks):

| Nº | Tag / chave | Valor |
|---|---|---|
| [1, 2] | `SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE`, `SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_ANIMATION_TYPE` | `HighEnd` |
| [3] | `SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_WALLPAPER_PARALLAX` | `TRUE` |
| [12] | `SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_NAVIGATION_BAR_THEME` | `SupportNaviBarTheme` |
| [13] | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_WIRELESS_CHARGING_ANIMATION` | `TRUE` |
| [14] | `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR` | `TRUE` |
| [16, 17] | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_KNOX_DESKTOP`, `SEC_FLOATING_FEATURE_COMMON_SUPPORT_DEX_WIRELESS` | `TRUE` |
| [18, 19, 20] | `SEC_FLOATING_FEATURE_FRAMEWORK_SUPPORT_MULTI_WINDOW_FREEFORM`, `SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_TASKBAR` | `TRUE` |
| [23, 24] | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_SAMSUNG_FLOW`, `SEC_FLOATING_FEATURE_COMMON_SUPPORT_SECURE_FOLDER` | `TRUE` |
| [25] | `SEC_FLOATING_FEATURE_SCREENRECORDER_CONFIG_FPS` | `60` |
| [31, 33] | `SEC_FLOATING_FEATURE_SAIV_CONFIG_AI_REVITAL_VERSION`, `SEC_FLOATING_FEATURE_GENAI_SUPPORT_SHADOW_ERASER` | `1.9,3`, `TRUE` |
| [41] | `AUDIO_DUAL_SPEAKER` | `TRUE` |
| [42, 43, 44, 45] | `ADAPT_SOUND`, `UHQ_UPSCALER`, `MULTI_SOUND`, `VOICE_FOCUS` | `TRUE` |
| [48, 49] | `QRCODE_SHARE`, `INTELLIGENT_WIFI` | `TRUE` |
| [59, 60] | `ro.surface_flinger.has_HDR_display`, `ro.surface_flinger.has_wide_color_display` | `true` |
| [61, 62] | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE`, `SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS` | `TRUE` |
| [64] | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_BATTERY_HEALTH` | `TRUE` |
| [65] | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_PASS_THROUGH` | `TRUE` |
| [66, 67] | `SEC_FLOATING_FEATURE_GAME_SUPPORT_PERF_Z` | `TRUE` |
| [68, 69, 70] | `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_VULKAN_SKIAVK`, `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_HW_COMPOSITION`, `SEC_FLOATING_FEATURE_GRAPHICS_DISABLE_LOGS` | `TRUE` |
| [72, 73, 74] | `persist.sys.ramplus.enable`, `vm.swappiness`, `persist.sys.touch_latency` | `false`, `60`, `TRUE` |
| [84] | `SMART_VIEW_PRIVACY` | `TRUE` |
| [88] | `HOSTS_BLOCKER` | `TRUE` |
| [93, 94, 95] | `S26_IDENTITY` | `TRUE` |
| [96, 97] | `SEC_FLOATING_FEATURE_HEALTH_SUPPORT_ADVANCED`, `DARK_MODE_SCHEDULE` | `TRUE` |
| [98] | `SEC_FLOATING_FEATURE_COMMON_CONFIG_MULTIWINDOW_TRAY` | `TRUE` |
| [99] | `SEC_FLOATING_FEATURE_COMMON_CONFIG_DYN_RESOLUTION_CONTROL` | `WQHD,FHD,HD` |
| [100] | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_ULTRA_POWER_SAVING` | `FALSE` (preset Gamer) |
| [101] | `SEC_FLOATING_FEATURE_COMMON_CONFIG_EDGE` | `people,task,circle,panel,-edgefeeds,edgelighting_v2,debug,cornerR:6.2,search,phonecolor,dot_bottom` |
| [102] | `SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_AOD_ITEM` | `aodversion=7,clocktransition,coverboldfont` |
| [103] | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_FLASH_NOTIFICATION` | `TRUE` |
| [104] | `SEC_FLOATING_FEATURE_AUDIO_SUPPORT_DEFAULT_ON_DOLBY_IN_GAME` | `TRUE` |
| [105] | `SEC_FLOATING_FEATURE_WLAN_SUPPORT_SECURE_WIFI` | `TRUE` |
| [106] | `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_TOUCH_FAST_RESPONSE` | `TRUE` |
| [107] | `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_3D_SURFACE_TRANSITION_FLAG` | `TRUE` |
| [108] | `SEC_FLOATING_FEATURE_GENAI_SUPPORT_REFLECTION_ERASER` | `TRUE` |
| [109] | `SEC_FLOATING_FEATURE_SAIV_SUPPORT_AI_REVITAL` | `TRUE` |
| [110] | `SEC_FLOATING_FEATURE_COMMON_CONFIG_DEX_MODE` | `dual,wireless,dexforpc` |
| [111] | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_DEX_WIRELESS` | `TRUE` |

---

## 5. ZRAM, áudio dual speaker, hosts e visual_bind

- ZRAM: tamanhos 0/2048/4096/6144/8192 MB, algoritmo forçado `zstd` (sequência real no `post-fs-data.sh`).
- Dual speaker: `scripts/generate_dual_speaker.sh` localiza os mixers reais, faz backup, detecta `Receiver/Handset/HPL/Ear_Gain` e limita o ganho a 65% do máximo; grava o caminho real em `/sdcard/A17_Enhancer/patches/audio_target.path`.
- Hosts: se `HOSTS_BLOCKER=TRUE` e o patch não existir, `post-fs-data.sh` cria a partir de `/system/etc/hosts` + bloqueio de telemetria.
- Visual: se `S26_IDENTITY=TRUE` e `visual_bind` não existir, é criado um modelo comentado.

---

## 6. `start_webui.sh`

Inicia micro-servidor HTTP em `127.0.0.1:8080` (fallback Termux). Endpoints:

- `GET /` → serve `webroot/index.html`
- `POST /__ksu_exec` com JSON `{"cmd":"..."}` → executa via shell e retorna stdout.

Uso: `sh start_webui.sh` (porta 8080, webroot relativo ao script).

---

## 7. Validações

- `sh -n` em todos os `.sh`
- `node --check` no JS extraído de `webroot/index.html`
- smoke test: geração do `config.env`, presets e patch XML.

Veja `PROGRESSO.md` para o checklist detalhado.
