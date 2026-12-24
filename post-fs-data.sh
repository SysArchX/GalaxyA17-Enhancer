#!/system/bin/sh
# Galaxy A17 High-End Animations
# Adaptado para Galaxy A17 (Helio G99 / Mali-G57 MC2, Android 15 / One UI 8+)
#
# Estratégia systemless:
# 1) Localiza o floating_feature.xml em /system/vendor/etc/, /vendor/etc/ ou /system/etc/
# 2) Copia o original para $MODDIR + caminho original, aplica os patches na cópia
# 3) Valida a cópia; se algo falhar, ela é removida (fail-safe -> stock)
# 4) Bind mount da cópia sobre o arquivo original (também fica disponível em
#    $MODDIR/system/etc/... para o magic mount do Magisk/KernelSU)

MODDIR=${0%/*}

ORIG_PATHS="/system/vendor/etc/floating_feature.xml /vendor/etc/floating_feature.xml /system/etc/floating_feature.xml"

# Insere uma linha XML antes da tag de fechamento da raiz
# (<SecFloatingFeatureSet>...</SecFloatingFeatureSet>).
insert_xml_line() {
    key="$1"
    value="$2"
    tmp="$TARGET_FILE.tmp"
    while IFS= read -r line || [ -n "$line" ]; do
        case "$line" in
            *"</SecFloatingFeatureSet>"*)
                printf '  <%s>%s</%s>\n' "$key" "$value" "$key"
                ;;
        esac
        printf '%s\n' "$line"
    done < "$TARGET_FILE" > "$tmp"
    mv "$tmp" "$TARGET_FILE"
}

# Aplica um flag XML: se a tag já existe, atualiza o valor; caso não
# exista, insere a tag antes do fechamento da raiz SecFloatingFeatureSet.
set_flag() {
    key="$1"
    value="$2"
    if grep -q "<$key>" "$TARGET_FILE"; then
        sed -i "s|<$key>[^<]*|<$key>$value|" "$TARGET_FILE"
    else
        insert_xml_line "$key" "$value"
    fi
}

patch_one() {
    path="$1"
    TARGET_FILE="$MODDIR$path"
    mkdir -p "$(dirname "$TARGET_FILE")"
    cp -f "$path" "$TARGET_FILE"
    chmod 644 "$TARGET_FILE"

    # 1) Animações de launcher de estilo "HighEnd" (transições elásticas do launcher)
    set_flag SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE HighEnd

    # 2) Modo de alta performance / resposta aprimorada da CPU
    # (Helio G99 possui núcleos de performance: Cortex-A76 @ 2.2GHz)
    set_flag SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE TRUE
    set_flag SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS TRUE

    # 3) Validação fail-safe: se algo não foi aplicado corretamente,
    # remove a cópia para restaurar o stock (evita SystemUI crash).
    OK=1
    for key in SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE \
               SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE \
               SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS; do
        grep -q "<$key>" "$TARGET_FILE" || OK=0
    done
    grep -q "<SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE>HighEnd<" "$TARGET_FILE" || OK=0

    if [ "$OK" -ne 1 ]; then
        rm -f "$TARGET_FILE"
        return 0
    fi

    # Bind mount da cópia sobre o arquivo original.
    mount --bind "$TARGET_FILE" "$path" 2>/dev/null || true
}

for path in $ORIG_PATHS; do
    if [ -f "$path" ]; then
        patch_one "$path"
    fi
done
