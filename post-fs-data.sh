#!/bin/sh
# GalaxyA17-Enhancer v2.0 - post-fs-data.sh
# Módulo systemless para Galaxy A17 (SM-A175F), One UI 8.5.
# Compatível com Magisk / KernelSU / DFRoot (POSIX sh).
# Todas as alterações em /system e /vendor são feitas via mount --bind idempotente.

CONFIG_FILE="/sdcard/A17_Enhancer/config.env"
PATCH_DIR="/sdcard/A17_Enhancer/patches"

# ---------------------------------------------------------------------------
# Fail-safe: validação de integridade dos XMLs antes de qualquer bind mount
# ---------------------------------------------------------------------------
xml_ok() {
    f="$1"
    if [ ! -f "$f" ]; then
        echo "[A17Enhancer] ERRO FATAL: XML não encontrado: $f" >&2
        exit 1
    fi
    # Valida a tag de fechamento somente nos XMLs da família SecFloatingFeatureSet.
    if grep -q 'SecFloatingFeatureSet' "$f"; then
        if ! grep -q '</SecFloatingFeatureSet>' "$f"; then
            echo "[A17Enhancer] ERRO FATAL: tag de fechamento </SecFloatingFeatureSet> ausente em: $f" >&2
            exit 1
        fi
    fi
}

is_mounted() {
    mount 2>/dev/null | grep -q " $1 "
}

bind_mount() {
    src="$1"
    dst="$2"
    if [ ! -f "$src" ]; then
        echo "[A17Enhancer] ERRO FATAL: patch não encontrado: $src" >&2
        exit 1
    fi
    case "$src" in
        *.xml) xml_ok "$src" ;;
    esac
    if is_mounted "$dst"; then
        echo "[A17Enhancer] Bind já aplicado: $dst"
        return 0
    fi
    if mount --bind "$src" "$dst"; then
        echo "[A17Enhancer] Bind aplicado: $dst"
    else
        echo "[A17Enhancer] ERRO FATAL: bind mount falhou: $src -> $dst" >&2
        exit 1
    fi
}

apply_manifest() {
    manifest="$1"
    [ -f "$manifest" ] || return 0
    while IFS='|' read -r src dst; do
        [ -z "$src" ] && continue
        bind_mount "$src" "$dst"
    done < "$manifest"
}

# ---------------------------------------------------------------------------
# Helpers de configuração
# ---------------------------------------------------------------------------
get_cfg() {
    k="$1"
    [ -f "$CONFIG_FILE" ] || return 0
    grep -E "^${k}=" "$CONFIG_FILE" 2>/dev/null | tail -1 | cut -d= -f2- | sed -e 's/^"//' -e 's/"$//'
}

load_config() {
    [ -f "$CONFIG_FILE" ] && . "$CONFIG_FILE"
}

apply_config_props() {
    [ -f "$CONFIG_FILE" ] || return 0
    while IFS='=' read -r k v; do
        case "$k" in
            ''|'#'*) continue ;;
        esac
        v=$(printf '%s' "$v" | sed -e 's/^"//' -e 's/"$//')
        setprop "$k" "$v" 2>/dev/null || true
    done < "$CONFIG_FILE"
}

# ---------------------------------------------------------------------------
# Spoofer de modelo nativo: altera apenas ro.product.* (não toca em
# ro.build.fingerprint, preservando o Play Integrity).
# ---------------------------------------------------------------------------
apply_model_spoof() {
    case "${MODEL:-}" in
        "Desativado (A175F)")
            setprop ro.product.model "Galaxy A17"
            setprop ro.product.vendor.model "Galaxy A17"
            setprop ro.product.odm.model "Galaxy A17"
            setprop ro.product.system.model "Galaxy A17"
            setprop ro.product.device "a175f"
            setprop ro.product.vendor.device "a175f"
            ;;
        "Galaxy S26 Ultra (SM-S948B)")
            setprop ro.product.model "Galaxy S26 Ultra"
            setprop ro.product.vendor.model "Galaxy S26 Ultra"
            setprop ro.product.odm.model "Galaxy S26 Ultra"
            setprop ro.product.system.model "Galaxy S26 Ultra"
            setprop ro.product.device "s948b"
            setprop ro.product.vendor.device "s948b"
            ;;
        "Galaxy S26+ (SM-S946B)")
            setprop ro.product.model "Galaxy S26+"
            setprop ro.product.vendor.model "Galaxy S26+"
            setprop ro.product.odm.model "Galaxy S26+"
            setprop ro.product.system.model "Galaxy S26+"
            setprop ro.product.device "s946b"
            setprop ro.product.vendor.device "s946b"
            ;;
        "Galaxy S26 (SM-S941B)")
            setprop ro.product.model "Galaxy S26"
            setprop ro.product.vendor.model "Galaxy S26"
            setprop ro.product.odm.model "Galaxy S26"
            setprop ro.product.system.model "Galaxy S26"
            setprop ro.product.device "s941b"
            setprop ro.product.vendor.device "s941b"
            ;;
        "Galaxy S25 Ultra (SM-S938B)")
            setprop ro.product.model "Galaxy S25 Ultra"
            setprop ro.product.vendor.model "Galaxy S25 Ultra"
            setprop ro.product.odm.model "Galaxy S25 Ultra"
            setprop ro.product.system.model "Galaxy S25 Ultra"
            setprop ro.product.device "s938b"
            setprop ro.product.vendor.device "s938b"
            ;;
        "Galaxy S24 Ultra (SM-S928B)")
            setprop ro.product.model "Galaxy S24 Ultra"
            setprop ro.product.vendor.model "Galaxy S24 Ultra"
            setprop ro.product.odm.model "Galaxy S24 Ultra"
            setprop ro.product.system.model "Galaxy S24 Ultra"
            setprop ro.product.device "s928b"
            setprop ro.product.vendor.device "s928b"
            ;;
    esac
}

