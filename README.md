# Stellar PDF

Visor de documentos PDF nativo para GNU/Linux, desarrollado en **C++17** y **Qt 6 / Qt Quick (QML)**. Utiliza **Qt PDF** (PDFium) para visualizar los documentos y **Poppler-Qt6** para guardar anotaciones. No se usa Electron, CEF, WebEngine, Python ni tecnologías web.

La interfaz busca replicar la distribución visual del visor PDF integrado en Google Chrome/Chromium: barra superior oscura, panel lateral de miniaturas/marcadores y área central continua con páginas blancas sobre fondo gris.

<img width="1919" height="1034" alt="SPDF" src="https://github.com/user-attachments/assets/1ee32b74-535b-46a0-a62e-eeda83551bb0" />

---

## 1. Funcionalidades implementadas

### Documentos
- Apertura mediante diálogo nativo (`Ctrl+O`), argumentos de línea de comandos y arrastrar y soltar.
- Validación de ruta, extensión y errores de lectura.
- Soporte para PDF protegidos por contraseña (diálogo modal).
- Cierre y reapertura de documentos sin reiniciar la aplicación.
- Guardado de una copia del PDF con las anotaciones nuevas (`Ctrl+S`).
- Lista de archivos recientes en el menú de opciones.

### Navegación
- Página anterior/siguiente, primera (`Home`) y última (`End`).
- Entrada manual del número de página.
- Navegación mediante miniaturas y mediante marcadores del documento.
- Sincronización entre página visible, contador y miniatura seleccionada.
- Historial de navegación (atrás/adelante) heredado de `PdfMultiPageView`.

### Zoom y vista
- Aumentar/reducir zoom, introducir un porcentaje, `100 %` (`Ctrl+0`).
- Ajustar al ancho y ajustar a página completa.
- Zoom con `Ctrl` + rueda del ratón.
- Rotación en incrementos de 90°.
- Vista continua de una o dos páginas desde **Más opciones**.
- Modo **Presentación** a pantalla completa; `Esc` permite salir.
- Propiedades del documento, incluidos tamaño de archivo, número de páginas y metadatos disponibles.
- La escala se expresa como porcentaje Chrome: `renderScale * 75` (96 DPI = 100 %).

### Búsqueda y texto
- Campo de búsqueda (`Ctrl+F`) con resaltado de todas las coincidencias.
- Resultado actual resaltado con otro color.
- Navegación hacia adelante/atrás entre resultados y contador `n / total`.
- Selección y copia de texto (`Ctrl+C`, `Ctrl+A`).
- Arrastre para seleccionar texto de una página o pulse dos veces para seleccionar una palabra.
- El menú contextual ofrece copiar, buscar en el documento, buscar en Internet y seleccionar toda la página.
- La búsqueda en Internet envía el texto seleccionado a Google mediante el navegador predeterminado.

### Anotaciones
- Seleccione **Dibujar** para abrir el panel derecho, elija pluma, marcador o borrador y trace con el ratón sobre una página. El panel permite elegir color y grosor.
- El panel también permite elegir la familia y el tamaño de la fuente que se usarán para las nuevas anotaciones de texto.
- Seleccione **Texto**, pulse sobre la página y escriba una anotación de una línea.
- **Deshacer** (`Ctrl+Z`) y **Rehacer** (`Ctrl+Shift+Z` o `Ctrl+Y`) actúan sobre las anotaciones añadidas y los trazos borrados en la sesión.
- Guarde una copia con `Ctrl+S`. El original no se modifica. Se advierte antes de descartar cambios.
- Para volver a seleccionar texto o seguir enlaces, pulse de nuevo el icono de la herramienta activa.
- Para imprimir los cambios, guarde la copia y utilice un visor PDF compatible.
  Qt PDF puede no imprimir algunas anotaciones de texto incorporadas por Poppler.

### Otros
- Impresión real mediante `QPrinter` / `QPrintDialog` (Qt Print Support, CUPS en GNU/Linux).
- Pantalla completa (`F11`).
- Persistencia de preferencias (panel lateral, zoom, rotación, geometría y recientes).
- Iconos PNG y SVG almacenados en `assets/icons/`.

---

## 2. Dependencias (Debian / Ubuntu / Linux Mint)

Paquetes de compilación:

```bash
sudo apt update
sudo apt install \
  build-essential \
  cmake \
  pkg-config \
  qt6-base-dev \
  qt6-declarative-dev \
  qt6-pdf-dev \
  qt6-svg-dev \
  libpoppler-qt6-dev
```

Paquetes QML en tiempo de ejecución:

```bash
./instalar_dependencias.sh
```

El script comprueba los paquetes instalados y solo utiliza APT si falta alguno.
No instala el propio programa ni las herramientas de compilación. Para comprobar
un binario ubicado fuera de `build/`, use
`STELLAR_PDF_BINARIO=/ruta/StellarPDF ./instalar_dependencias.sh`.
En sistemas APT las bibliotecas deben estar instaladas como paquetes; una
instalación manual de Qt fuera de APT no se considera al comprobar paquetes.

