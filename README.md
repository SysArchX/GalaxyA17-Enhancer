# GalaxyA17-Enhancer v2.0

Módulo systemless **Galaxy A17 Enhancer v2.0** para o **Samsung Galaxy A17 4G (SM-A175F)**, rodando **One UI 8.5 (Android 16)**, com **Temp Root (DFRoot)** e **Soft Reboot** (`setprop ctl.restart zygote`).

Hardware alvo: MediaTek Helio G99 (MT6789), GPU Mali-G57 MC2 (2 cores), 8GB RAM LPDDR4X, tela 6.7" FHD+ AMOLED (1080x2340, 90Hz).

> **Atenção:** o aparelho usa **Temp Root (DFRoot)** com bootloader bloqueado. Todas as alterações em `/system` e `/vendor` são feitas **exclusivamente via `mount --bind` idempotente** — as partições reais nunca são modificadas.

---

## 1. Estrutura de arquivos

```
GalaxyA17-Enhancer/
├── module.prop                      # Metadados do módulo v2.0
├── post-fs-data.sh                 # Script principal (POSIX sh / Magisk / KernelSU / DFRoot)
├── webroot/
│   └── index.html                  # WebUI (bateria, presets, spoofer, ZRAM, toggles)
└── scripts/
    └── generate_dual_speaker.sh    # Gera o patch de áudio estéreo a partir dos mixers reais
```

Arquivos de runtime (gerados/executados na raiz do dispositivo, fora do módulo):

```
/sdcard/A17_Enhancer/
├── config.env                      # Configuração persistida (KEY="value")
├── patches/
│   ├── audio_dual_speaker.xml      # Patch de áudio estéreo (dual speaker)
│   ├── hosts                        # /etc/hosts modificado (bloqueador de anúncios)
│   └── visual_bind                   # Manifest de bind mounts (identidade visual)
└── backup_audio/                   # Backups dos mixers originais
```

---

## 2. Configuração (`/sdcard/A17_Enhancer/config.env`)

Formato: uma linha por variável, no padrão shell (`KEY="value"` ou `KEY=value`).

Exemplo:

```
SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE="HighEnd"
SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_ANIMATION_TYPE="HighEnd"
SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR="TRUE"
MODEL="Galaxy S26 Ultra (SM-S948B)"
DPI="420 DPI (Flagship)"
ZRAM_SIZE_MB=4096
ZRAM_ALGO="zstd"
persist.sys.ramplus.enable="false"
```

Variáveis suportadas:

| Variável | Descrição |
|---|---|
| `MODEL` | Seletor de modelo: `Desativado (A175F)`, `Galaxy S26 Ultra (SM-S948B)`, `Galaxy S26+ (SM-S946B)`, `Galaxy S26 (SM-S941B)`, `Galaxy S25 Ultra (SM-S938B)`, `Galaxy S24 Ultra (SM-S928B)`. |
| `DPI` | `Padrão`, `420 DPI (Flagship)` ou `390 DPI (Compacto)`. |
| `ZRAM_SIZE_MB` | Tamanho do ZRAM em MB (0 = desativado). |
| `ZRAM_ALGO` | Algoritmo de compressão (sempre `zstd`). |
| `persist.sys.ramplus.enable` | `false` desativa RAM Plus. |
| `vm.swappiness` | Valor do swappiness (padrão 60). |
| Demais variáveis | Propriedades do sistema definidas pelos toggles (ver tabela abaixo). |

O WebUI grava automaticamente o `config.env` ao clicar em **Salvar Configurações** (ou **Salvar + Soft Reboot**).

---

## 3. Toggles individuais

Cada toggle tem um **número**, um **título** e uma **descrição**. A persistência é feita em `/sdcard/A17_Enhancer/config.env`.

