#!/bin/sh
# GalaxyA17-Enhancer v2.0 - post-fs-data.sh
# Motor POSIX sh (Magisk / KernelSU / DFRoot).
# Systemless estrito: nenhuma modificação em /system ou /vendor;
# apenas mount --bind idempotente (com chmod 0644 e chcon --reference).
# Compatível com Temp Root (DFRoot) e Soft Reboot (setprop ctl.restart zygote).

CONFIG_FILE="/sdcard/A17_Enhancer/config.env"
PATCH_DIR="/sdcard/A17_Enhancer/patches"
LOG_FILE="/sdcard/A17_Enhancer/enhancer.log"

# Conflito com módulo antigo: desativar e remover bind mounts duplicados
# antes de aplicar os bind mounts da v2.0.
if [ -d /data/adb/modules/a17_highend ]; then
    touch /data/adb/modules/a17_highend/disable 2>/dev/null || true
fi
for target in /vendor/etc/floating_feature.xml /system/etc/floating_feature.xml; do
    if grep -q " $target " /proc/mounts 2>/dev/null; then
        umount -l "$target" 2>/dev/null || true
    fi
done

# ---------------------------------------------------------------------------
# log / die
# ---------------------------------------------------------------------------
log() {
    echo "[A17Enhancer] $*" >> "$LOG_FILE" 2>/dev/null || echo "[A17Enhancer] $*"
}

die() {
    echo "[A17Enhancer] ERRO FATAL: $*" >&2
    exit 1
}

# ---------------------------------------------------------------------------
# bind mount idempotente + chmod 0644 + preservação de contexto SELinux
# ---------------------------------------------------------------------------
is_mounted() {
    grep -q " $1 " /proc/mounts 2>/dev/null
}

bind_mount() {
    src="$1"; dst="$2"
    [ -f "$src" ] || die "patch não encontrado: $src"
    chmod 0644 "$src" 2>/dev/null || true
    if command -v chcon >/dev/null 2>&1; then
        chcon --reference="$dst" "$src" 2>/dev/null || true
    fi
    if is_mounted "$dst"; then
        log "Bind já aplicado: $dst"
        return 0
    fi
    mount --bind "$src" "$dst" || die "bind mount falhou: $src -> $dst"
    log "Bind aplicado: $dst"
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

# ---------------------------------------------------------------------------
# Aplica as demais propriedades do config.env (setprop).
# (As flags SEC_FLOATING_FEATURE_* são aplicadas via XML; MODEL/DPI/ZRAM
#  são tratadas especificamente.)
# ---------------------------------------------------------------------------
apply_config_props() {
    [ -f "$CONFIG_FILE" ] || return 0
    while IFS='=' read -r k v; do
        case "$k" in
            ''|'#'*) continue ;;
        esac
        case "$k" in
            SEC_FLOATING_FEATURE_*|MODEL|DPI|ZRAM_SIZE_MB|ZRAM_ALGO) continue ;;
        esac
        v=$(printf '%s' "$v" | sed -e 's/^"//' -e 's/"$//')
        setprop "$k" "$v" 2>/dev/null || true
    done < "$CONFIG_FILE"
}

