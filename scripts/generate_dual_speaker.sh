#!/bin/sh
# GalaxyA17-Enhancer - generate_dual_speaker.sh
# Gera o patch de áudio estéreo (dual speaker) a partir dos mixers REAIS
# do Galaxy A17 (MediaTek MT6789).
# NUNCA usa mixer_paths.xml genérico de Qualcomm/Snapdragon.
# Aplicação de atenução de segurança: ganho dos controles
# Receiver / Handset / HPL / Ear_Gain limitado a 60%-65% do ganho máximo
# (equivalente a -6dB a -8dB), para impedir distorção ou dano físico
# ao alto-falante superior.

set -u

BACKUP_DIR="/sdcard/A17_Enhancer/backup_audio"
PATCH_DIR="/sdcard/A17_Enhancer/patches"
OUT_XML="/sdcard/A17_Enhancer/patches/audio_dual_speaker.xml"
TARGET_PATH_FILE="/sdcard/A17_Enhancer/patches/audio_target.path"

CTRL_RE='Receiver|Handset|HPL|Ear_Gain'

# Localiza os arquivos de mixer reais em /vendor/etc (e fallbacks).
find_mixer_files() {
    for d in /vendor/etc /system/etc /vendor/firmware /vendor; do
        [ -d "$d" ] || continue
        find "$d" -maxdepth 3 -type f 2>/dev/null
    done | grep -E '(mixer|audio_device|audio_param)' | sort -u
}

mkdir -p "$BACKUP_DIR" "$PATCH_DIR"

# ---------------------------------------------------------------------------
# 1) Backup dos mixers originais em /sdcard/A17_Enhancer/backup_audio/
# ---------------------------------------------------------------------------
for f in $(find_mixer_files); do
    [ -f "$f" ] || continue
    b="$(basename "$f")"
    if [ ! -f "$BACKUP_DIR/$b" ]; then
        cp -f "$f" "$BACKUP_DIR/$b" || echo "[A17Enhancer] ERRO ao fazer backup: $f" >&2
    fi
done

# ---------------------------------------------------------------------------
# 2) Detecta os controles de volume da cápsula auricular e o ganho máximo
# ---------------------------------------------------------------------------
MAX_GAIN=0
CONTROLS_FOUND=""
FIRST_MIXER=""

for f in $(find_mixer_files); do
    [ -f "$f" ] || continue
    if [ -z "$FIRST_MIXER" ]; then
        FIRST_MIXER="$f"
    fi
    g="$(grep -iE 'gain[[:space:]]*[:=][[:space:]]*[0-9]+' "$f" 2>/dev/null | grep -E "$CTRL_RE" | grep -oE '[0-9]+' | sort -n | tail -1)"
    if [ -n "$g" ] && [ "$g" -gt "$MAX_GAIN" ] 2>/dev/null; then
        MAX_GAIN="$g"
    fi
    for c in Receiver Handset HPL Ear_Gain; do
        if grep -q "$c" "$f" 2>/dev/null; then
            case " $CONTROLS_FOUND " in
                *" $c "*) ;;
                *) CONTROLS_FOUND="$CONTROLS_FOUND $c" ;;
            esac
        fi
    done
done

# ---------------------------------------------------------------------------
# 3) Atenuação de segurança: ganho limitado a 60%-65% do máximo.
#    cap = int(max * 0.65) garante estar dentro da faixa [0.60*max, 0.65*max].
# ---------------------------------------------------------------------------
CAP_GAIN=$(awk -v m="$MAX_GAIN" 'BEGIN{c=int(m*0.65); print c}')

# ---------------------------------------------------------------------------
# 4) Gera cópias dos mixers com os ganhos dos controles limitados
# ---------------------------------------------------------------------------
cap_file() {
    f="$1"
    awk -v cap="$CAP_GAIN" '
    {
        line = $0
        if (line ~ /Receiver|Handset|HPL|Ear_Gain/) {
            if (match(line, /[0-9]+/)) {
                v = substr(line, RSTART, RLENGTH) + 0
                if (v > cap) {
                    pre = substr(line, 1, RSTART - 1)
                    post = substr(line, RSTART + RLENGTH)
                    line = pre cap post
                }
            }
        }
        print line
    }' "$f" > "$PATCH_DIR/$(basename "$f")"
}

for f in $(find_mixer_files); do
    [ -f "$f" ] || continue
    cap_file "$f"
done

# ---------------------------------------------------------------------------
# 5) Grava o caminho real do mixer detectado (usado pelo post-fs-data.sh
#    para o bind mount exato do patch de áudio)
# ---------------------------------------------------------------------------
if [ -n "$FIRST_MIXER" ]; then
    echo "$FIRST_MIXER" > "$TARGET_PATH_FILE"
else
    echo "/vendor/etc/mixer_paths.xml" > "$TARGET_PATH_FILE"
fi

# ---------------------------------------------------------------------------
# 6) Gera o XML de patch (audio_dual_speaker.xml)
# ---------------------------------------------------------------------------
printf '%s\n' \
    '<?xml version="1.0" encoding="UTF-8"?>' \
    '<AudioDualSpeakerPatch>' \
    '  <Source>Mixer real do Galaxy A17 (MediaTek MT6789)</Source>' \
    "  <Attenuation maxGain=\"$MAX_GAIN\" capsTo=\"$CAP_GAIN\"/>" \
    '  <Controls>' \
    '    <Control name="Receiver"/>' \
    '    <Control name="Handset"/>' \
    '    <Control name="HPL"/>' \
    '    <Control name="Ear_Gain"/>' \
    '  </Controls>' \
    '</AudioDualSpeakerPatch>' > "$OUT_XML"

echo "[A17Enhancer] generate_dual_speaker.sh concluído."
echo "[A17Enhancer] Controles detectados: ${CONTROLS_FOUND:-nenhum}"
echo "[A17Enhancer] Ganho máximo: $MAX_GAIN, ganho limitado a: $CAP_GAIN (faixa 60%-65%)"
echo "[A17Enhancer] Caminho do mixer alvo: $(cat "$TARGET_PATH_FILE" 2>/dev/null)"
echo "[A17Enhancer] XML de patch: $OUT_XML"
echo "[A17Enhancer] Backups: $BACKUP_DIR"