| Nº | Título | Descrição | Chaves geradas |
|---|---|---|---|
| [1, 2] | Animações Elásticas HighEnd | Ativa as animações HighEnd no launcher e no framework. | `SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE=HighEnd`, `SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_ANIMATION_TYPE=HighEnd` |
| [3] | Papel de Parede com Paralaxe 3D | Parallaxe 3D no papel de parede. | `SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_WALLPAPER_PARALLAX=TRUE` |
| [12] | Barra de Navegação e Gestos Avançados | Tema de barra de navegação avançado. | `SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_NAVIGATION_BAR_THEME=SupportNaviBarTheme` |
| [13] | Animação de Carregamento Flagship | Animação de carregamento de wireless charging. | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_WIRELESS_CHARGING_ANIMATION=TRUE` |
| [14] | Desfoque Leve (Partial Blur) | Partial Blur leve na cortina de notificações e animações (GPU Mali-G57 MC2: uso restrito a Partial Blur leve). | `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR=TRUE` |
| [16, 17] | Samsung DeX + Wireless DeX | Ativa DeX e Wireless DeX. | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_KNOX_DESKTOP=TRUE`, `SEC_FLOATING_FEATURE_COMMON_SUPPORT_WIRELESS_DEX=TRUE` |
| [18, 19, 20] | Multi-Janela Livre + Barra de Tarefa | Janelas livres e barra de tarefa. | `SEC_FLOATING_FEATURE_FRAMEWORK_SUPPORT_MULTI_WINDOW_FREEFORM=TRUE`, `SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_TASKBAR=TRUE` |
| [23, 24] | Samsung Flow + Pasta Segura Avançada | Flow e Pasta Segura (desativado por padrão no preset Linux). | `SEC_FLOATING_FEATURE_COMMON_SUPPORT_SAMSUNG_FLOW=TRUE`, `SEC_FLOATING_FEATURE_COMMON_SUPPORT_SECURE_FOLDER=TRUE` |
| [25] | Gravador de Tela Nativo em 60 FPS | Grava a tela em 60 FPS. | `SEC_FLOATING_FEATURE_SCREENRECORDER_CONFIG_FPS=60` |
| [31, 33] | IA da Galeria (Remasterização + Apagador de Sombras/Reflexos) | IA da Galeria (versão 1.4) e apagador de Sombras/Reflexos. | `SEC_FLOATING_FEATURE_SAIV_CONFIG_AI_REVITAL_VERSION=1.4`, `SEC_FLOATING_FEATURE_GALLERY_SUPPORT_SHADOW_REFLECTION_ERASER=TRUE` |
| [41] | Som Estéreo Dual Speaker Seguro | Ativa o XML de áudio calibrado (dual speaker) via bind mount. | `AUDIO_DUAL_SPEAKER=TRUE` (bind de `/sdcard/A17_Enhancer/patches/audio_dual_speaker.xml` sobre `/vendor/etc/audio/mixer_paths.xml`) |
| [42, 43, 44, 45] | Suíte de Áudio Pro | ADAPT_SOUND, UHQ_UPSCALER, MULTI_SOUND, VOICE_FOCUS. | `ADAPT_SOUND=TRUE`, `UHQ_UPSCALER=TRUE`, `MULTI_SOUND=TRUE`, `VOICE_FOCUS=TRUE` |
| [48, 49] | Wi-Fi Inteligente + Compartilhamento QR | INTELLIGENT_WIFI e QRCODE_SHARE. | `QRCODE_SHARE=TRUE`, `INTELLIGENT_WIFI=TRUE` |
| [59, 60] | Suporte HDR10+ e Wide Color Gamut | `ro.surface_flinger.has_HDR_display=true`, `ro.surface_flinger.has_wide_color_display=true`. | `ro.surface_flinger.has_HDR_display=true`, `ro.surface_flinger.has_wide_color_display=true` |
| [61, 62] | Modo Alta Performance + Resposta Rápida de CPU | `HIGH_PERFORMANCE_MODE=TRUE`, `ENHANCED_CPU_RESPONSIVENESS=TRUE`. | `HIGH_PERFORMANCE_MODE=TRUE`, `ENHANCED_CPU_RESPONSIVENESS=TRUE` |
| [64] | Menu de Saúde e Ciclos da Bateria na One UI | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_BATTERY_HEALTH=TRUE`. | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_BATTERY_HEALTH=TRUE` |
| [65] | Bypass Charging (Pause USB Power Delivery em Jogos) | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_PASS_THROUGH=TRUE`. | `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_PASS_THROUGH=TRUE` |
| [66, 67] | Perf Z (Monitor de FPS) + Alívio do GOS | `SEC_FLOATING_FEATURE_GAME_SUPPORT_PERF_Z=TRUE`. | `SEC_FLOATING_FEATURE_GAME_SUPPORT_PERF_Z=TRUE` |
| [68, 69, 70] | Renderização Vulkan (skiavk) + Composição HW + Desativar Logs | Vulkan SkiaVK, composição HW e desativa logs. | `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_VULKAN_SKIAVK=TRUE`, `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_HW_COMPOSITION=TRUE`, `SEC_FLOATING_FEATURE_GRAPHICS_DISABLE_LOGS=TRUE` |
| [72, 73, 74] | Desativar RAM Plus + Swappiness 60 + Baixa Latência de Toque | `persist.sys.ramplus.enable=false`, `vm.swappiness=60`, `persist.sys.touch_latency=TRUE`. | `persist.sys.ramplus.enable=false`, `vm.swappiness=60`, `persist.sys.touch_latency=TRUE` |
| [84] | Ocultar Notificações Privadas ao Espelhar Tela | `SMART_VIEW_PRIVACY=TRUE`. | `SMART_VIEW_PRIVACY=TRUE` |
| [88] | Bloqueador de Anúncios Nativo via /etc/hosts (mount --bind) | Bind de `/etc/hosts` modificado. | `HOSTS_BLOCKER=TRUE` (bind de `/sdcard/A17_Enhancer/patches/hosts` sobre `/etc/hosts`) |
| [93, 94, 95] | Identidade Visual/Sonora S26 Ultra (fontes, toques e boot animation .qmg via mount --bind) | Bind de fontes, toques e boot animation `.qmg`. | `S26_IDENTITY=TRUE` (binds listados em `/sdcard/A17_Enhancer/patches/visual_bind`) |
| [96, 97] | Samsung Health Avançado + Modo Escuro Solar | `SEC_FLOATING_FEATURE_HEALTH_SUPPORT_ADVANCED=TRUE`, `DARK_MODE_SCHEDULE=TRUE`. | `SEC_FLOATING_FEATURE_HEALTH_SUPPORT_ADVANCED=TRUE`, `DARK_MODE_SCHEDULE=TRUE` |

---

## 4. Perfis Predefinidos (1 clique)

| Perfil | Modelo | DPI | ZRAM | RAM Plus | Toggles ativados |
|---|---|---|---|---|---|
| **Linha S26 Flagship** | Galaxy S26 Ultra (SM-S948B) | 420 DPI (Flagship) | 4 GB | não desativado | 1, 3, 12, 13, 14, 16, 18, 25, 31, 41, 42, 48, 59, 61, 64, 66, 68, 72, 84, 93, 96 (todos, exceto 23, 65, 88) |
| **Gamer Helio G99** | Desativado (A175F) | Padrão | 6 GB | desativado | 1, 14, 18, 41, 65, 66, 68, 72 |
| **Stock Limpo** | Desativado (A175F) | Padrão | Desativado/Stock | não desativado | nenhum |

---

## 5. Spoofer de Dispositivo Nativo

O seletor de modelo altera apenas:

- `ro.product.model`
- `ro.product.vendor.model`
- `ro.product.odm.model`
- `ro.product.system.model`
- `ro.product.device`
- `ro.product.vendor.device`

**Nunca** altera `ro.build.fingerprint`, preservando o Play Integrity.

Opções:

| Opção | `ro.product.model` | `ro.product.device` |
|---|---|---|
| Desativado (A175F) | Galaxy A17 | a175f |
| Galaxy S26 Ultra (SM-S948B) | Galaxy S26 Ultra | s948b |
| Galaxy S26+ (SM-S946B) | Galaxy S26+ | s946b |
| Galaxy S26 (SM-S941B) | Galaxy S26 | s941b |
| Galaxy S25 Ultra (SM-S938B) | Galaxy S25 Ultra | s938b |
| Galaxy S24 Ultra (SM-S928B) | Galaxy S24 Ultra | s928b |

Densidade da tela (`DPI`): `420 DPI (Flagship)` → `wm density 420dpi`; `390 DPI (Compacto)` → `wm density 390dpi`.

---

## 6. Gerenciador de ZRAM

- Tamanho: `Desativado/Stock` (0 MB), `2 GB`, `4 GB`, `6 GB`, `8 GB` → gravado em `ZRAM_SIZE_MB`.
- Algoritmo forçado: `zstd` (`ZRAM_ALGO="zstd"`).
- Opção "Desativar RAM Plus + ajustar vm.swappiness=60" grava:
  - `persist.sys.ramplus.enable="false"`
  - `vm.swappiness="60"`

O `post-fs-data.sh` aplica o ZRAM via sysfs (`/sys/module/zram/parameters/size` e `.../algorithm`) e o swappiness via `/proc/sys/vm/swappiness`.

---

## 7. Som Estéreo Dual Speaker (`scripts/generate_dual_speaker.sh`)

O script:

1. Localiza os arquivos de mixer **reais** em `/vendor/etc` (e fallbacks `/system/etc`, `/vendor/firmware`, `/vendor`) — nunca inventa `mixer_paths.xml` genérico de Qualcomm/Snapdragon.
2. Faz backup em `/sdcard/A17_Enhancer/backup_audio/`.
3. Detecta os controles de volume da cápsula auricular: `Receiver`, `Handset`, `HPL`, `Ear_Gain`.
4. Aplica atenução de segurança: ganho limitado a **65% do ganho máximo** (faixa de 60%-65%, equivalente a -6dB a -8dB), evitando distorção ou dano físico ao alto-falante superior.

Saída:

- XML de patch em `/sdcard/A17_Enhancer/patches/audio_dual_speaker.xml`.
- Cópias dos mixers com ganhos limitados em `/sdcard/A17_Enhancer/patches/`.

O toggle [41] ativa o bind mount do XML sobre `/vendor/etc/audio/mixer_paths.xml`.

---

## 8. `post-fs-data.sh` — fail-safe e bind mounts

O script principal:

1. Carrega `/sdcard/A17_Enhancer/config.env` (se existir).
2. Aplica todas as propriedades definidas no `config.env` via `setprop`.
3. Aplica o spooser de modelo (`setprop` apenas em `ro.product.*`).
4. Aplica a densidade (`wm density`) conforme `DPI`.
5. Aplica ZRAM (sysfs) e `vm.swappiness`.
6. **Pré-validação fail-safe:** antes de qualquer bind, valida todos os XMLs (verifica a tag de fechamento `</SecFloatingFeatureSet>`); em caso de erro, aborta sem montar nada (o arquivo permanece no stock).
7. Aplica bind mounts idempotentes (`mount --bind`), somente quando os toggles correspondentes estiverem ativos:
   - [41] XML de áudio dual speaker → `/vendor/etc/audio/mixer_paths.xml`
   - [88] `/etc/hosts` (patch) → `/etc/hosts`
   - [93, 94, 95] manifest `/sdcard/A17_Enhancer/patches/visual_bind` → alvos definidos no manifesto

Nunca modifica partições reais; apenas bind mounts.

---

## 9. WebUI

A WebUI (`webroot/index.html`) oferece:

1. **Monitor de Saúde Real da Bateria** — lê `cycle_count`, `charge_full` e `charge_full_design` via `ksu.exec()` (com fallback para servidor HTTP local no Termux) e exibe os ciclos reais e a saúde estimada (%).
2. **Perfis Predefinidos** — *Linha S26 Flagship*, *Gamer Helio G99*, *Stock Limpo*.
3. **Spoofer de Dispositivo Nativo** — seletor de modelo (6 opções) e seletor de densidade (3 opções).
4. **Gerenciador de ZRAM** — tamanho (Desativado/Stock, 2 GB, 4 GB, 6 GB, 8 GB), força `zstd`, opção de desativar RAM Plus + swappiness 60.
5. **Toggles Individuais** — todos os toggles listados na seção 3, com título numerado, descrição e persistência em `/sdcard/A17_Enhancer/config.env`.
6. **Barra de Ação Fixa no Rodapé** — botões **Salvar Configurações** e **Salvar + Soft Reboot** (`setprop ctl.restart zygote`).

---

## 10. Instalação / uso

1. Copiar `module.prop`, `post-fs-data.sh` e `webroot/` para a raiz do sistema (via DFRoot/Termux).
2. Copiar `scripts/generate_dual_speaker.sh` para `/sdcard/A17_Enhancer/scripts/` (ou executar na raiz).
3. Gerar os patches:
   - `sh /sdcard/A17_Enhancer/scripts/generate_dual_speaker.sh` (gera `audio_dual_speaker.xml` e backups).
   - Criar `/sdcard/A17_Enhancer/patches/hosts` (cópia do `/etc/hosts` com anúncios bloqueados) e o manifesto `/sdcard/A17_Enhancer/patches/visual_bind` (linhas `src|dst` para fontes, toques e boot animation `.qmg`).
4. Abrir the WebUI via `webroot/index.html` (servidor HTTP local no Termux ou KernelSU WebUI).
5. Selecionar presets/toggles e clicar em **Salvar Configurações**.
6. Para aplicar sem reiniciar o sistema: rodar `/data/local/tmp/post-fs-data.sh` (ou reiniciar via Soft Reboot).

---

## 11. Notas de segurança

- Nunca modificar partições `/system` ou `/vendor` diretamente; usar apenas `mount --bind`.
- Toda XML é validada (tag `</SecFloatingFeatureSet>`) antes do bind; em caso de falha o script aborta e mantém o arquivo stock.
- O spoofer não altera `ro.build.fingerprint` (Play Integrity preservado).
- A atenuação do dual speaker é limitada a 60%-65% do ganho máximo.
- O módulo não requer LSPosed; o spoofer usa apenas `setprop`.
