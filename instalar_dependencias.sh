#!/usr/bin/env bash
# Dependencias de ejecución para el binario de Stellar PDF en sistemas APT.
set -euo pipefail

if ! command -v dpkg-query >/dev/null || ! command -v apt-get >/dev/null; then
    echo "Error: este script requiere Debian, Ubuntu, Linux Mint u otro sistema con APT." >&2
    exit 1
fi

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
binary="${STELLAR_PDF_BINARIO:-$script_dir/build/StellarPDF}"
qt_min="6.10"
if [[ -f "$binary" ]] && command -v objdump >/dev/null; then
    detected="$(objdump -T "$binary" 2>/dev/null | grep -oE 'Qt_6\.[0-9]+' | sed 's/Qt_//' | sort -Vu | tail -n 1 || true)"
    if [[ -n "$detected" ]] && dpkg --compare-versions "$detected" gt "$qt_min"; then
        qt_min="$detected"
    fi
fi

# Cada entrada puede incluir nombres alternativos usados por distintas versiones.
groups=(
    "libqt6core6t64|libqt6core6"
    "libqt6gui6|libqt6gui6t64"
    "libqt6widgets6|libqt6widgets6t64"
    "libqt6printsupport6|libqt6printsupport6t64"
    "libqt6qml6|libqt6qml6t64"
    "libqt6quick6|libqt6quick6t64"
    "libqt6pdf6|libqt6pdf6t64"
    "libpoppler-qt6-3t64|libpoppler-qt6-3"
    "qml6-module-qtquick"
    "qml6-module-qtquick-controls"
    "qml6-module-qtquick-layouts"
    "qml6-module-qtquick-templates"
    "qml6-module-qtquick-window"
    "qml6-module-qtquick-shapes"
    "qml6-module-qtqml-workerscript"
    "qml6-module-qtquick-pdf|qml6-module-qtpdf"
    "qt6-svg-plugins"
)
if [[ "${XDG_SESSION_TYPE:-}" == "wayland" || -n "${WAYLAND_DISPLAY:-}" ]]; then
    groups+=("qt6-wayland")
fi

installed() {
    local status version
    status="$(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null || true)"
    [[ "$status" == installed ]] || return 1
    # El núcleo de Qt determina la versión mínima del binario.
    if [[ "$1" == libqt6core6* ]]; then
        version="$(dpkg-query -W -f='${Version}' "$1" 2>/dev/null)"
        dpkg --compare-versions "$version" ge "$qt_min" || return 1
    fi
}

missing_groups=()
for group in "${groups[@]}"; do
    IFS='|' read -r -a alternatives <<< "$group"
    found=false
    for package in "${alternatives[@]}"; do
        if installed "$package"; then
            found=true
            break
        fi
    done
    if [[ "$found" == false ]]; then
        missing_groups+=("$group")
    fi
done

if ((${#missing_groups[@]} == 0)); then
    echo "Las dependencias de Stellar PDF ya están instaladas. No se instalará nada."
else
    echo "Faltan dependencias o la versión de Qt es anterior a $qt_min:"
    printf '  %s\n' "${missing_groups[@]}"
    if ((EUID == 0)); then
        admin=()
    elif command -v sudo >/dev/null; then
        admin=(sudo)
    else
        echo "Error: se necesita sudo o ejecutar el script como administrador." >&2
        exit 1
    fi

    "${admin[@]}" apt-get update
    packages=()
    for group in "${missing_groups[@]}"; do
        IFS='|' read -r -a alternatives <<< "$group"
        selected=""
        for package in "${alternatives[@]}"; do
            candidate="$(apt-cache policy "$package" | awk '/Candidate:/ {print $2; exit}')"
            if [[ -n "$candidate" && "$candidate" != "(none)" ]]; then
                if [[ "$package" == libqt6core6* ]] && ! dpkg --compare-versions "$candidate" ge "$qt_min"; then
                    continue
                fi
                selected="$package"
                break
            fi
        done
        if [[ -z "$selected" ]]; then
            echo "Error: no hay un paquete compatible para $group en los repositorios." >&2
            echo "Puede ser necesario usar una distribución más reciente o recompilar en el sistema de destino." >&2
            exit 1
        fi
        packages+=("$selected")
    done
    printf 'Se instalarán: %s\n' "${packages[*]}"
    "${admin[@]}" apt-get install "${packages[@]}"
fi

if [[ -f "$binary" ]]; then
    if ! output="$(ldd "$binary" 2>&1)" || grep -q 'not found\|version .* not found' <<< "$output"; then
        echo "Advertencia: el binario todavía tiene bibliotecas incompatibles o ausentes:" >&2
        printf '%s\n' "$output" >&2
        echo "Compile Stellar PDF en este sistema para evitar incompatibilidades." >&2
        exit 1
    fi
    echo "Bibliotecas dinámicas del binario verificadas: $binary"
else
    echo "Nota: no se encontró el binario en $binary; no se pudo verificar con ldd."
    echo "Para indicar otra ubicación, use STELLAR_PDF_BINARIO=/ruta/StellarPDF."
fi