# ---------------------------------------------------------------------------
# Spoofer nativo via resetprop (SEM LSPosed, SEM alterar ro.build.fingerprint)
# ---------------------------------------------------------------------------
resetprop_spoof() {
    case "${MODEL:-}" in
        "Desativado (A175F)")
            resetprop ro.product.model "SM-A175F"
            resetprop ro.product.vendor.model "SM-A175F"
            resetprop ro.product.odm.model "SM-A175F"
            resetprop ro.product.system.model "SM-A175F"
            resetprop ro.product.device "a175f"
            resetprop ro.product.vendor.device "a175f"
            resetprop ro.product.vendor.marketname "Galaxy A17"
            ;;
        "Galaxy S26 Ultra (SM-S948B)")
            resetprop ro.product.model "SM-S948B"
            resetprop ro.product.vendor.model "SM-S948B"
            resetprop ro.product.odm.model "SM-S948B"
            resetprop ro.product.system.model "SM-S948B"
            resetprop ro.product.device "e3q"
            resetprop ro.product.vendor.device "e3q"
            resetprop ro.product.vendor.marketname "Galaxy S26 Ultra"
            ;;
        "Galaxy S26+ (SM-S946B)")
            resetprop ro.product.model "SM-S946B"
            resetprop ro.product.vendor.model "SM-S946B"
            resetprop ro.product.odm.model "SM-S946B"
            resetprop ro.product.system.model "SM-S946B"
            resetprop ro.product.device "e2q"
            resetprop ro.product.vendor.device "e2q"
            resetprop ro.product.vendor.marketname "Galaxy S26+"
            ;;
        "Galaxy S26 (SM-S941B)")
            resetprop ro.product.model "SM-S941B"
            resetprop ro.product.vendor.model "SM-S941B"
            resetprop ro.product.odm.model "SM-S941B"
            resetprop ro.product.system.model "SM-S941B"
            resetprop ro.product.device "e1q"
            resetprop ro.product.vendor.device "e1q"
            resetprop ro.product.vendor.marketname "Galaxy S26"
            ;;
        "Galaxy S25 Ultra (SM-S938B)")
            resetprop ro.product.model "SM-S938B"
            resetprop ro.product.vendor.model "SM-S938B"
            resetprop ro.product.odm.model "SM-S938B"
            resetprop ro.product.system.model "SM-S938B"
            resetprop ro.product.device "pa3q"
            resetprop ro.product.vendor.device "pa3q"
            resetprop ro.product.vendor.marketname "Galaxy S25 Ultra"
            ;;
        "Galaxy S24 Ultra (SM-S928B)")
            resetprop ro.product.model "SM-S928B"
            resetprop ro.product.vendor.model "SM-S928B"
            resetprop ro.product.odm.model "SM-S928B"
            resetprop ro.product.system.model "SM-S928B"
            resetprop ro.product.device "e3s"
            resetprop ro.product.vendor.device "e3s"
            resetprop ro.product.vendor.marketname "Galaxy S24 Ultra"
            ;;
    esac
}

# ---------------------------------------------------------------------------
# Densidade: apenas o número inteiro (420 ou 390) ou reset
# ---------------------------------------------------------------------------
apply_dpi() {
    case "${DPI:-Padrão}" in
        "Padrão") wm density reset 2>/dev/null || true ;;
        "420 DPI (Flagship)") wm density 420 2>/dev/null || true ;;
        "390 DPI (Compacto)") wm density 390 2>/dev/null || true ;;
    esac
}

# ---------------------------------------------------------------------------
# ZRAM Inteligente via sysfs real (/sys/block/zram0) e swapon
# ---------------------------------------------------------------------------
apply_zram() {
    size="${ZRAM_SIZE_MB:-0}"
    case "$size" in
        ''|*[!0-9]*) return 0 ;;
    esac
    [ "$size" -gt 0 ] || return 0
    if command -v swapoff >/dev/null 2>&1; then swapoff /dev/block/zram0 2>/dev/null || true; fi
    echo 1 > /sys/block/zram0/reset 2>/dev/null || true
    echo zstd > /sys/block/zram0/comp_algorithm 2>/dev/null || true
    echo $((size * 1048576)) > /sys/block/zram0/disksize 2>/dev/null || true
    if command -v mkswap >/dev/null 2>&1; then mkswap /dev/block/zram0 2>/dev/null || true; fi
    if command -v swapon >/dev/null 2>&1; then swapon /dev/block/zram0 -p 32758 2>/dev/null || true; fi
}

# ---------------------------------------------------------------------------
# vm.swappiness (padrão 60)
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
# floating_feature.xml: cópia + injeção/substituição das tags SEC_FLOATING_FEATURE_*
# e fail-safe (tag de fechamento </SecFloatingFeatureSet>)
# ---------------------------------------------------------------------------
find_floating_xml() {
    for c in /system/etc/floating_feature.xml /vendor/etc/floating_feature.xml; do
        [ -f "$c" ] && { echo "$c"; return 0; }
    done
    return 1
}

ensure_xml_patch() {
    XML_SRC=""
    XML_DST=""
    xml_src="$(find_floating_xml)" || die "floating_feature.xml não encontrado em /system/etc ou /vendor/etc"
    XML_SRC="$xml_src"
    XML_DST="$PATCH_DIR/floating_feature.xml"
    cp -f "$xml_src" "$XML_DST" || die "falha ao copiar $xml_src"
    # injeta/substitui todas as flags SEC_FLOATING_FEATURE_* do config.env
    while IFS='=' read -r key value; do
        case "$key" in
            SEC_FLOATING_FEATURE_*)
                value=$(printf '%s' "$value" | sed -e 's/^"//' -e 's/"$//')
                if grep -q "<$key>" "$XML_DST"; then
                    sed -i "s|<$key>[^<]*</$key>|<$key>$value</$key>|" "$XML_DST"
                else
                    awk -v line="<$key>$value</$key>" '
                        !done && /<\/SecFloatingFeatureSet>/ { print line; done=1 }
                        { print }
                    ' "$XML_DST" > "$XML_DST.tmp" && mv "$XML_DST.tmp" "$XML_DST"
                fi
                ;;
        esac
    done < "$CONFIG_FILE"
    # fail-safe: valida a tag de fechamento
    if ! grep -q '</SecFloatingFeatureSet>' "$XML_DST"; then
        die "tag de fechamento </SecFloatingFeatureSet> ausente em $XML_DST"
    fi
    log "Patch de floating_feature.xml criado: $XML_DST"
}

