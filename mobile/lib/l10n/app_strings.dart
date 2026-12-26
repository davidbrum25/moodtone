import '../core/models.dart';

/// Complete bilingual ES (Argentine tuteo BRUSAN voice) / EN string catalog
/// for Moodtone mobile.
class AppStrings {
  const AppStrings._(this.lang);

  final String lang;

  static const AppStrings es = AppStrings._('es');
  static const AppStrings en = AppStrings._('en');

  factory AppStrings.of(String lang) => lang == 'en' ? en : es;

  bool get isEs => lang != 'en';

  /// Looks up a string by key with Spanish fallback.
  String t(String key) {
    final map = isEs ? _es : _en;
    return map[key] ?? _es[key] ?? key;
  }

  String modeLabel(HarmonyMode mode) {
    switch (mode) {
      case HarmonyMode.shades:
        return t('modeShades');
      case HarmonyMode.tones:
        return t('modeTones');
      case HarmonyMode.harmonies:
        return t('modeHarmonies');
      case HarmonyMode.complementary:
        return t('modeComplementary');
      case HarmonyMode.splitComplementary:
        return t('modeSplitComplementary');
      case HarmonyMode.triadic:
        return t('modeTriadic');
      case HarmonyMode.tetradic:
        return t('modeTetradic');
      case HarmonyMode.monochromatic:
        return t('modeMonochromatic');
      case HarmonyMode.tints:
        return t('modeTints');
    }
  }

  String modeDesc(HarmonyMode mode) {
    switch (mode) {
      case HarmonyMode.shades:
        return t('modeShadesDesc');
      case HarmonyMode.tones:
        return t('modeTonesDesc');
      case HarmonyMode.harmonies:
        return t('modeHarmoniesDesc');
      case HarmonyMode.complementary:
        return t('modeComplementaryDesc');
      case HarmonyMode.splitComplementary:
        return t('modeSplitComplementaryDesc');
      case HarmonyMode.triadic:
        return t('modeTriadicDesc');
      case HarmonyMode.tetradic:
        return t('modeTetradicDesc');
      case HarmonyMode.monochromatic:
        return t('modeMonochromaticDesc');
      case HarmonyMode.tints:
        return t('modeTintsDesc');
    }
  }

  String cvdLabel(CvdType type) {
    switch (type) {
      case CvdType.normal:
        return t('cvdNormal');
      case CvdType.protanopia:
        return t('cvdProtanopia');
      case CvdType.deuteranopia:
        return t('cvdDeuteranopia');
      case CvdType.tritanopia:
        return t('cvdTritanopia');
      case CvdType.achromatopsia:
        return t('cvdAchromatopsia');
    }
  }

  String formatLabel(ColorDisplayFormat format) => format.wireValue.toUpperCase();

  // Frequently used typed getters
  String get appTagline => t('appTagline');
  String get navStudio => t('navStudio');
  String get navCapture => t('navCapture');
  String get navInspect => t('navInspect');
  String get navLibrary => t('navLibrary');
  String get navExport => t('navExport');
  String get navSettings => t('navSettings');

  String get paletteNameLabel => t('paletteNameLabel');
  String get paletteNamePlaceholder => t('paletteNamePlaceholder');
  String get baseColorLabel => t('baseColorLabel');
  String get baseBadge => t('baseBadge');
  String get lockedTag => t('lockedTag');
  String get generateBtn => t('generateBtn');
  String get exportBtn => t('exportBtn');
  String get undoTitle => t('undoTitle');
  String get redoTitle => t('redoTitle');
  String get addColorTitle => t('addColorTitle');
  String get reverseTitle => t('reverseTitle');
  String get lockAllTitle => t('lockAllTitle');
  String get close => t('close');
  String get cancel => t('cancel');
  String get confirm => t('confirm');
  String get applyBtn => t('applyBtn');
  String get saveBtn => t('saveBtn');
  String get copyBtn => t('copyBtn');
  String get shareBtn => t('shareBtn');

  String get cameraFreeze => t('cameraFreeze');
  String get cameraResume => t('cameraResume');
  String get cameraCapture => t('cameraCapture');
  String get cameraPickPhoto => t('cameraPickPhoto');
  String get cameraNoPermission => t('cameraNoPermission');
  String get cameraUnavailable => t('cameraUnavailable');

  String get contrastTitle => t('contrastTitle');
  String get apcaLabel => t('apcaLabel');
  String get mockupsTitle => t('mockupsTitle');
  String get cvdTitle => t('cvdTitle');
  String get tonalRampTitle => t('tonalRampTitle');

  String get libraryTitle => t('libraryTitle');
  String get libraryEmpty => t('libraryEmpty');
  String get librarySavedHeading => t('librarySavedHeading');
  String get libraryPresetsHeading => t('libraryPresetsHeading');
  String get importTitle => t('importTitle');
  String get importBtn => t('importBtn');

