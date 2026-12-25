#!/bin/sh
# Galaxy A17 Flagship Motion (Zero-Config) - post-fs-data.sh
# Alvo: Samsung Galaxy A17 4G (SM-A175F) / One UI 8.5 / DFRoot
# Systemless estrito: mount --bind idempotente, sem alterar /system ou /vendor.
# Flags XML adicionais de performance/responsividade adaptadas do modulo
# original de poliipietro-cmd (GalaxyA17-Enhancer / a17_highend).

WORK_DIR="/sdcard/A17_Motion"
# No estágio post-fs-data o /sdcard pode ainda não estar montado em alguns ROMs.
if ! mkdir -p "$WORK_DIR" 2>/dev/null || [ ! -w "$WORK_DIR" ]; then
    WORK_DIR="/data/local/tmp/A17_Motion"
    mkdir -p "$WORK_DIR" 2>/dev/null || true
fi
LOG_FILE="$WORK_DIR/motion.log"
OLD_MODULE="/data/adb/modules/a17_highend"
XML_TARGETS="/system/vendor/etc/floating_feature.xml /system/etc/floating_feature.xml /vendor/etc/floating_feature.xml"

: > "$LOG_FILE" 2>/dev/null || true

log() {
    printf '[A17Motion] %s\n' "$*" >> "$LOG_FILE" 2>/dev/null || printf '[A17Motion] %s\n' "$*"
}

die() {
    log "ERRO FATAL: $*"
    exit 1
}

is_mounted() {
    grep -q " $1 " /proc/mounts 2>/dev/null
}

# Desativa o modulo antigo conflitante e limpa binds duplicados antigos.
cleanup_legacy() {
    if [ -d "$OLD_MODULE" ]; then
        touch "$OLD_MODULE/disable" 2>/dev/null || true
        log "Modulo antigo desativado: $OLD_MODULE"
    fi
    for _target in $XML_TARGETS; do
        if is_mounted "$_target"; then
            umount -l "$_target" 2>/dev/null || true
            log "Bind duplicado antigo desmontado: $_target"
        fi
    done
}

# 90Hz constantes em toda a curva de animacao + calibragem: 1.0 / 1.0 / 1.45.
apply_motion_props() {
    if command -v resetprop >/dev/null 2>&1; then
        resetprop debug.sf.latch_unsignaled 1 2>/dev/null || true
        resetprop ro.surface_flinger.use_content_detection_for_refresh_rate false 2>/dev/null || true
        log "resetprop: latch_unsignaled=1 / content_detection_for_refresh_rate=false"
    else
        log "AVISO: resetprop indisponivel"
    fi
    if command -v settings >/dev/null 2>&1; then
        settings put global window_animation_scale 1.0 2>/dev/null || true
        settings put global transition_animation_scale 1.0 2>/dev/null || true
        settings put global animator_duration_scale 1.45 2>/dev/null || true
        settings put system animator_duration_scale 1.45 2>/dev/null || true
        log "settings: window=1.0 / transition=1.0 / animator=1.45 (global+system)"
    else
        log "AVISO: settings indisponivel"
    fi
}

# Substitui a tag existente ou a insere antes do fechamento do root XML.
inject_tag() {
    _file="$1"; _key="$2"; _value="$3"
    _line="<$_key>$_value</$_key>"
    awk -v tag="$_line" -v key="<$_key>" '
        index($0, key) > 0 { print tag; replaced = 1; next }
        !replaced && !inserted && index($0, "</SecFloatingFeatureSet>") > 0 {
            print tag
            inserted = 1
        }
        { print }
    ' "$_file" > "$_file.tmp" || return 1
    mv -f "$_file.tmp" "$_file"
}

# Copia, injeta as flags HighEnd/performance, valida, ajusta perm/SELinux e bind monta.
patch_floating_xml() {
    _target="$1"
    [ -f "$_target" ] || { log "Ausente, ignorado: $_target"; return 0; }
    case "$_target" in
        /system/vendor/etc/*) _patch="$WORK_DIR/system_vendor_floating_feature.xml" ;;
        /system/etc/*)        _patch="$WORK_DIR/system_floating_feature.xml" ;;
        /vendor/etc/*)        _patch="$WORK_DIR/vendor_floating_feature.xml" ;;
        *)                    _patch="$WORK_DIR/floating_feature.xml" ;;
    esac

    cp -f "$_target" "$_patch" || die "falha ao copiar $_target para $_patch"

    # Animacoes HighEnd da linha Galaxy S (1:6)
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE" "HighEnd" || die "falha ao injetar tag em $_patch"
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_ANIMATION_TYPE" "HighEnd" || die "falha ao injetar tag em $_patch"
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_WALLPAPER_PARALLAX" "TRUE" || die "falha ao injetar tag em $_patch"
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR" "FALSE" || die "falha ao injetar tag em $_patch"
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_3D_SURFACE_TRANSITION_FLAG" "TRUE" || die "falha ao injetar tag em $_patch"
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_BATTERY_SUPPORT_WIRELESS_CHARGING_ANIMATION" "TRUE" || die "falha ao injetar tag em $_patch"
    # Performance/responsividade do Helio G99 (adaptado de poliipietro-cmd)
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE" "TRUE" || die "falha ao injetar tag em $_patch"
    inject_tag "$_patch" "SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS" "TRUE" || die "falha ao injetar tag em $_patch"

    # Fail-safe: valida integridade do XML e presenca de todas as flags antes de montar.
    if ! grep -q '</SecFloatingFeatureSet>' "$_patch"; then
        rm -f "$_patch"
        die "tag de fechamento </SecFloatingFeatureSet> ausente em $_patch (stock preservado)"
    fi
    for _key in \
        SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE \
        SEC_FLOATING_FEATURE_FRAMEWORK_CONFIG_ANIMATION_TYPE \
        SEC_FLOATING_FEATURE_LAUNCHER_SUPPORT_WALLPAPER_PARALLAX \
        SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_PARTIAL_BLUR \
        SEC_FLOATING_FEATURE_GRAPHICS_SUPPORT_3D_SURFACE_TRANSITION_FLAG \
        SEC_FLOATING_FEATURE_BATTERY_SUPPORT_WIRELESS_CHARGING_ANIMATION \
        SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE \
        SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS; do
        grep -q "<$_key>" "$_patch" || {
            rm -f "$_patch"
            die "flag $_key ausente em $_patch (stock preservado)"
        }
    done

    chmod 0644 "$_patch" 2>/dev/null || true
    if command -v chcon >/dev/null 2>&1; then
        chcon --reference="$_target" "$_patch" 2>/dev/null || true
    fi
    if is_mounted "$_target"; then
        log "Bind ja aplicado: $_target"
    else
        if mount --bind "$_patch" "$_target" 2>/dev/null; then
            log "Bind aplicado: $_patch -> $_target"
        else
            log "ERRO: bind mount falhou: $_patch -> $_target (stock preservado)"
            return 1
        fi
    fi
}

main() {
    log "=== Galaxy A17 Flagship Motion v1.0 (Zero-Config) ==="
    cleanup_legacy
    apply_motion_props
    for _xml in $XML_TARGETS; do
        patch_floating_xml "$_xml"
    done
    log "Execucao concluida."
}

main "$@"
