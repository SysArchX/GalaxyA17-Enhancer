# Progresso — GalaxyA17-Enhancer v2.0

Data: 2026-12-25
Escopo: módulo systemless **Galaxy A17 (SM-A175F)**, One UI 8.5 (Android 16), Temp Root (DFRoot), Soft Reboot.

---

## 1. Arquivos entregues

| Arquivo | Descrição |
|---|---|
| `module.prop` | Metadados do módulo v2.0 (`id=GalaxyA17-Enhancer`, versão v2.0, versionCode 2) |
| `post-fs-data.sh` | Script principal (POSIX sh / Magisk / KernelSU / DFRoot) |
| `webroot/index.html` | WebUI completa (bateria, presets, spoofer, ZRAM, 24 toggles, barra de ação fixa) |
| `scripts/generate_dual_speaker.sh` | Gera patch de áudio estéreo a partir dos mixers reais (MT6789) |
| `README.md` | Documentação técnica completa em português |

Estrutura de runtime esperada (fora do módulo):

```
/sdcard/A17_Enhancer/
├── config.env
├── patches/
│   ├── audio_dual_speaker.xml
│   ├── hosts
│   └── visual_bind
└── backup_audio/
```

---

## 2. Checklist de requisitos — TODOS OK

### 2.1 Estrutura
- [x] `module.prop`
- [x] `post-fs-data.sh`
- [x] `webroot/index.html`
- [x] `scripts/generate_dual_speaker.sh`
- [x] `README.md`

### 2.2 WebUI — Monitor de Saúde da Bateria
- [x] Lê `cycle_count`, `charge_full`, `charge_full_design` via `ksu.exec()` (fallback HTTP para Termux)
- [x] Exibe ciclos reais e saúde estimada (%)

### 2.3 WebUI — Perfis Predefinidos (1 clique)
- [x] *Linha S26 Flagship* (HighEnd, Partial Blur, spoof S26 Ultra, DeX, IA da Galeria, áudio Pro, ZRAM 4GB)
- [x] *Gamer Helio G99* (Vulkan SkiaVK, Perf Z, alívio GOS, Bypass Charging, ZRAM 6GB, sem RAM Plus, Dual Speaker)
- [x] *Stock Limpo* (desativa tudo)

### 2.4 WebUI — Spoofer de Dispositivo Nativo
- [x] Seletor de modelo: `Desativado (A175F)`, `Galaxy S26 Ultra (SM-S948B)`, `Galaxy S26+ (SM-S946B)`, `Galaxy S26 (SM-S941B)`, `Galaxy S25 Ultra (SM-S938B)`, `Galaxy S24 Ultra (SM-S928B)`
- [x] Altera apenas `ro.product.model`, `ro.product.vendor.model`, `ro.product.odm.model`, `ro.product.system.model`, `ro.product.device`, `ro.product.vendor.device` (não altera `ro.build.fingerprint`)
- [x] Seletor de DPI: `Padrão`, `420 DPI (Flagship)`, `390 DPI (Compacto)`

### 2.5 WebUI — Gerenciador de ZRAM
- [x] Tamanho: `Desativado/Stock`, `2 GB`, `4 GB`, `6 GB`, `8 GB`
- [x] Algoritmo forçado `zstd`
- [x] Opção de desativar RAM Plus (`persist.sys.ramplus.enable=false`) + `vm.swappiness=60`

### 2.6 WebUI — Toggles Individuais (título numerado + descrição)
- [x] [1, 2] Animações Elásticas HighEnd
- [x] [3] Papel de Parede com Paralaxe 3D
- [x] [12] Barra de Navegação e Gestos Avançados
- [x] [13] Animação de Carregamento Flagship
- [x] [14] Desfoque Leve (Partial Blur)
- [x] [16, 17] Samsung DeX + Wireless DeX
- [x] [18, 19, 20] Multi-Janela Livre + Barra de Tarefa
- [x] [23, 24] Samsung Flow + Pasta Segura Avançada (desativado por padrão)
- [x] [25] Gravador de Tela Nativo em 60 FPS
- [x] [31, 33] IA da Galeria (Remasterização + Apagador de Sombras/Reflexos)
- [x] [41] Som Estéreo Dual Speaker Seguro
- [x] [42, 43, 44, 45] Suíte de Áudio Pro
- [x] [48, 49] Wi-Fi Inteligente + Compartilhamento QR
- [x] [59, 60] Suporte HDR10+ e Wide Color Gamut
- [x] [61, 62] Modo Alta Performance + Resposta Rápida de CPU
- [x] [64] Menu de Saúde e Ciclos da Bateria na One UI
- [x] [65] Bypass Charging (Pause USB Power Delivery em Jogos)
- [x] [66, 67] Perf Z (Monitor de FPS) + Alívio do GOS
- [x] [68, 69, 70] Renderização Vulkan (skiavk) + Composição HW + Desativar Logs
- [x] [72, 73, 74] Desativar RAM Plus + Swappiness 60 + Baixa Latência de Toque
- [x] [84] Ocultar Notificações Privadas ao Espelhar Tela
- [x] [88] Bloqueador de Anúncios Nativo via /etc/hosts (mount --bind)
- [x] [93, 94, 95] Identidade Visual/Sonora S26 Ultra (fontes, toques e boot animation .qmg via mount --bind)
- [x] [96, 97] Samsung Health Avançado + Modo Escuro Solar