  String get moodinfiniteBtn => t('moodinfiniteBtn');
  String get widgetPinBtn => t('widgetPinBtn');
  String get widgetPinnedToast => t('toastWidgetPinned');
  String get settingsTitle => t('settingsTitle');

  static const Map<String, String> _es = {
    // Brand & navigation
    'appTagline': 'ESTUDIO DE COLOR',
    'footerBrandTag': '- desarrollo visual',
    'footerNote': 'Moodtone · Estudio de Paletas · Compatible con Moodinfinite',
    'footerSpec': 'Identidad Arena & Silicio',
    'navStudio': 'Estudio',
    'navCapture': 'Cámara',
    'navInspect': 'Laboratorio',
    'navLibrary': 'Biblioteca',
    'navExport': 'Exportar',
    'navSettings': 'Ajustes',

    // Generic actions
    'close': 'Cerrar',
    'cancel': 'Cancelar',
    'confirm': 'Confirmar',
    'applyBtn': 'Aplicar',
    'saveBtn': 'Guardar',
    'copyBtn': 'Copiar',
    'shareBtn': 'Compartir',
    'renameBtn': 'Renombrar',
    'duplicateBtn': 'Duplicar',
    'deleteBtn': 'Borrar',
    'loadBtn': 'Cargar',
    'editBtn': 'Editar',
    'resetBtn': 'Restablecer',

    // Studio
    'paletteNameLabel': 'Nombre de la paleta',
    'paletteNamePlaceholder': 'Sin título',
    'baseColorLabel': 'Color base',
    'baseHexLabel': 'Código HEX base',
    'eyedropperLabel': 'Tomá un color',
    'modeLabel': 'Armonía',
    'generateBtn': 'Generar',
    'undoTitle': 'Deshacer',
    'redoTitle': 'Rehacer',
    'addColorTitle': 'Agregar color',
    'reverseTitle': 'Invertir orden',
    'lockAllTitle': 'Bloquear o desbloquear todos',
    'readoutLabel': 'Formato',
    'exportBtn': 'Exportar',
    'baseBadge': 'BASE',
    'lockedTag': 'BLOQUEADO',
    'tuneBtn': 'Ajustar',
    'setBaseBtn': 'Fijar base',
    'lockBtn': 'Bloquear',
    'unlockBtn': 'Desbloquear',
    'moveUp': 'Subir color',
    'moveDown': 'Bajar color',
    'moveLeft': 'Mover a la izquierda',
    'moveRight': 'Mover a la derecha',
    'copyHexBtn': 'Copiar',
    'removeBtn': 'Eliminar',
    'insertMidTitle': 'Insertar punto medio OKLab',
    'studioHint': 'Tocá un color para copiarlo · arrastrá para reordenar · mantené para ajustar.',
    'swatchCount': 'Colores',

    // Fine-tune / Tonal ramp
    'tuneTitle': 'Ajustar tono',
    'tuneHex': 'HEX',
    'tuneHue': 'Matiz (H)',
    'tuneSat': 'Saturación (S)',
    'tuneLight': 'Luminosidad (L)',
    'tuneOklchL': 'OKLCH Luminosidad',
    'tuneOklchC': 'OKLCH Croma',
    'tuneOklchH': 'OKLCH Matiz',
    'tonalRampTitle': 'ESCALA TONAL PERCEPTUAL',
    'tonalRampDesc': 'Elegí un paso de la rampa OKLCH para refinar el color sin perder carácter.',

    // 9 Harmony Modes + short descriptions
    'modeShades': 'Matices',
    'modeShadesDesc': 'Escala de luminosidad alrededor del color base.',
    'modeTones': 'Tonos',
    'modeTonesDesc': 'Variación de saturación conservando matiz y luz.',
    'modeHarmonies': 'Análoga',
    'modeHarmoniesDesc': 'Matices vecinos (±15° y ±30°) para cohesión serena.',
    'modeComplementary': 'Complementaria',
    'modeComplementaryDesc': 'Salto armónico hacia el opuesto en la rueda (180°).',
    'modeSplitComplementary': 'Comp. dividida',
    'modeSplitComplementaryDesc': 'Opuesto abierto en ±30° con contraste equilibrado.',
    'modeTriadic': 'Triádica',
    'modeTriadicDesc': 'Tres vértices equidistantes cada 120° con tensión.',
    'modeTetradic': 'Tetrádica',
    'modeTetradicDesc': 'Cuatro polos cada 90° más un puente cromático.',
    'modeMonochromatic': 'Monocromática',
    'modeMonochromaticDesc': 'Un único matiz con compensación de saturación.',
    'modeTints': 'Tintes y sombras',
    'modeTintsDesc': 'Mezcla directa hacia Silicio (#121110) y blanco.',

    // Camera live & Photo extractor
    'captureTabLive': 'Cámara en vivo',
    'captureTabPhoto': 'Foto / Galería',
    'cameraFreeze': 'Congelar',
    'cameraResume': 'Reanudar',
    'cameraCapture': 'Tomar foto',
    'cameraPickPhoto': 'Elegir de galería',
    'cameraUseSample': 'Usar foto de estudio',
    'cameraFlip': 'Cambiar cámara',
    'cameraTorch': 'Linterna',
    'cameraCrosshairLabel': 'MUESTRA CENTRAL',
    'cameraApplyHarmony': 'Armar armonía',
    'cameraApplyLivePalette': 'Usar los 5 colores',
    'cameraNoPermission': 'Necesitamos permiso de cámara para leer colores en vivo. Habilitalo desde Ajustes o elegí una foto de tu galería.',
    'cameraUnavailable': 'No hay cámara disponible en este dispositivo. Podés extraer colores desde una foto o usar la muestra de estudio.',
    'extractEyebrow': 'EXTRACCIÓN DE IMAGEN',
    'extractTitle': 'Extracción de imagen',
    'extractLead': 'Elegí o tomá una foto y arrastrá los pins sobre la imagen para afinar cada muestra al píxel.',
    'extractModeLabel': 'Algoritmo',
    'extractModeVibrant': 'Equilibrada',
    'extractModeCanonical': 'Moodinfinite clásica',
    'extractCountLabel': 'Colores',
    'extractApplyBtn': 'Aplicar al estudio',
    'extractChangeBtn': 'Otra imagen',
    'extractPinHint': 'Arrastrá cada pin sobre la foto para ajustar su color.',
    'extractSharedBanner': 'Imagen recibida — elegí tus muestras y aplicalas al estudio.',

    // Inspect / Lab tabs
    'labContrast': 'Contraste',
    'labMockups': 'Mockups',
    'labCvd': 'Daltonismo',
    'labRamp': 'Rampa',

    // Contrast WCAG + APCA
    'contrastEyebrow': 'ACCESIBILIDAD WCAG 2.2 · APCA',
    'contrastTitle': 'Contraste accesible',
    'contrastLead': 'Revisá cada combinación texto/fondo contra #121110, #F4F1EA y entre todos los colores. Tocá una celda para verla en vivo.',
    'contrastFilterAll': 'Todas',
    'contrastFilterPass': 'Solo AA / AAA',
    'contrastSpecimenEyebrow': 'PRUEBA TIPOGRÁFICA EN VIVO',
    'contrastSpecimenTitle': 'Precisión en cada contraste.',
    'contrastSpecimenBody': 'Así se lee un párrafo de interfaz, una etiqueta técnica y una acción principal usando el par seleccionado.',
    'contrastSpecimenBtn': 'Acción principal',
    'contrastDarkCol': 'Oscuro',
    'contrastLightCol': 'Claro',
    'wcagLabel': 'WCAG 2.2',
    'apcaLabel': 'APCA Lc',
    'apcaBodyOk': 'Apto para cuerpo de texto',
    'apcaLargeOk': 'Apto para titulares',
    'apcaLow': 'Contraste bajo para texto',
    'emptyContrastPass': 'Ningún par alcanza AA (4.5:1) en esta paleta. Probá ajustar la luminosidad.',

    // Mockups
    'mockupsEyebrow': 'APLICACIÓN REAL',
    'mockupsTitle': 'Simulación editorial',
    'mockupsLead': 'Probá cómo rinde la paleta en un póster editorial, componentes de interfaz y una app móvil con gradiente OKLab.',
    'previewAutoRoles': 'Auto-asignar roles',
    'previewRotateRoles': 'Rotar roles',
    'roleBg': 'Fondo',
    'roleSurface': 'Superficie',
    'roleAccent': 'Acento 1',
    'roleSecondary': 'Acento 2',
    'roleInk': 'Tinta',
    'posterKicker': 'SISTEMA VISUAL · 2026',
    'posterTitle': 'Forma, luz y proporción.',
    'posterMeta': 'MUESTRA EDITORIAL · 0PX',
    'uiEyebrow': 'INTERFAZ DE PRODUCTO',
    'uiTitle': 'Panel de control',
    'uiBody': 'Contraste calibrado para lectura prolongada y jerarquía clara.',
    'uiInputPlaceholder': 'buscar token…',
    'uiPrimaryCta': 'Guardar paleta',
    'uiSecondaryCta': 'Vista previa',
    'ribbonLabel': 'GRADIENTE PERCEPTUAL OKLAB',

    // CVD
    'cvdEyebrow': 'PERCEPCIÓN DEL COLOR',
    'cvdTitle': 'Simulación de daltonismo',
    'cvdLead': 'Compará la paleta original con la visión simulada mediante matrices Viénot 1999 para detectar pares difíciles de distinguir.',
    'cvdNormal': 'Normal',
    'cvdProtanopia': 'Protanopía',
    'cvdDeuteranopia': 'Deuteranopía',
    'cvdTritanopia': 'Tritanopía',
    'cvdAchromatopsia': 'Acromatopsia',
    'cvdOriginalLabel': 'Original',
    'cvdSimulatedLabel': 'Simulada',
    'cvdNoIssues': 'Todos los colores conservan buena diferenciación perceptual bajo esta simulación.',
    'cvdIssuesPrefix': 'Atención: pares muy próximos bajo esta simulación —',

    // Library
    'libraryTitle': 'Biblioteca y presets',
    'librarySavePlaceholder': 'Nombre para guardar…',
    'librarySaveBtn': 'Guardar actual',
    'librarySavedHeading': 'TUS PALETAS GUARDADAS',
    'libraryEmpty': 'Todavía no guardaste ninguna paleta.',
    'libraryPresetsHeading': 'PRESETS CURADOS · ARENA & SILICIO',
    'librarySearchPlaceholder': 'Buscar paleta o etiqueta…',
    'libraryRenameTitle': 'Renombrar paleta',

    // Import
    'importTitle': 'Importar paleta',
    'importLead': 'Pegá una lista HEX, variables CSS, W3C JSON, un archivo de Moodinfinite o un enlace de Moodtone.',
    'importPlaceholder': 'Pegá #121110, #D4A359…, CSS, W3C JSON o un link https://brusan.ar/moodtone/#palette=…',
    'importBtn': 'Importar',
    'importPasteClipboard': 'Pegar del portapapeles',

    // Export & Moodinfinite bridge
    'exportTitle': 'Exportar paleta',
    'exportDesc': 'Todos los archivos se generan localmente en tu dispositivo sin subir datos.',
    'codeEyebrow': 'TOKENS Y CÓDIGO',
    'codeTitle': 'Código y tokens',
    'codeLead': 'Copiá o compartí la paleta lista para CSS, Tailwind v4, W3C JSON, SCSS, Flutter o Moodinfinite.',
    'copyCodeBtn': 'Copiar código',
    'shareFileBtn': 'Compartir archivo',
    'moodinfiniteBtn': 'Moodinfinite',
    'miSectionHeading': 'PUENTE CON MOODINFINITE',
    'miCopyNode': 'Copiar como nodo Moodtone',
    'miCopyNodeDesc': 'Pegá en el canvas web como nodo interactivo',
    'miCopyBoxes': 'Copiar como tarjetas 80×80',
    'miCopyBoxesDesc': 'Cajas de color sueltas en el lienzo',
    'miSendLive': 'Abrir en Moodinfinite',
    'miSendLiveDesc': 'Enlace directo con esta paleta cargada',
    'miShareMoodtoneLink': 'Compartir enlace Moodtone',
    'miShareMoodtoneLinkDesc': 'URL compacta brusan.ar/moodtone/#palette=…',
    'exportPngSpecimen': 'Lámina Editorial PNG (1920×1080)',
    'exportPngSpecimenSub': 'Con HEX, RGB, HSL, OKLCH, CMYK, WCAG y APCA Lc',
    'exportPngStrip': 'Tira Simple PNG (1920×1080)',
    'exportPngStripSub': 'Compatible con la exportación clásica de Moodinfinite',
    'exportSvg': 'Tarjeta Vectorial SVG',
    'exportSvgSub': 'Ideal para Figma, Illustrator o Inkscape',
    'exportAse': 'Adobe Swatch Exchange (.ase)',
    'exportAseSub': 'Illustrator, Photoshop, InDesign y Krita',
    'exportCss': 'Variables CSS (:root)',
    'exportCssSub': 'HEX y OKLCH listos para hojas de estilo',
    'exportTailwind': 'Tailwind CSS v4 (.css)',
    'exportTailwindSub': 'Bloque @theme listo para pegar',
    'exportW3c': 'W3C Design Tokens (.json)',
    'exportW3cSub': 'Estándar interoperable con metadatos OKLCH',
    'exportScss': 'Mapa SCSS (.scss)',
    'exportScssSub': 'Variables y mapa iterativo de Sass',
    'exportDart': 'Tokens Flutter / Dart (.dart)',
    'exportDartSub': 'Constantes Color(0xFF…) listas para tu app',
    'exportMoodtone': 'Archivo .moodtone.json',
    'exportMoodtoneSub': 'Arrastrable directo sobre Moodinfinite',
    'exportCopyHeading': 'COPIADO RÁPIDO',
    'exportCopyHex': 'Copiar lista HEX',
    'exportCopyCss': 'Copiar CSS :root',
    'exportCopyMi': 'Copiar para Moodinfinite',

    // Android home widget
    'widgetSectionTitle': 'Widget de inicio',
    'widgetDesc': 'Fijá tu paleta actual en la pantalla de inicio para copiar sus HEX al instante.',
    'widgetPinBtn': 'Fijar widget en inicio',
    'widgetPinnedHint': 'Se sincroniza automáticamente cada vez que editás tu paleta.',

    // Settings
    'settingsTitle': 'Ajustes',
    'settingsLanguage': 'Idioma',
    'langAuto': 'Automático (sistema)',
    'langEs': 'Español (AR)',
    'langEn': 'English',
    'settingsFormat': 'Formato de lectura por defecto',
    'settingsHaptics': 'Vibración háptica',
    'settingsHapticsDesc': 'Respuesta táctil sutil al copiar, bloquear y generar.',
    'settingsAbout': 'Acerca de Moodtone',
    'settingsAboutDesc': 'Estudio de color móvil de BRUSAN. 100% local, sin cuentas ni rastreadores.',
    'settingsPrivacy': 'Política de privacidad',
    'settingsWebApp': 'Abrir Moodtone Web',
    'settingsMoodinfinite': 'Abrir Moodinfinite',
    'settingsVersion': 'Versión',

    // Toasts
    'toastGenerated': 'Nueva paleta generada.',
    'toastCopiedHex': 'Copiado',
    'toastCopiedList': 'Lista HEX copiada al portapapeles.',
    'toastCopiedCss': 'Variables CSS copiadas.',
    'toastCopiedCode': 'Código copiado al portapapeles.',
    'toastCopiedMiNode': 'Listo para pegar como nodo Moodtone en el canvas.',
    'toastCopiedMiBoxes': 'Tarjetas de color copiadas para Moodinfinite.',
    'toastCopyFail': 'No se pudo acceder al portapapeles.',
    'toastSentUrl': 'Abriendo Moodinfinite con esta paleta…',
    'toastSaved': 'Paleta guardada en tu biblioteca.',
    'toastRenamed': 'Nombre actualizado.',
    'toastDuplicated': 'Paleta duplicada en tu biblioteca.',
    'toastDeleted': 'Paleta eliminada de tu biblioteca.',
    'toastLoaded': 'Paleta cargada.',
    'toastImported': 'Paleta importada al estudio.',
    'toastImportError': 'No se encontraron colores válidos en el texto.',
    'toastLocked': 'Color bloqueado.',
    'toastUnlocked': 'Color desbloqueado.',
    'toastAllLocked': 'Todos los colores bloqueados.',
    'toastAllUnlocked': 'Todos los colores desbloqueados.',
    'toastBaseSet': 'Color base actualizado.',
    'toastReversed': 'Orden invertido.',
    'toastExtracted': 'Paleta extraída de la imagen.',
    'toastMaxColors': 'Máximo 12 colores por paleta.',
    'toastMinColors': 'Mínimo 2 colores por paleta.',
    'toastImageError': 'No se pudo leer esa imagen.',
    'toastMidInserted': 'Punto medio OKLab insertado.',
    'toastExported': 'Exportación lista para compartir.',
    'toastExportError': 'No se pudo generar el archivo.',
    'toastReceivedLink': 'Paleta cargada desde el enlace.',
    'toastPresetApplied': 'Preset aplicado.',
    'toastWidgetPinned': 'Widget agregado a la pantalla de inicio.',
    'toastWidgetUnavailable': 'Tu lanzador no admite fijar widgets automáticamente.',
    'toastFrozen': 'Muestra congelada.',
    'toastResumed': 'Cámara en vivo reanudada.',

    // Accessibility labels
    'a11ySwatch': 'Muestra de color',
    'a11yLockSwatch': 'Bloquear o desbloquear muestra',
    'a11yDragSwatch': 'Arrastrar para reordenar muestra',
    'a11ySamplePin': 'Pin de muestreo de color',
    'a11yCopyValue': 'Copiar valor de color',
    'a11yContrastCell': 'Celda de contraste',
    'a11yPresetCard': 'Preset de paleta',
  };