Versiones verificadas en este entorno: **Qt 6.10.2**, **Poppler 26.01**, **CMake 4.2.3**, **GCC 15.2**. La versión del componente multipágina personalizado incluida aquí requiere **Qt ≥ 6.10** y C++17; no se ha probado con versiones anteriores.

> El módulo QML `QtQuick.Pdf` se distribuye normalmente como
> `qml6-module-qtquick-pdf`; el nombre puede variar entre distribuciones.
> Un binario compilado con una versión reciente de Qt puede necesitar esa misma
> versión o una posterior, independientemente del mínimo requerido para compilar
> el código fuente. Si los repositorios no la ofrecen, compile en el sistema de
> destino o utilice un sistema compatible.

---

## 3. Compilación y ejecución

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j$(nproc)
./build/StellarPDF
```

Abrir un PDF directamente:

```bash
./build/StellarPDF /ruta/al/documento.pdf
```

### Carpeta portable

Con el proyecto ya compilado, genere una carpeta trasladable con:

```bash
./crear_portable.sh
./dist/StellarPDF-portable/StellarPDF /ruta/al/documento.pdf
```

Copie la carpeta `dist/StellarPDF-portable/` completa al equipo de destino.
Contiene el ejecutable real en `bin/`, bibliotecas Qt y Poppler en `lib/`,
plugins de Qt en `plugins/`, módulos QML en `qml/` y avisos de licencias en
`licenses/`. El lanzador de la raíz configura las rutas relativas; no requiere
instalar esos componentes ni ejecutar el instalador de dependencias.

El script no sobrescribe una carpeta existente. Puede indicar otra ruta con
`./crear_portable.sh /ruta/de/salida` o usar la variable
`STELLAR_PDF_BINARIO` para escoger otro binario compilado con la instalación de
Qt local.

**Compatibilidad:** no existe un ejecutable Linux gráfico independiente de
todo el sistema. Se siguen necesitando una glibc compatible, el cargador ELF,
servidor gráfico, controladores y fuentes; la impresión requiere CUPS
configurado. Algunos documentos pueden necesitar datos de fuentes o CMaps del
sistema. La versión generada en este equipo es para **x86-64 y Ubuntu 26.04
con glibc 2.43**; no se garantiza su ejecución en Debian, Ubuntu o Mint más
antiguos. Para ampliar la compatibilidad hay que compilar y empaquetar en una
base más antigua que proporcione el Qt requerido. Las bibliotecas incluidas
no se actualizan automáticamente con los paquetes del sistema.

---

## 4. Instalación

```bash
sudo cmake --install build --prefix /usr
```

Esto instala:

- `/usr/bin/StellarPDF`
- `/usr/share/applications/stellar-pdf.desktop`
- `/usr/share/pixmaps/stellar-pdf.png`

---

## 5. Generar un paquete `.deb`

El proyecto configura CPack:

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release
cmake --build build -j$(nproc)
cpack --config build/CPackConfig.cmake -G DEB
sudo apt install ./stellar-pdf-1.0.0-*.deb
```

El paquete declara las dependencias Qt/QML necesarias.

---

## 6. Atajos de teclado

| Atajo | Acción |
|---|---|
| `Ctrl+O` | Abrir PDF |
| `Ctrl+S` | Guardar copia |
| `Ctrl+P` | Imprimir |
| `Ctrl+F` | Buscar |
| `Ctrl+Z` | Deshacer anotación |
| `Ctrl+Shift+Z` / `Ctrl+Y` | Rehacer anotación |
| `Ctrl+C` | Copiar texto seleccionado |
| `Ctrl+A` | Seleccionar texto de la página actual |
| `Ctrl+0` | Zoom 100 % |
| `Ctrl+=` / `Ctrl+-` | Zoom dentro / fuera |
| `Ctrl` + rueda | Zoom |
| `RePág` / `AvPág` | Página anterior / siguiente |
| `Inicio` / `Fin` | Primera / última página |
| `F11` | Pantalla completa |
| `Esc` | Cerrar búsqueda o salir de pantalla completa |

---

## 7. Arquitectura

```text
StellarPDF/
├── CMakeLists.txt
├── resources.qrc
├── README.md
├── src/
│   ├── main.cpp              # arranque, contexto QML, argumentos CLI
│   ├── PdfController.*       # apertura, guardado, errores, contraseña, estado
│   ├── AnnotationManager.*   # historial y guardado de anotaciones con Poppler
│   ├── PrintManager.*        # QPrinter + render por página
│   └── SettingsManager.*     # QSettings
├── qml/
│   ├── Main.qml              # composición de la ventana y atajos
│   └── components/
│       ├── TopBar.qml
│       ├── Sidebar.qml
│       ├── Thumbnail.qml
│       ├── PdfViewer.qml
│       ├── StellarMultiPageView.qml  # adaptación del componente Qt PDF
│       ├── AnnotationOverlay.qml
│       ├── SearchBar.qml
│       ├── ZoomControls.qml
│       └── FlatButton.qml
├── assets/icons/             # Iconos PNG y SVG
└── packaging/stellar-pdf.desktop
```