# ---------------------------------------------------------------------------
# Densidade da tela (wm density), apenas quando um DPI alternativo é escolhido.
# ---------------------------------------------------------------------------
apply_dpi() {
    case "${DPI:-Padrão}" in
        "Padrão") ;;
        "420 DPI (Flagship)") wm density 420dpi 2>/dev/null || true ;;
        "390 DPI (Compacto)") wm density 390dpi 2>/dev/null || true ;;
    esac
}

# ---------------------------------------------------------------------------
# ZRAM: tamanho (em MB) e algoritmo forçado (zstd).
# ---------------------------------------------------------------------------
apply_zram() {
    size="${ZRAM_SIZE_MB:-0}"
    algo="${ZRAM_ALGO:-zstd}"
    case "$size" in
        ''|*[!0-9]*) return 0 ;;
    esac
    if [ "$size" -gt 0 ]; then
        echo "$size" > /sys/module/zram/parameters/size 2>/dev/null || true
        echo "$algo" > /sys/module/zram/parameters/algorithm 2>/dev/null || true
    fi
}

# ---------------------------------------------------------------------------
# vm.swappiness (padrão 60 quando desativado RAM Plus / ZRAM customizado)
# ---------------------------------------------------------------------------
apply_swappiness() {
    v="$(get_cfg vm.swappiness)"
    [ -z "$v" ] && v="60"
    echo "$v" > /proc/sys/vm/swappiness 2>/dev/null || true
}

# ---------------------------------------------------------------------------
# Desativar RAM Plus (persist.sys.ramplus.enable=false)
# ---------------------------------------------------------------------------
apply_ramplus() {
    v="$(get_cfg persist.sys.ramplus.enable)"
    if [ "$v" = "false" ]; then
        setprop persist.sys.ramplus.enable false 2>/dev/null || true
    fi
}

# ---------------------------------------------------------------------------
# Fail-safe: pré-validação de TODOS os XMLs que serão bindados,
# antes de aplicar qualquer bind mount.
# ---------------------------------------------------------------------------
prevalidate_binds() {
    sources=""
    if [ "$(get_cfg AUDIO_DUAL_SPEAKER)" = "TRUE" ]; then
        sources="$sources $PATCH_DIR/audio_dual_speaker.xml"
    fi
    if [ "$(get_cfg S26_IDENTITY)" = "TRUE" ] && [ -f "$PATCH_DIR/visual_bind" ]; then
        sources="$sources $(grep -v '^#' "$PATCH_DIR/visual_bind" | cut -d'|' -f1)"
    fi
    for src in $sources; do
        case "$src" in
            *.xml) xml_ok "$src" ;;
        esac
    done
}

# ---------------------------------------------------------------------------
# Bind mounts (idempotentes), aplicados somente quando os toggles estiverem ativos:
#   [41] Som Estéreo Dual Speaker Seguro
#   [88] Bloqueador de anúncios nativo via /etc/hosts
#   [93,94,95] Identidade Visual/Sonora S26 Ultra (fontes, toques e boot animation .qmg)
# ---------------------------------------------------------------------------
apply_binds() {
    # [41] Som Estéreo Dual Speaker Seguro
    if [ "$(get_cfg AUDIO_DUAL_SPEAKER)" = "TRUE" ]; then
        bind_mount "$PATCH_DIR/audio_dual_speaker.xml" "/vendor/etc/audio/mixer_paths.xml"
    fi

    # [88] Bloqueador de anúncios nativo via /etc/hosts
    if [ "$(get_cfg HOSTS_BLOCKER)" = "TRUE" ]; then
        bind_mount "$PATCH_DIR/hosts" "/etc/hosts"
    fi

    # [93,94,95] Identidade Visual/Sonora S26 Ultra
    if [ "$(get_cfg S26_IDENTITY)" = "TRUE" ]; then
        apply_manifest "$PATCH_DIR/visual_bind"
    fi
}

# ---------------------------------------------------------------------------
# Fluxo principal
# ---------------------------------------------------------------------------
main() {
    load_config
    apply_config_props
    apply_model_spoof
    apply_dpi
    apply_zram
    apply_swappiness
    apply_ramplus

    # Fail-safe: valida os XMLs ANTES de montar qualquer bind.
    prevalidate_binds

    apply_binds

    echo "[A17Enhancer] v2.0 aplicado com sucesso."
}

main "$@"
