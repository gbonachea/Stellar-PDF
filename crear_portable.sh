#!/usr/bin/env bash
# Crea una carpeta relocatable a partir del binario y de la instalación Qt local.
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
binary="${STELLAR_PDF_BINARIO:-$root/build/StellarPDF}"
output="${1:-$root/dist/StellarPDF-portable}"
for command in qtpaths6 ldd readelf awk find cp; do
    command -v "$command" >/dev/null || { echo "Falta la herramienta: $command" >&2; exit 1; }
done
[[ -x "$binary" ]] || { echo "No existe un binario ejecutable: $binary" >&2; exit 1; }
[[ ! -e "$output" ]] || { echo "La ruta de salida ya existe; no se sobrescribirá: $output" >&2; exit 1; }

qml="$(qtpaths6 --query QT_INSTALL_QML)"
plugins="$(qtpaths6 --query QT_INSTALL_PLUGINS)"
[[ -d "$qml/QtQuick/Pdf" && -d "$plugins/platforms" ]] || {
    echo "Faltan los módulos o plugins Qt necesarios en $qml y $plugins." >&2
    exit 1
}
parent="$(dirname -- "$output")"
mkdir -p -- "$parent"
stage="$(mktemp -d "$parent/.stellar-portable.XXXXXXXX")"
trap 'if [[ -n "${stage:-}" && -d "$stage" ]]; then rm -rf -- "$stage"; fi' EXIT
mkdir -p "$stage"/{bin,lib,plugins,qml,licenses}
cp -L -- "$binary" "$stage/bin/StellarPDF"
chmod +x "$stage/bin/StellarPDF"

copy_notice() {
    command -v dpkg-query >/dev/null || return 0
    local source owner package
    source="$(readlink -f -- "$1")"
    owner="$(dpkg-query -S "$source" 2>/dev/null | head -n 1 || true)"
    package="${owner%%:*}"
    if [[ -n "$package" && -f "/usr/share/doc/$package/copyright" &&
          ! -e "$stage/licenses/$package-copyright" ]]; then
        cp "/usr/share/doc/$package/copyright" "$stage/licenses/$package-copyright"
    fi
}

# Módulos QML usados por el programa y por QtQuick.Pdf; no se requiere el SDK en destino.
mkdir -p "$stage/qml/QtQuick"
find "$qml/QtQuick" -maxdepth 1 -type f -exec cp -L -t "$stage/qml/QtQuick" {} +
for module in Controls Pdf Shapes Layouts Templates Window; do
    [[ -d "$qml/QtQuick/$module" ]] || { echo "Falta QtQuick/$module" >&2; exit 1; }
    cp -aL "$qml/QtQuick/$module" "$stage/qml/QtQuick/"
done
for module in QtQml QML QtCore; do
    [[ -d "$qml/$module" ]] || { echo "Falta el módulo QML $module" >&2; exit 1; }
    cp -aL "$qml/$module" "$stage/qml/"
done

# Solo plugins Qt, no plugins de KDE u otros fabricantes encontrados en el host.
copy_plugin() {
    local relative="$1"
    if [[ -f "$plugins/$relative" ]]; then
        mkdir -p "$stage/plugins/$(dirname "$relative")"
        cp -L "$plugins/$relative" "$stage/plugins/$relative"
        copy_notice "$plugins/$relative"
    fi
}
for plugin in \
    platforms/libqxcb.so platforms/libqwayland.so platforms/libqoffscreen.so \
    platforms/libqminimal.so \
    imageformats/libqpdf.so imageformats/libqsvg.so imageformats/libqjpeg.so imageformats/libqgif.so \
    iconengines/libqsvgicon.so printsupport/libcupsprintersupport.so \
    platforminputcontexts/libcomposeplatforminputcontextplugin.so \
    platforminputcontexts/libibusplatforminputcontextplugin.so \
    xcbglintegrations/libqxcb-glx-integration.so \
    xcbglintegrations/libqxcb-egl-integration.so \
    wayland-shell-integration/libxdg-shell.so \
    wayland-decoration-client/libbradient.so \
    wayland-graphics-integration-client/libqt-plugin-wayland-egl.so; do
    copy_plugin "$plugin"