# ---------------------------------------------------------------------------
# Auto-criação de patches
# ---------------------------------------------------------------------------
ensure_hosts_patch() {
    dst="$PATCH_DIR/hosts"
    [ -f "$dst" ] && return 0
    src="/system/etc/hosts"
    [ -f "$src" ] || die "hosts original não encontrado em /system/etc/hosts"
    cp -f "$src" "$dst"
    cat >> "$dst" <<'EOF'
# BEGIN A17 Enhancer telemetry block
0.0.0.0 ads.samsung.com
0.0.0.0 dl.google.com
0.0.0.0 connectivitycheck.gstatic.com
0.0.0.0 android.googleapis.com
# END A17 Enhancer telemetry block
EOF
    log "Patch de hosts criado: $dst"
}

ensure_visual_bind() {
    dst="$PATCH_DIR/visual_bind"
    [ -f "$dst" ] && return 0
    cat > "$dst" <<'EOF'
# visual_bind - linhas "src|dst" para bind mounts de fontes, toques e boot animation .qmg
# Exemplo:
# /sdcard/A17_Enhancer/patches/fonts/Roboto-Regular.ttf|/vendor/system/framework/res/font/Roboto-Regular.ttf
# /sdcard/A17_Enhancer/patches/sounds/touch/Robinhood.ttf|/vendor/system/framework/res/raw/Robinhood.ttf
# /sdcard/A17_Enhancer/patches/boot/com.samsung.android.boot.qmg|/system/media/.../boot.qmg
EOF
    log "visual_bind modelo criado: $dst"
}

# ---------------------------------------------------------------------------
# Bind mounts
# ---------------------------------------------------------------------------
apply_manifest() {
    manifest="$1"
    [ -f "$manifest" ] || return 0
    while IFS='|' read -r src dst; do
        [ -z "$src" ] && continue
        bind_mount "$src" "$dst"
    done < "$manifest"
}

apply_binds() {
    # [41] Som Estéreo Dual Speaker Seguro
    if [ "$(get_cfg AUDIO_DUAL_SPEAKER)" = "TRUE" ]; then
        target_file=""
        [ -f "$PATCH_DIR/audio_target.path" ] && target_file="$(cat "$PATCH_DIR/audio_target.path")"
        [ -n "$target_file" ] || die "caminho do mixer não encontrado em $PATCH_DIR/audio_target.path"
        bind_mount "$PATCH_DIR/audio_dual_speaker.xml" "$target_file"
    fi

    # [88] Bloqueador de anúncios nativo via /etc/hosts
    if [ "$(get_cfg HOSTS_BLOCKER)" = "TRUE" ]; then
        ensure_hosts_patch
        bind_mount "$PATCH_DIR/hosts" "/system/etc/hosts"
    fi

    # [93,94,95] Identidade Visual/Sonora S26 Ultra
    if [ "$(get_cfg S26_IDENTITY)" = "TRUE" ]; then
        ensure_visual_bind
        apply_manifest "$PATCH_DIR/visual_bind"
    fi
}

# ---------------------------------------------------------------------------
# Fluxo principal
# ---------------------------------------------------------------------------
main() {
    load_config
    apply_config_props

    resetprop_spoof
    apply_dpi
    apply_zram
    apply_swappiness
    apply_ramplus

    # floating_feature.xml: injeta flags SEC_FLOATING_FEATURE_* e valida fail-safe
    if [ -f "$CONFIG_FILE" ] && grep -qE '^SEC_FLOATING_FEATURE_' "$CONFIG_FILE" 2>/dev/null; then
        ensure_xml_patch
        bind_mount "$XML_DST" "$XML_SRC"
    fi

    apply_binds

    log "v2.0 aplicado com sucesso."
}

main "$@"
