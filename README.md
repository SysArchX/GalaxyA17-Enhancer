# Galaxy A17 Flagship Motion (Zero-Config)

Módulo systemless minimalista para o **Samsung Galaxy A17 4G (`SM-A175F`)** com **One UI 8.5 / DFRoot**. Sem WebUI, sem arquivos de configuração: tudo é aplicado automaticamente.

## O que ativa

- **90Hz constantes** durante toda a curva de animação (`debug.sf.latch_unsignaled=1` e `ro.surface_flinger.use_content_detection_for_refresh_rate=false` via `resetprop`).
- **Calibragem das animações**: `window_animation_scale=1.0`, `transition_animation_scale=1.0` e `animator_duration_scale=1.45` (em `settings put global` e `settings put system`) — curva interna alongada sem deixar a abertura/fechamento de apps lento.
- **Visual escuro fosco stock preservado**: `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR=FALSE` (sem transparência excessiva na cortina/menus).
- **Flags HighEnd da linha Galaxy S** injetadas via `mount --bind` em `/system/vendor/etc/floating_feature.xml`, `/system/etc/floating_feature.xml` e `/vendor/etc/floating_feature.xml`, com validação do XML (`</SecFloatingFeatureSet>`), `chmod 0644` e `chcon --reference`:
  - `SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE=HighEnd`
  - `SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_ANIMATION_TYPE=HighEnd`
  - `SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_WALLPAPER_PARALLAX=TRUE`
  - `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR=FALSE`
  - `SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_3D_SURFACE_TRANSITION_FLAG=TRUE`
  - `SEC_FLOATING_FEATURE_BATTERY_SUPPORT_WIRELESS_CHARGING_ANIMATION=TRUE`
- **Performance/responsividade do Helio G99** (flags adaptadas do módulo original de `poliipietro-cmd`):
  - `SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE=TRUE`
  - `SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS=TRUE`
- **Limpeza automática**: desativa o módulo antigo `a17_highend` e desmonta binds duplicados antigos dos `floating_feature.xml`.

Os patches ficam em `/sdcard/A17_Motion/` (com fallback para `/data/local/tmp/A17_Motion/` caso o `/sdcard` ainda não esteja montado no boot) e o log de execução em `/sdcard/A17_Motion/motion.log`.

## Ativação única (Termux / DFRoot)

```sh
sh /data/adb/modules/GalaxyA17-Motion/post-fs-data.sh && setprop ctl.restart zygote
```

O script também é executado automaticamente no boot pelo Magisk/KernelSU/DFRoot via `post-fs-data.sh`.

## Créditos

- [`poliipietro-cmd`](https://github.com/poliipietro-cmd) — módulo original `a17_highend` (flags de animação HighEnd, performance do Helio G99, preservação do blur stock e validação fail-safe do `floating_feature.xml`) e [`Galaxy-A57-HighEnd-Animations`](https://github.com/poliipietro-cmd/Galaxy-A57-HighEnd-Animations) (referência de montagem segura / fail-safe).