done
[[ -f "$stage/plugins/platforms/libqxcb.so" || -f "$stage/plugins/platforms/libqwayland.so" ]] || {
    echo "No se encontró ningún plugin de plataforma X11 o Wayland." >&2
    exit 1
}
[[ -f "$stage/plugins/imageformats/libqpdf.so" ]] || {
    echo "No se encontró el plugin de imagen PDF de Qt (imageformats/libqpdf.so)." >&2
    exit 1
}

# ldd incluye dependencias transitivas. La libc, el cargador y las bibliotecas
# de despacho gráfico deben proceder del sistema anfitrión.
copy_deps() {
    local file="$1" report name path
    readelf -h "$file" >/dev/null 2>&1 || return 0
    if ! report="$(ldd "$file" 2>&1)"; then
        echo "No se pudieron resolver las dependencias de $file:" >&2
        echo "$report" >&2
        return 1
    fi
    if grep -q 'not found' <<< "$report"; then
        echo "Hay dependencias sin resolver para $file:" >&2
        echo "$report" >&2
        return 1
    fi
    while IFS=$'\t' read -r name path; do
        [[ -n "$name" && -f "$path" ]] || continue
        case "$name" in
            libc.so.*|libm.so.*|libpthread.so.*|libdl.so.*|librt.so.*|libresolv.so.*|libnss_*.so.*|libutil.so.*|ld-linux*|ld-musl*|\
            libGL.so.*|libGLX.so.*|libGLdispatch.so.*|libEGL.so.*|libOpenGL.so.*|libGLESv2.so.*|libvulkan.so.*)
                continue ;;
        esac
        if [[ ! -e "$stage/lib/$name" ]]; then
            cp -L -- "$path" "$stage/lib/$name"
            copy_notice "$path"
        fi
    done < <(awk '$2 == "=>" && substr($3, 1, 1) == "/" { printf "%s\t%s\n", $1, $3 }' <<< "$report")
}
copy_deps "$stage/bin/StellarPDF"
while IFS= read -r -d '' file; do
    copy_deps "$file"
done < <(find "$stage/plugins" "$stage/qml" -type f -name '*.so*' -print0)

cat > "$stage/bin/qt.conf" <<'EOF'
[Paths]
Prefix=..
Plugins=plugins
QmlImports=qml
EOF
cat > "$stage/StellarPDF" <<'EOF'
#!/usr/bin/env bash
set -e
base="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export LD_LIBRARY_PATH="$base/lib"
export QT_PLUGIN_PATH="$base/plugins"
export QML_IMPORT_PATH="$base/qml"
unset QML2_IMPORT_PATH QT_QPA_PLATFORM_PLUGIN_PATH QT_QPA_PLATFORMTHEME
exec "$base/bin/StellarPDF" "$@"
EOF
chmod +x "$stage/StellarPDF"

for license in LGPL-2.1 LGPL-3 GPL-2 GPL-3; do
    [[ ! -f "/usr/share/common-licenses/$license" ]] || cp "/usr/share/common-licenses/$license" "$stage/licenses/"
done
for package in libqt6core6t64 libqt6core6 libqt6pdf6 libqt6qml6 libqt6quick6 libpoppler-qt6-3t64 libpoppler-qt6-3 qml6-module-qtquick-pdf qml6-module-qtquick-controls qml6-module-qtquick-shapes; do
    [[ ! -f "/usr/share/doc/$package/copyright" ]] || cp "/usr/share/doc/$package/copyright" "$stage/licenses/$package-copyright"
done
cat > "$stage/LEEME.txt" <<EOF
Stellar PDF - distribución portable

Ejecute ./StellarPDF o ./StellarPDF /ruta/documento.pdf.
No es necesario instalar Qt, Poppler ni los módulos QML que vienen en esta carpeta.

Compilado para $(uname -m) con $(ldd --version | head -n 1).
Se necesita un sistema Linux compatible con esa versión de glibc o una posterior,
además de un servidor gráfico y controladores gráficos compatibles. Las fuentes,
la configuración del sistema y el servidor CUPS siguen dependiendo del equipo.
Copiar esta carpeta no convierte el binario en universal ni garantiza ejecución
en distribuciones antiguas o con otra arquitectura.

Los avisos y licencias de Qt y Poppler se incluyen en licenses/. El código fuente
del proyecto se distribuye por separado.
EOF

mv -- "$stage" "$output"
stage=""
echo "Portable creado: $output"
echo "Ejecute: $output/StellarPDF"