**Responsabilidades**
- **C++:** filesystem, diálogos nativos, impresión, preferencias, gestión de errores y registro del documento para impresión.
- **QML:** toda la interfaz, renderizado, navegación, miniaturas, búsqueda y animaciones.

El documento de visualización lo crea QML (`PdfDocument`, del módulo
`QtQuick.Pdf`). Poppler abre otra instancia para leer anotaciones y guardar la
copia. `StellarMultiPageView.qml` es una adaptación del componente Qt 6.10,
conserva sus avisos de licencia originales e incorpora la capa de anotaciones.

---

## 8. Verificación de la API de Qt utilizada

Clases comprobadas contra los encabezados y los archivos `plugins.qmltypes` instalados con Qt 6.10.2:

- C++: `QPdfDocument` (métodos `load`, `pageCount`, `pagePointSize`, `render`, `password`, `error`, `status` y señales `passwordRequired`, `statusChanged`), `QPdfDocumentRenderOptions`, `QPrinter`, `QPrintDialog`, `QSettings`.
- QML: `PdfDocument` (`source`, `password`, `status`, `pageCount`, `pagePointSize`), `PdfMultiPageView` (`currentPage`, `renderScale`, `pageRotation`, `searchString`, `searchModel`, `goToPage`, `goToLocation`, `scaleToWidth`, `scaleToPage`, `searchForward`, `searchBack`, `copySelectionToClipboard`, `selectAll`), `PdfPageImage` (`currentFrame`, `asynchronous`, `sourceSize`), `PdfBookmarkModel` (roles `title`, `level`, `page`, `location`, `zoom`), `PdfSelection` (usado en el visor multipágina).
- No se han inventado métodos: `QPdfPageRenderer`, `PdfPageImage` como tipo C++ independiente y `QPdfPageNavigator` en C++ no son necesarios porque `PdfMultiPageView` ya encapsula su uso en QML.

### Limitaciones conocidas y soluciones adoptadas

1. **Selección de texto:** Qt PDF permite seleccionar texto página por página. `PdfMultiPageView` expone `copySelectionToClipboard()` para la página visible; no existe una selección multi-página nativa en la API QML.
2. **Estabilidad del zoom:** `PdfMultiPageView` ya conserva la posición mediante `QPdfPageNavigator`. Se complementa con navegación a ubicación al usar marcadores/resultados. No se promete precisión de píxel al cambiar de escala.
3. **Impresión:** se renderiza cada página a 150 DPI con `QPdfDocument::render()` y se dibuja en `QPrinter`. Es una operación síncrona exclusiva del momento de imprimir; no bloquea el uso normal del visor. Si no hay CUPS configurado, el diálogo puede no listar impresoras (depende del entorno).
4. **Contraseñas:** se reutiliza `PdfDocument::password`; al cambiarlo, Qt PDF vuelve a intentar la carga. No se guardan contraseñas en disco.
5. **Miniaturas:** se usa `PdfPageImage` con `asynchronous: true` y `sourceSize.width = 300`; `ListView` solo crea los delegates visibles (más un pequeño buffer), por lo que no se renderizan todas las páginas a la vez.
6. **Anotaciones:** el texto es de una línea; el borrador elimina trazos completos creados en la sesión, pero no los que ya estaban guardados. No se editan anotaciones guardadas y el historial no se conserva entre sesiones. El visor reconstruye las anotaciones existentes de texto en página y tinta con Poppler; otros tipos de anotaciones no se dibujan con esta capa. La lectura de anotaciones existentes y el guardado son síncronos y pueden tardar en documentos grandes.
7. **Firmas y permisos:** guardar una copia modificada puede invalidar firmas digitales. Poppler debe poder abrir el documento y los permisos deben permitir añadir anotaciones. No se ha comprobado la conservación de cifrado ni de todas las características especiales del PDF.
8. **Dos páginas:** los enlaces, marcadores y resultados de búsqueda llevan a la página correspondiente, pero no siempre desplazan a la posición exacta dentro de ella.

---

## 9. Estado de comprobación

- Compilación verificada con CMake + GCC en el entorno indicado (sin errores ni advertencias de C++).
- Carga de la interfaz verificada en modo `offscreen` con documentos PDF de una y varias páginas, sin errores QML.
- Generación del paquete `.deb` verificada con CPack.

No se han medido consumos concretos de RAM/CPU: el diseño prioriza renderizado bajo demanda, caché limitada de `TableView`, miniaturas diferidas y liberación de recursos al cerrar el documento.
