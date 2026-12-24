# Galaxy A17 High-End Animations (One UI 8 / Android 15)

Módulo **systemless** (compatível com **Magisk / KernelSU / APatch / Temp Root**) que habilita as animações de launcher estilo "HighEnd" e o **modo de alta performance** no **Samsung Galaxy A17 4G** (SM-A175).

Hardware alvo (Galaxy A17 4G):

- SoC: MediaTek **Helio G99** (MT6789) — 2x Cortex-A76 @ 2.2GHz + 6x Cortex-A55 @ 2.0GHz
- GPU: **Mali-G57 MC2** (2 cores, 1GHz) — GPU fraca, por isso o módulo **não** força parâmetros de blur pesados (evita *frame drops* e lag)
- RAM: 8GB (LPDDR4X)
- Display: 6.7" AMOLED, 2340x1080, 90Hz
- Android 15 com One UI 8 (o `floating_feature.xml` costuma estar em `/system/etc/`)

---

## ✨ O que o módulo faz

1. **High-End launcher animations** — define `SEC_FLOATING_FEATURE_LAUNCHER_CONFIG_ANIMATION_TYPE` para `HighEnd`, desbloqueando as transições elásticas do launcher (abertura/fechamento de apps, gesture navigation).
2. **High Performance Mode** — garante:
   - `SEC_FLOATING_FEATURE_COMMON_SUPPORT_HIGH_PERFORMANCE_MODE=TRUE`
   - `SEC_FLOATING_FEATURE_SYSTEM_SUPPORT_ENHANCED_CPU_RESPONSIVENESS=TRUE`
3. **Fail-safe** — o XML é copiado para `$MODDIR/system/etc/floating_feature.xml`, patchado e só então montado sobre o arquivo original. Se a validação falhar, a cópia é removida e o stock é mantido (nenhum crash de SystemUI/SSRM).

O script localiza o `floating_feature.xml` em `/system/vendor/etc/`, `/vendor/etc/` ou `/system/etc/`, aplica o patch na cópia e faz `mount --bind` da cópia sobre o arquivo original (também deixa a cópia em `$MODDIR/system/etc/...` para o magic mount do Magisk/KernelSU). O script é idempotente (pode rodar várias vezes).

---

## 📥 Opção 1: Instalação pelo Magisk (recomendado)

1. Abra o app **Magisk** (ou KernelSU) -> **Modules** -> **Install from storage**.
2. Selecione o arquivo **`A17_HighEnd_v1.0.zip`**.
3. Reinicie o celular (ou *Soft Reboot* se usar Temp Root).
4. *(Dica)* Aguarde 20–30s após o boot para o One UI Home reconstruir o shader cache e as animações ficarem totalmente suaves.

O ZIP já inclui `update-binary` + `updater-script`, então também serve para flash pelo recovery/TWRP.

---

## 📥 Opção 2: Como construir o ZIP (Termux / Linux)

```bash
cd /home/lazlabs/GalaxyA17-Enhancer
zip -r ../A17_HighEnd_v1.0.zip META-INF module.prop post-fs-data.sh README.md
```

Estrutura do módulo:

```
A17_HighEnd_v1.0.zip
├── META-INF/com/google/android/update-binary
├── META-INF/com/google/android/updater-script
├── module.prop
├── post-fs-data.sh
└── README.md
```

O `post-fs-data.sh` copia o `floating_feature.xml` original de `/system/etc/` (ou `/vendor/etc/`) para `$MODDIR/system/etc/floating_feature.xml`, aplica os patches e o Magisk faz o bind mount sobre o arquivo do sistema.

---

## ⚠️ Aviso

- Testado conceitualmente para Galaxy A17 4G (One UI 8 / Android 15).
- O GPU Mali-G57 MC2 é modesto: por isso o módulo **não** altera parâmetros de blur (nem live blur) — apenas as animações de launcher e flags de performance.
- Faça backup de `/system/etc/floating_feature.xml` antes de instalar (recomendado). Se o SystemUI reclamar, restaure o arquivo original.