### 2.7 Barra de Ação Fixa no Rodapé
- [x] Botão **Salvar Configurações**
- [x] Botão **Salvar + Soft Reboot** (`setprop ctl.restart zygote`)

### 2.8 Regras de segurança do áudio dual speaker
- [x] Nunca usa mixer_paths.xml genérico de Qualcomm/Snapdragon (localiza arquivos reais)
- [x] Localiza mixers em `/vendor/etc`, `/system/etc`, `/vendor/firmware`, `/vendor`
- [x] Backup em `/sdcard/A17_Enhancer/backup_audio/`
- [x] Detecta controles `Receiver`, `Handset`, `HPL`, `Ear_Gain`
- [x] Atenuação de segurança: ganho limitado a 60%-65% do máximo (implementado como 65%)

### 2.9 Fail-safe / bind mounts
- [x] `mount --bind` idempotente (não remonta se já montado)
- [x] Validação de XML (tag `</SecFloatingFeatureSet>`) antes de aplicar bind
- [x] Bind de áudio dual speaker → `/vendor/etc/audio/mixer_paths.xml`
- [x] Bind de `/etc/hosts` (patch) → `/etc/hosts`
- [x] Bind do manifesto visual (`/sdcard/A17_Enhancer/patches/visual_bind`)

---

## 3. Verificações executadas (checklist ok)

| Verificação | Resultado |
|---|---|
| `sh -n post-fs-data.sh` | OK |
| `sh -n scripts/generate_dual_speaker.sh` | OK |
| `node --check` no JS extraído da WebUI | OK |
| Smoke test do DOM/ksu (Node): 24 toggles renderizados | OK (24/24) |
| Smoke test: preset *Gamer Helio G99* → modelo `Desativado (A175F)`, DPI `Padrão`, ZRAM `6 GB`, RAM Plus desativado | OK |
| Smoke test: bateria (cycle_count=123, full=4500000, design=5000000) → ciclos `123`, saúde `90%` | OK |
| Smoke test: config gerada para *Gamer* inclui as chaves dos toggles + `ZRAM_SIZE_MB=6144`, `ZRAM_ALGO="zstd"`, `persist.sys.ramplus.enable="false"`, `vm.swappiness="60"` | OK |
| Smoke test: preset *Stock Limpo* gera apenas `ZRAM_SIZE_MB=0` e `ZRAM_ALGO="zstd"` | OK |
| Remoção de atributos inválidos (`answer="..."`) do HTML | OK |
| Correção dos spoofs de modelo para chaves `ro.product.*` | OK |

---

## 4. Decisões de design (documentadas no README)

- Preset *Linha S26 Flagship*: ativa quase todos os toggles (exceto [23, 24], [65], [88]), modelo S26 Ultra, DPI 420, ZRAM 4 GB.
- Preset *Gamer Helio G99*: ativa 1, 14, 18, 41, 65, 66, 68, 72; modelo `Desativado (A175F)`, DPI Padrão, ZRAM 6 GB, RAM Plus desativado.
- Preset *Stock Limpo*: nenhum toggle, modelo padrão, DPI Padrão, ZRAM desativado.
- A validação da tag `</SecFloatingFeatureSet>` aplica-se aos XMLs da família SecFloatingFeatureSet; o XML de áudio (`AudioDualSpeakerPatch`) não a exige (é validado apenas pela existência, pois é gerado pelo script).
- O checkbox de zstd foi removido da UI: o algoritmo é sempre forçado a `zstd` (requisito).

---

## 5. Pendências / próximos passos

- Ajustar os caminhos dos alvos dos bind mounts (áudio → `/vendor/etc/audio/mixer_paths.xml`, hosts → `/etc/hosts`, manifesto visual) conforme o layout real do SM-A175F.
- Criar `/sdcard/A17_Enhancer/patches/hosts` e `/sdcard/A17_Enhancer/patches/visual_bind` (passo manual, descrito no README).
- Instalar o módulo via DFRoot (copiar `module.prop`, `post-fs-data.sh`, `webroot/`), rodar `scripts/generate_dual_speaker.sh` e abrir the WebUI.