  static const Map<String, String> _en = {
    // Brand & navigation
    'appTagline': 'COLOR STUDIO',
    'footerBrandTag': '- visual development',
    'footerNote': 'Moodtone · Palette Studio · Compatible with Moodinfinite',
    'footerSpec': 'Arena & Silicio Identity',
    'navStudio': 'Studio',
    'navCapture': 'Camera',
    'navInspect': 'Lab',
    'navLibrary': 'Library',
    'navExport': 'Export',
    'navSettings': 'Settings',

    // Generic actions
    'close': 'Close',
    'cancel': 'Cancel',
    'confirm': 'Confirm',
    'applyBtn': 'Apply',
    'saveBtn': 'Save',
    'copyBtn': 'Copy',
    'shareBtn': 'Share',
    'renameBtn': 'Rename',
    'duplicateBtn': 'Duplicate',
    'deleteBtn': 'Delete',
    'loadBtn': 'Load',
    'editBtn': 'Edit',
    'resetBtn': 'Reset',

    // Studio
    'paletteNameLabel': 'Palette name',
    'paletteNamePlaceholder': 'Untitled',
    'baseColorLabel': 'Base color',
    'baseHexLabel': 'Base HEX code',
    'eyedropperLabel': 'Pick a color',
    'modeLabel': 'Harmony',
    'generateBtn': 'Generate',
    'undoTitle': 'Undo',
    'redoTitle': 'Redo',
    'addColorTitle': 'Add color',
    'reverseTitle': 'Reverse order',
    'lockAllTitle': 'Lock or unlock all',
    'readoutLabel': 'Readout',
    'exportBtn': 'Export',
    'baseBadge': 'BASE',
    'lockedTag': 'LOCKED',
    'tuneBtn': 'Fine-tune',
    'setBaseBtn': 'Set base',
    'lockBtn': 'Lock',
    'unlockBtn': 'Unlock',
    'moveUp': 'Move swatch up',
    'moveDown': 'Move swatch down',
    'moveLeft': 'Move left',
    'moveRight': 'Move right',
    'copyHexBtn': 'Copy',
    'removeBtn': 'Remove',
    'insertMidTitle': 'Insert OKLab midpoint',
    'studioHint': 'Tap a swatch to copy · drag to reorder · hold to fine-tune.',
    'swatchCount': 'Swatches',

    // Fine-tune / Tonal ramp
    'tuneTitle': 'Fine-tune swatch',
    'tuneHex': 'HEX',
    'tuneHue': 'Hue (H)',
    'tuneSat': 'Saturation (S)',
    'tuneLight': 'Lightness (L)',
    'tuneOklchL': 'OKLCH Lightness',
    'tuneOklchC': 'OKLCH Chroma',
    'tuneOklchH': 'OKLCH Hue',
    'tonalRampTitle': 'PERCEPTUAL TONAL RAMP',
    'tonalRampDesc': 'Pick any OKLCH ramp step to refine luminance while keeping hue character.',

    // 9 Harmony Modes + short descriptions
    'modeShades': 'Shades',
    'modeShadesDesc': 'Lightness scale built around the base swatch.',
    'modeTones': 'Tones',
    'modeTonesDesc': 'Saturation steps keeping hue and lightness steady.',
    'modeHarmonies': 'Analogous',
    'modeHarmoniesDesc': 'Neighbor hues (±15° and ±30°) for calm cohesion.',
    'modeComplementary': 'Complementary',
    'modeComplementaryDesc': 'Harmonic swing toward the opposite hue (180°).',
    'modeSplitComplementary': 'Split-Comp',
    'modeSplitComplementaryDesc': 'Complement split ±30° for balanced tension.',
    'modeTriadic': 'Triadic',
    'modeTriadicDesc': 'Three evenly spaced points every 120°.',
    'modeTetradic': 'Tetradic',
    'modeTetradicDesc': 'Four poles at 90° intervals plus a chromatic bridge.',
    'modeMonochromatic': 'Monochromatic',
    'modeMonochromaticDesc': 'Single hue with subtle saturation compensation.',
    'modeTints': 'Tints & Shades',
    'modeTintsDesc': 'Direct blend toward Silicio (#121110) and white.',

    // Camera live & Photo extractor
    'captureTabLive': 'Live camera',
    'captureTabPhoto': 'Photo / Gallery',
    'cameraFreeze': 'Freeze',
    'cameraResume': 'Resume',
    'cameraCapture': 'Take photo',
    'cameraPickPhoto': 'Choose from gallery',
    'cameraUseSample': 'Use studio sample',
    'cameraFlip': 'Switch camera',
    'cameraTorch': 'Torch',
    'cameraCrosshairLabel': 'CENTER SAMPLE',
    'cameraApplyHarmony': 'Build harmony',
    'cameraApplyLivePalette': 'Use 5 colors',
    'cameraNoPermission': 'Camera access is needed for live color sampling. Enable it in Settings or choose a photo from your gallery.',
    'cameraUnavailable': 'No camera available on this device. Extract colors from a photo or try the studio sample.',
    'extractEyebrow': 'IMAGE SAMPLER',
    'extractTitle': 'Image extraction',
    'extractLead': 'Pick or shoot a photo, then drag pins across the frame to sample exact colors.',
    'extractModeLabel': 'Algorithm',
    'extractModeVibrant': 'Balanced',
    'extractModeCanonical': 'Moodinfinite classic',
    'extractCountLabel': 'Colors',
    'extractApplyBtn': 'Apply to studio',
    'extractChangeBtn': 'Another image',
    'extractPinHint': 'Drag any pin across the photo to refine its sampled color.',
    'extractSharedBanner': 'Shared image received — adjust pins and apply to studio.',

    // Inspect / Lab tabs
    'labContrast': 'Contrast',
    'labMockups': 'Mockups',
    'labCvd': 'CVD',
    'labRamp': 'Ramp',

    // Contrast WCAG + APCA
    'contrastEyebrow': 'WCAG 2.2 · APCA ACCESSIBILITY',
    'contrastTitle': 'Accessible contrast',
    'contrastLead': 'Audit every foreground/background pair against #121110, #F4F1EA, and all swatches. Tap any cell to preview live.',
    'contrastFilterAll': 'All pairs',
    'contrastFilterPass': 'AA / AAA only',
    'contrastSpecimenEyebrow': 'LIVE TYPE SPECIMEN',
    'contrastSpecimenTitle': 'Precision in every pair.',
    'contrastSpecimenBody': 'Preview how interface copy, technical metadata, and a primary action read in the selected color pair.',
    'contrastSpecimenBtn': 'Primary action',
    'contrastDarkCol': 'Dark',
    'contrastLightCol': 'Light',
    'wcagLabel': 'WCAG 2.2',
    'apcaLabel': 'APCA Lc',
    'apcaBodyOk': 'Suitable for body copy',
    'apcaLargeOk': 'Suitable for headlines',
    'apcaLow': 'Low contrast for text',
    'emptyContrastPass': 'No pairs reach AA (4.5:1) in this palette. Try adjusting lightness.',

    // Mockups
    'mockupsEyebrow': 'REAL-WORLD CONTEXT',
    'mockupsTitle': 'Editorial simulation',
    'mockupsLead': 'Test how the palette performs on an editorial poster, UI components, and a mobile view with an OKLab ribbon.',
    'previewAutoRoles': 'Auto-assign roles',
    'previewRotateRoles': 'Rotate roles',
    'roleBg': 'Background',
    'roleSurface': 'Surface',
    'roleAccent': 'Accent 1',
    'roleSecondary': 'Accent 2',
    'roleInk': 'Ink',
    'posterKicker': 'VISUAL SYSTEM · 2026',
    'posterTitle': 'Form, light & ratio.',
    'posterMeta': 'EDITORIAL SPECIMEN · 0PX',
    'uiEyebrow': 'PRODUCT INTERFACE',
    'uiTitle': 'Control deck',
    'uiBody': 'Calibrated contrast for extended reading and clean visual hierarchy.',
    'uiInputPlaceholder': 'search token…',
    'uiPrimaryCta': 'Save palette',
    'uiSecondaryCta': 'Preview',
    'ribbonLabel': 'OKLAB PERCEPTUAL GRADIENT',

    // CVD
    'cvdEyebrow': 'COLOR PERCEPTION',
    'cvdTitle': 'Vision simulation',
    'cvdLead': 'Compare the original palette with Viénot 1999 simulations to catch hard-to-separate pairs.',
    'cvdNormal': 'Normal',
    'cvdProtanopia': 'Protanopia',
    'cvdDeuteranopia': 'Deuteranopia',
    'cvdTritanopia': 'Tritanopia',
    'cvdAchromatopsia': 'Achromatopsia',
    'cvdOriginalLabel': 'Original',
    'cvdSimulatedLabel': 'Simulated',
    'cvdNoIssues': 'Every swatch retains healthy perceptual separation under this simulation.',
    'cvdIssuesPrefix': 'Heads up: very close pairs under this simulation —',

    // Library
    'libraryTitle': 'Library & presets',
    'librarySavePlaceholder': 'Name to save…',
    'librarySaveBtn': 'Save current',
    'librarySavedHeading': 'SAVED PALETTES',
    'libraryEmpty': 'You have not saved any palettes yet.',
    'libraryPresetsHeading': 'CURATED PRESETS · ARENA & SILICIO',
    'librarySearchPlaceholder': 'Search palette or tag…',
    'libraryRenameTitle': 'Rename palette',

    // Import
    'importTitle': 'Import palette',
    'importLead': 'Paste a HEX list, CSS variables, W3C JSON, a Moodinfinite snippet, or a Moodtone share link.',
    'importPlaceholder': 'Paste #121110, #D4A359…, CSS, W3C JSON, or https://brusan.ar/moodtone/#palette=…',
    'importBtn': 'Import',
    'importPasteClipboard': 'Paste from clipboard',

    // Export & Moodinfinite bridge
    'exportTitle': 'Export palette',
    'exportDesc': 'All files are generated locally on your device—nothing is uploaded.',
    'codeEyebrow': 'TOKENS & CODE',
    'codeTitle': 'Code & tokens',
    'codeLead': 'Copy or share snippets ready for CSS, Tailwind v4, W3C JSON, SCSS, Flutter, or Moodinfinite.',
    'copyCodeBtn': 'Copy code',
    'shareFileBtn': 'Share file',
    'moodinfiniteBtn': 'Moodinfinite',
    'miSectionHeading': 'MOODINFINITE BRIDGE',
    'miCopyNode': 'Copy as Moodtone node',
    'miCopyNodeDesc': 'Paste on the web canvas as an interactive node',
    'miCopyBoxes': 'Copy as 80×80 swatch cards',
    'miCopyBoxesDesc': 'Loose fill boxes placed at viewport center',
    'miSendLive': 'Open in Moodinfinite',
    'miSendLiveDesc': 'Direct link with this palette preloaded',
    'miShareMoodtoneLink': 'Share Moodtone link',
    'miShareMoodtoneLinkDesc': 'Compact brusan.ar/moodtone/#palette=… URL',
    'exportPngSpecimen': 'Editorial Specimen PNG (1920×1080)',
    'exportPngSpecimenSub': 'Includes HEX, RGB, HSL, OKLCH, CMYK, WCAG & APCA Lc',
    'exportPngStrip': 'Minimal Strip PNG (1920×1080)',
    'exportPngStripSub': 'Matches classic Moodinfinite strip export',
    'exportSvg': 'Vector Swatch Card SVG',
    'exportSvgSub': 'Crisp import for Figma, Illustrator, or Inkscape',
    'exportAse': 'Adobe Swatch Exchange (.ase)',
    'exportAseSub': 'Illustrator, Photoshop, InDesign & Krita',
    'exportCss': 'CSS Variables (:root)',
    'exportCssSub': 'HEX and OKLCH ready for stylesheets',
    'exportTailwind': 'Tailwind CSS v4 (.css)',
    'exportTailwindSub': 'Ready-to-paste @theme block',
    'exportW3c': 'W3C Design Tokens (.json)',
    'exportW3cSub': 'Interoperable JSON with OKLCH metadata',
    'exportScss': 'SCSS Map (.scss)',
    'exportScssSub': 'Sass variables and iterable map',
    'exportDart': 'Flutter / Dart Tokens (.dart)',
    'exportDartSub': 'Color(0xFF…) constants ready for your app',
    'exportMoodtone': '.moodtone.json File',
    'exportMoodtoneSub': 'Drag and drop directly onto Moodinfinite',
    'exportCopyHeading': 'QUICK COPY',
    'exportCopyHex': 'Copy HEX list',
    'exportCopyCss': 'Copy CSS :root',
    'exportCopyMi': 'Copy for Moodinfinite',

    // Android home widget
    'widgetSectionTitle': 'Home screen widget',
    'widgetDesc': 'Pin your active palette to the home screen to copy HEX values in one tap.',
    'widgetPinBtn': 'Pin widget to home screen',
    'widgetPinnedHint': 'Syncs automatically whenever you edit your palette.',

    // Settings
    'settingsTitle': 'Settings',
    'settingsLanguage': 'Language',
    'langAuto': 'Auto (system)',
    'langEs': 'Español (AR)',
    'langEn': 'English',
    'settingsFormat': 'Default color readout',
    'settingsHaptics': 'Haptic feedback',
    'settingsHapticsDesc': 'Subtle tactile feedback when copying, locking, and generating.',
    'settingsAbout': 'About Moodtone',
    'settingsAboutDesc': 'Mobile color studio by BRUSAN. 100% local, no accounts or trackers.',
    'settingsPrivacy': 'Privacy policy',
    'settingsWebApp': 'Open Moodtone Web',
    'settingsMoodinfinite': 'Open Moodinfinite',
    'settingsVersion': 'Version',

    // Toasts
    'toastGenerated': 'New palette generated.',
    'toastCopiedHex': 'Copied',
    'toastCopiedList': 'HEX list copied to clipboard.',
    'toastCopiedCss': 'CSS variables copied.',
    'toastCopiedCode': 'Code copied to clipboard.',
    'toastCopiedMiNode': 'Ready to paste as a Moodtone node on canvas.',
    'toastCopiedMiBoxes': 'Color swatch cards copied for Moodinfinite.',
    'toastCopyFail': 'Could not access clipboard.',
    'toastSentUrl': 'Opening Moodinfinite with this palette…',
    'toastSaved': 'Palette saved to library.',
    'toastRenamed': 'Palette renamed.',
    'toastDuplicated': 'Palette duplicated in library.',
    'toastDeleted': 'Palette deleted from library.',
    'toastLoaded': 'Palette loaded.',
    'toastImported': 'Palette imported to studio.',
    'toastImportError': 'No valid colors found in pasted text.',
    'toastLocked': 'Color locked.',
    'toastUnlocked': 'Color unlocked.',
    'toastAllLocked': 'All colors locked.',
    'toastAllUnlocked': 'All colors unlocked.',
    'toastBaseSet': 'Base color updated.',
    'toastReversed': 'Order reversed.',
    'toastExtracted': 'Palette extracted from image.',
    'toastMaxColors': 'Maximum 12 colors per palette.',
    'toastMinColors': 'Minimum 2 colors per palette.',
    'toastImageError': 'Could not read that image.',
    'toastMidInserted': 'OKLab midpoint inserted.',
    'toastExported': 'Export ready to share.',
    'toastExportError': 'Could not generate file.',
    'toastReceivedLink': 'Palette loaded from link.',
    'toastPresetApplied': 'Preset applied.',
    'toastWidgetPinned': 'Widget added to home screen.',
    'toastWidgetUnavailable': 'Your launcher does not support pinning widgets automatically.',
    'toastFrozen': 'Sample frozen.',
    'toastResumed': 'Live camera resumed.',

    // Accessibility labels
    'a11ySwatch': 'Color swatch',
    'a11yLockSwatch': 'Lock or unlock swatch',
    'a11yDragSwatch': 'Drag to reorder swatch',
    'a11ySamplePin': 'Color sampling pin',
    'a11yCopyValue': 'Copy color value',
    'a11yContrastCell': 'Contrast matrix cell',
    'a11yPresetCard': 'Palette preset',
  };
}
