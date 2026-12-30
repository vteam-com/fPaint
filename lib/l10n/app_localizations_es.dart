// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get about => 'Acerca de fPaint';

  @override
  String aboutVersion(Object version, Object build) {
    return 'Versión $version (compilación $build)';
  }

  @override
  String get addAsNewLayer => 'Agregar como nueva capa';

  @override
  String get addText => 'Agregar texto';

  @override
  String get apply => 'Aplicar';

  @override
  String get availablePlatforms => 'Plataformas disponibles';

  @override
  String get back => 'Atrás';

  @override
  String get blendModeColorBurnDescription =>
      'Oscurece el destino aumentando el contraste basado en el color de origen.';

  @override
  String get blendModeColorBurnLabel => 'Subexponer color';

  @override
  String get blendModeColorDescription =>
      'Usa el tono y saturación del origen, pero mantiene la luminancia del destino.';

  @override
  String get blendModeColorDodgeDescription =>
      'Aclara el destino reduciendo el contraste basado en el color de origen.';

  @override
  String get blendModeColorDodgeLabel => 'Sobreexponer color';

  @override
  String get blendModeColorLabel => 'Color';

  @override
  String get blendModeDarkenDescription => 'Conserva el color más oscuro de los píxeles de origen y destino.';

  @override
  String get blendModeDarkenLabel => 'Oscurecer';

  @override
  String get blendModeDifferenceDescription => 'Resta el más oscuro de los colores de origen y destino del más claro.';

  @override
  String get blendModeDifferenceLabel => 'Diferencia';

  @override
  String get blendModeExclusionDescription => 'Similar a Diferencia, pero con menos contraste.';

  @override
  String get blendModeExclusionLabel => 'Exclusión';

  @override
  String get blendModeHardLightDescription =>
      'Aplica multiplicar o pantalla según la intensidad del color de origen, creando un contraste fuerte.';

  @override
  String get blendModeHardLightLabel => 'Luz fuerte';

  @override
  String get blendModeHueDescription => 'Usa el tono del origen y la saturación y luminancia del destino.';

  @override
  String get blendModeHueLabel => 'Tono';

  @override
  String get blendModeLightenDescription => 'Conserva el color más claro de los píxeles de origen y destino.';

  @override
  String get blendModeLightenLabel => 'Aclarar';

  @override
  String get blendModeLinearDodgeDescription => 'Suma los colores de origen y destino, limitando a blanco.';

  @override
  String get blendModeLinearDodgeLabel => 'Sobreexposición lineal (añadir)';

  @override
  String get blendModeLuminosityDescription => 'Usa la luminancia del origen y el tono y saturación del destino.';

  @override
  String get blendModeLuminosityLabel => 'Luminosidad';

  @override
  String get blendModeMultiplyDescription =>
      'Multiplica los colores de origen y destino, produciendo una salida más oscura.';

  @override
  String get blendModeMultiplyLabel => 'Multiplicar';

  @override
  String get blendModeNormalDescription => 'Coloca la imagen de origen sobre el destino sin mezclar.';

  @override
  String get blendModeNormalLabel => 'Normal';

  @override
  String get blendModeOverlayDescription =>
      'Combina los modos multiplicar y pantalla: oscurece las áreas oscuras y aclara las claras.';

  @override
  String get blendModeOverlayLabel => 'Superponer';

  @override
  String get blendModeSaturationDescription => 'Usa la saturación del origen y el tono y luminancia del destino.';

  @override
  String get blendModeSaturationLabel => 'Saturación';

  @override
  String get blendModeScreenDescription =>
      'Multiplica los inversos del origen y destino, produciendo una salida más clara.';

  @override
  String get blendModeScreenLabel => 'Trama';

  @override
  String get blendModeSoftLightDescription =>
      'Suaviza el contraste oscureciendo o aclarando el destino según el origen.';

  @override
  String get blendModeSoftLightLabel => 'Luz suave';

  @override
  String get bold => 'Negrita';

  @override
  String get browseFiles => 'Explorar archivos...';

  @override
  String get brushCategoryInking => 'Entintado';

  @override
  String get brushCategoryLines => 'Líneas';

  @override
  String get brushCategorySketching => 'Bocetos';

  @override
  String get brushColor => 'Color del pincel';

  @override
  String get brushLibrary => 'Biblioteca de pinceles';

  @override
  String get brushSize => 'Tamaño del pincel';

  @override
  String get brushSizeSliderEdgeLeft => 'Izquierda';

  @override
  String get brushSizeSliderEdgeRight => 'Derecha';

  @override
  String get brushSizeSliderEdgeSubtitle =>
      'Aparece en el lienzo cuando el panel lateral está contraído o cerrado. Colócalo bajo tu mano libre.';

  @override
  String get brushSizeSliderEdgeTitle => 'Deslizador del tamaño del pincel';

  @override
  String get brushStyle => 'Estilo de pincel';

  @override
  String get brushStyleCrossHatch => 'Rayado cruzado';

  @override
  String get brushStyleDash => 'Guion';

  @override
  String get brushStyleDashDot => 'Guion-punto';

  @override
  String get brushStyleDotted => 'Punteado';

  @override
  String get brushStyleGrain => 'Grano';

  @override
  String get brushStyleHatch => 'Rayado';

  @override
  String get brushStyleHatchMarks => 'Trazos de rayado';

  @override
  String get brushStyleSlash => 'Barra oblicua';

  @override
  String get brushStyleSoft => 'Suave';

  @override
  String get brushStyleSolid => 'Solido';

  @override
  String get cancel => 'Cancelar';

  @override
  String get canvas => 'Tamaño del lienzo...';

  @override
  String get canvasDimensionsMustBePositive => 'Las dimensiones del lienzo deben ser positivas.';

  @override
  String get canvasSizeTitle => 'Tamano del lienzo';

  @override
  String get checkForUpdates => 'Buscar actualizaciones';

  @override
  String get close => 'Cerrar';

  @override
  String get colorHue => 'Tono';

  @override
  String get colorLabel => 'Color';

  @override
  String get colorLightness => 'Luminosidad';

  @override
  String get colorOpacity => 'Opacidad';

  @override
  String get colorPickerModeSliders => 'Deslizadores';

  @override
  String get colorPickerModeWheel => 'Rueda';

  @override
  String get colorTolerance => 'Tolerancia de color';

  @override
  String colorUsage(Object percentage) {
    return 'Uso $percentage';
  }

  @override
  String get contentAlignment => 'Alineacion del contenido';

  @override
  String get controlSizeAutomatic => 'Automático';

  @override
  String get controlSizeCompact => 'Compacto';

  @override
  String get controlSizeLarge => 'Grande';

  @override
  String get controlSizeSubtitle =>
      'Automático sigue lo que usas: compacto con ratón o trackpad, más grande con el tacto y el lápiz.';

  @override
  String get controlSizeTitle => 'Tamaño de los controles';

  @override
  String get copied => 'Copiado';

  @override
  String get copyToClipboard => 'Copiar al portapapeles';

  @override
  String get create => 'Crear';

  @override
  String get cut => 'Cortar';

  @override
  String degreesValue(Object value) {
    return 'Giro: $value°';
  }

  @override
  String get delete => 'Eliminar';

  @override
  String get desktopSoftware => 'Aplicacion de escritorio.';

  @override
  String deviceScreenResolution(Object resolution) {
    return 'Resolucion de pantalla: $resolution';
  }

  @override
  String dimensionsValue(Object width, Object height) {
    return '$width × $height';
  }

  @override
  String get discard => 'Descartar';

  @override
  String get discardAndOpen => 'Descartar y abrir';

  @override
  String get discardCurrentDocumentQuestion => 'Descartar el documento actual?';

  @override
  String downloadAsFile(Object fileName) {
    return 'Descargar como $fileName';
  }

  @override
  String get dropFileAddLayer => 'Agregar como nueva capa';

  @override
  String get dropFileOpen => 'Abrir archivo';

  @override
  String get dropFilePrompt =>
      '¿Abrir el archivo, agregarlo como una nueva capa o dejarlo junto al lienzo como referencia?';

  @override
  String get dropFileReference => 'Usar como referencia';

  @override
  String get dropFileTitle => 'Archivo soltado';

  @override
  String get duplicate => 'Duplicar';

  @override
  String duplicatedOnLayer(Object layerName) {
    return 'Duplicado en $layerName';
  }

  @override
  String get editText => 'Editar texto';

  @override
  String get effectBlur => 'Desenfoque';

  @override
  String get effectBrightness => 'Brillo';

  @override
  String get effectContrast => 'Contraste';

  @override
  String get effectGrayscale => 'Escala de grises';

  @override
  String get effectHueRotation => 'Tono';

  @override
  String get effectIntensity => 'Intensidad';

  @override
  String get effectNoise => 'Ruido';

  @override
  String get effectPixelate => 'Pixelar';

  @override
  String get effects => 'Efectos';

  @override
  String get effectSaturation => 'Saturación';

  @override
  String get effectShadow => 'Sombra';

  @override
  String get effectSharpness => 'Nitidez';

  @override
  String get effectSize => 'Tamano';

  @override
  String get effectVignette => 'Viñeta';

  @override
  String get enterYourTextHere => 'Escribe tu texto aqui...';

  @override
  String errorProcessingFile(Object error) {
    return 'Error al procesar archivo: $error';
  }

  @override
  String errorReadingFile(Object error) {
    return 'Error al leer archivo: $error';
  }

  @override
  String get exportedLabel => 'Exportado';

  @override
  String get exportingLabel => 'Exportando...';

  @override
  String get exportLabel => 'Exportar...';

  @override
  String get exportTitle => 'Exportar';

  @override
  String get exportTooltip => 'Exportar...';

  @override
  String failedToLoadImage(Object error) {
    return 'No se pudo cargar la imagen: $error';
  }

  @override
  String fileFormatNotSupported(Object extension) {
    return 'El formato de archivo .$extension no es compatible';
  }

  @override
  String fileFormatNotSupportedOnPlatform(Object extension) {
    return 'El formato .$extension no es compatible en esta plataforma';
  }

  @override
  String get fileNotFound => 'Archivo no encontrado';

  @override
  String get fillCloseGaps => 'Cerrar huecos';

  @override
  String get fillColor => 'Color de relleno';

  @override
  String get fillExpand => 'Extender bajo las líneas';

  @override
  String get fingerTapGesturesSubtitle =>
      'En una pantalla táctil, toque con dos dedos para deshacer y con tres dedos para rehacer. Mantener pulsado abre el menú rápido.';

  @override
  String get fingerTapGesturesTitle => 'Gestos de toque con los dedos';

  @override
  String get flipHorizontalTooltip => 'Voltear horizontalmente';

  @override
  String get flipVerticalTooltip => 'Voltear verticalmente';

  @override
  String get flutterAttribution => 'Atribucion';

  @override
  String get fontColor => 'Color de fuente';

  @override
  String get fontSizeLabel => 'Tamano de fuente';

  @override
  String get fpaintLoadImage => 'fPaint Cargar imagen';

  @override
  String get fromClipboard => 'Desde el portapapeles';

  @override
  String get gestureRedo => 'Rehacer';

  @override
  String get gestureUndo => 'Deshacer';

  @override
  String get githubRepo => 'Repositorio GitHub';

  @override
  String get gradientColorAdd => 'Agregar punto de color';

  @override
  String get gradientColorRemove => 'Quitar punto de color';

  @override
  String get gradientColors => 'Colores del degradado';

  @override
  String get gradientPointColor => 'Color del punto de degradado';

  @override
  String get gradientStopPosition => 'Posición';

  @override
  String get hatchAngle => 'Ángulo';

  @override
  String get hatchCrossed => 'Rayado cruzado';

  @override
  String get hatchCurve => 'Curvatura';

  @override
  String get hatchLength => 'Longitud';

  @override
  String get hatchLineWidth => 'Grosor de línea';

  @override
  String get hatchSpacing => 'Espaciado';

  @override
  String get hatchTaper => 'Afinamiento';

  @override
  String get height => 'Alto';

  @override
  String get hexColor => 'Color Hex';

  @override
  String get hexColorCopiedToClipboard => 'Color Hex copiado al portapapeles';

  @override
  String get imageDimensionsMustBePositive => 'Las dimensiones de la imagen deben ser positivas.';

  @override
  String get imageSize => 'Tamano de la imagen...';

  @override
  String get imageSizeHint => 'Escala todas las capas al nuevo tamano.';

  @override
  String get imageSizeTitle => 'Tamano de la imagen';

  @override
  String get importLabel => 'Abrir...';

  @override
  String get importTooltip => 'Abrir...';

  @override
  String get invalidImageSizeDimensionsMustBeNumbers => 'Tamano de imagen invalido: las dimensiones deben ser numeros.';

  @override
  String get italic => 'Cursiva';

  @override
  String get keepProportions => 'Mantener proporciones';

  @override
  String get keepSaveBackupsSubtitle =>
      'Antes de sobrescribir un archivo guardado, conserva hasta 3 copias de seguridad con marca de tiempo de la version anterior.';

  @override
  String get keepSaveBackupsTitle => 'Mantener copias de seguridad al guardar';

  @override
  String get keyboardShortcuts => 'Atajos de teclado';

  @override
  String get languageEnglish => 'Ingles';

  @override
  String get languageFrench => 'Frances';

  @override
  String get languageLabel => 'Idioma';

  @override
  String get languageSpanish => 'Espanol';

  @override
  String get languageSubtitle => 'Elige el idioma de la aplicacion o usa el del sistema';

  @override
  String get languageSystem => 'Predeterminado del sistema';

  @override
  String get layerAdd => 'Agregar capa';

  @override
  String get layerAddAbove => 'Agregar una capa encima';

  @override
  String get layerBackgroundColor => 'Color de fondo';

  @override
  String get layerBlend => 'Mezcla: ';

  @override
  String get layerBlendMode => 'Modo de mezcla';

  @override
  String get layerChangeBlendMode => 'Cambiar modo de mezcla';

  @override
  String get layerClippedToBelow => 'Recortada con la capa inferior';

  @override
  String get layerClipToBelow => 'Recortar con la capa inferior';

  @override
  String get layerDelete => 'Eliminar esta capa';

  @override
  String get layerEditsLocked => 'Edicion bloqueada';

  @override
  String get layerHidden => 'Oculta';

  @override
  String get layerHide => 'Ocultar capa';

  @override
  String get layerHideAllOthers => 'Ocultar todas las demás capas';

  @override
  String layerLockedForEditing(Object layerName) {
    return 'La capa $layerName esta bloqueada para editar.';
  }

  @override
  String get layerLockEdits => 'Bloquear edición de la capa';

  @override
  String get layerLockTransparency => 'Bloquear transparencia';

  @override
  String get layerMergeBelow => 'Fusionar con la capa inferior';

  @override
  String get layerModify => 'Modificar';

  @override
  String get layerNameTitle => 'Nombre de la capa';

  @override
  String get layerOpacity => 'Opacidad: ';

  @override
  String get layerPickerNoLayerFound => 'Ninguna capa visible tiene un pixel aqui.';

  @override
  String layerPickerSelected(Object layerName) {
    return 'Capa seleccionada: $layerName';
  }

  @override
  String get layerPickerTooltip => 'Elegir capa y color del lienzo';

  @override
  String get layerReleaseClip => 'Dejar de recortar con la capa inferior';

  @override
  String get layerRename => 'Renombrar capa';

  @override
  String get layerShow => 'Mostrar capa';

  @override
  String get layerShowAll => 'Mostrar todas las capas';

  @override
  String get layerToggleVisibility => 'Ocultar/Mostrar esta capa';

  @override
  String get layerTransparencyLocked => 'Transparencia bloqueada';

  @override
  String layerTransparencyLockedForErasing(Object layerName) {
    return 'La transparencia de $layerName está bloqueada. Desbloquéala para borrar.';
  }

  @override
  String get layerUnlockEdits => 'Desbloquear edición de la capa';

  @override
  String get layerUnlockTransparency => 'Desbloquear transparencia';

  @override
  String get menuTooltip => 'Menu principal';

  @override
  String get mobileApp => 'Aplicacion movil.';

  @override
  String get moreOptions => 'Más opciones';

  @override
  String get newCanvasSize => 'Tamano del nuevo lienzo';

  @override
  String get newFromClipboard => 'Nuevo desde el portapapeles';

  @override
  String get no => 'No';

  @override
  String get openTitle => 'Abrir';

  @override
  String get paletteAddColor => 'Añadir el color actual';

  @override
  String paletteDefaultName(Object number) {
    return 'Paleta $number';
  }

  @override
  String get paletteDelete => 'Eliminar esta paleta';

  @override
  String paletteDeleted(Object name) {
    return 'Se eliminó la paleta $name';
  }

  @override
  String get paletteEmpty => 'Guarda aquí los colores que usas juntos.';

  @override
  String get paletteFromArtwork => 'Nueva a partir de esta obra';

  @override
  String get paletteFromPicture => 'Nueva a partir de una imagen';

  @override
  String get paletteName => 'Nombre de la paleta';

  @override
  String get paletteNoColors => 'Esta imagen no tiene colores que guardar.';

  @override
  String get paletteNoneYet => 'Paleta nueva';

  @override
  String get paletteOptions => 'Elegir o crear una paleta';

  @override
  String get paletteRemoveColor => 'Quitar este color';

  @override
  String get paletteRename => 'Renombrar esta paleta';

  @override
  String get palettes => 'Mis paletas';

  @override
  String paletteSaved(Object name) {
    return 'Se guardó $name en Mis paletas';
  }

  @override
  String get paste => 'Pegar';

  @override
  String get pencilSize => 'Tamaño del lápiz';

  @override
  String get penOnlyDrawingAutoEnabled => 'Lápiz detectado: ahora solo el lápiz dibuja y el tacto mueve la vista.';

  @override
  String get penOnlyDrawingSubtitle =>
      'Si esta activado, las herramientas de dibujo solo aceptan el lapiz digital; el tacto sigue disponible para navegar por el lienzo.';

  @override
  String get penOnlyDrawingTitle => 'Dibujar solo con lapiz digital';

  @override
  String percentageValue(Object value) {
    return '$value %';
  }

  @override
  String get pickColorFromCanvas => 'Tomar un color del lienzo';

  @override
  String pixelsValue(Object value) {
    return '$value píxeles';
  }

  @override
  String get platforms => 'Disponible en...';

  @override
  String get previewUnavailable => 'Vista previa no disponible';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get quickShapeSubtitle =>
      'Haga una pausa al final de un trazo para convertirlo en una línea, un arco, una elipse, un rectángulo o un polígono limpios.';

  @override
  String get quickShapeTitle => 'Ajustar formas al mantener';

  @override
  String get quitWithoutSaving => 'Salir sin guardar';

  @override
  String get recentFilesLabel => 'Recientes';

  @override
  String get referenceChoose => 'Elegir otra imagen';

  @override
  String get referenceClose => 'Cerrar la imagen de referencia';

  @override
  String get referenceFit => 'Mostrar la imagen completa';

  @override
  String get referenceMakePalette => 'Crear una paleta con esta imagen';

  @override
  String get referencePickHint => 'Toca para elegir un color. Pellizca o desplaza para ampliar.';

  @override
  String get referencePicture => 'Imagen de referencia';

  @override
  String get referenceResize => 'Cambiar el tamaño de la imagen de referencia';

  @override
  String get refreshTopColors => 'Actualizar colores';

  @override
  String get resetViewRotation => 'Restablecer rotación';

  @override
  String get resizeRotate => 'Redimensionar / Girar';

  @override
  String get rotateCanvasTooltip => 'Girar lienzo 90 grados en sentido horario';

  @override
  String get ruler => 'Regla';

  @override
  String get rulerAngle => 'Ángulo de la regla';

  @override
  String get rulerCenter => 'Centrar la regla';

  @override
  String get rulerMoveHint => 'Arrastra para mover la regla. Toca dos veces para ponerla horizontal y luego vertical.';

  @override
  String get rulerTurnHint => 'Arrastra para girar la regla sobre su otro extremo';

  @override
  String get runOnMostBrowsers => 'Funciona en la mayoria de navegadores.';

  @override
  String saveAsFile(Object fileName) {
    return 'Guardar como $fileName';
  }

  @override
  String savedBrushDefaultName(Object style, Object size) {
    return '$style de $size px';
  }

  @override
  String savedBrushDeleted(Object name) {
    return 'Se eliminó $name';
  }

  @override
  String get savedBrushes => 'Mis pinceles';

  @override
  String get savedBrushName => 'Nombre del pincel';

  @override
  String get savedBrushOptions => 'Opciones del pincel';

  @override
  String get savedBrushRename => 'Renombrar pincel';

  @override
  String get savedBrushSave => 'Guardar este pincel';

  @override
  String get savedLabel => 'Guardado';

  @override
  String get saveLabel => 'Guardar';

  @override
  String get savingLabel => 'Guardando...';

  @override
  String get scale => 'Escalar';

  @override
  String get selectionAllLayers => 'Todas las capas';

  @override
  String get selectionIsHidden => 'La seleccion esta oculta.';

  @override
  String get settings => 'Configuracion...';

  @override
  String get settingsTitle => 'Configuración';

  @override
  String get shapeArc => 'Arco';

  @override
  String get shapeEllipse => 'Elipse';

  @override
  String get shapePolygon => 'Polígono';

  @override
  String get shapePolyline => 'Polilínea';

  @override
  String get shortcutAddToSelection => 'Añadir a la selección';

  @override
  String get shortcutAlternateSeparator => 'o';

  @override
  String get shortcutCategoryEditing => 'Edición';

  @override
  String get shortcutCategoryFile => 'Operaciones de archivo';

  @override
  String get shortcutCategorySelection => 'Selección';

  @override
  String get shortcutCategoryView => 'Vista';

  @override
  String get shortcutClickCanvas => 'Clic';

  @override
  String get shortcutCopy => 'Copiar';

  @override
  String get shortcutDecreaseBrushSize => 'Reducir el tamaño del pincel';

  @override
  String get shortcutDragOrScroll => 'Arrastrar o desplazar';

  @override
  String get shortcutDragSelection => 'Arrastrar la selección';

  @override
  String get shortcutDuplicateNewLayer => 'Duplicar en una capa nueva';

  @override
  String get shortcutDuplicateSameLayer => 'Duplicar en la misma capa';

  @override
  String get shortcutEraseSelection => 'Borrar la selección';

  @override
  String get shortcutFitCanvasToView => 'Ajustar el lienzo a la vista';

  @override
  String get shortcutFloodFillSampleAllLayers => 'Relleno: muestrear todas las capas';

  @override
  String get shortcutIncreaseBrushSize => 'Aumentar el tamaño del pincel';

  @override
  String get shortcutIntersectWithSelection => 'Intersecar con la selección';

  @override
  String get shortcutNewLayer => 'Nueva capa';

  @override
  String get shortcutQuickMenu => 'Menú rápido (herramientas, colores, tamaño)';

  @override
  String get shortcutResizeBrushDrag => 'Cambiar el tamaño del pincel';

  @override
  String get shortcutRightClickOrHold => 'Clic derecho o mantener pulsado';

  @override
  String get shortcutRightDragSelection => 'Arrastrar con el botón derecho';

  @override
  String get shortcutRotateViewClockwise => 'Girar la vista en sentido horario';

  @override
  String get shortcutRotateViewCounterClockwise => 'Girar la vista en sentido antihorario';

  @override
  String get shortcutRotateViewDrag => 'Girar la vista (ratón)';

  @override
  String get shortcutRotateViewTwist => 'Girar la vista (trackpad o táctil)';

  @override
  String get shortcutSelectAll => 'Seleccionar todo';

  @override
  String get shortcutSelectLayerAtPixel => 'Seleccionar la capa del píxel tocado';

  @override
  String get shortcutSubtractFromSelection => 'Restar de la selección';

  @override
  String shortcutToolName(String tool) {
    return 'Herramienta $tool';
  }

  @override
  String get shortcutTwoFingerTwist => 'Giro con dos dedos';

  @override
  String get shortcutWandSampleAllLayers => 'Detección de bordes: muestrear todas las capas';

  @override
  String get shortcutZoomIn => 'Acercar';

  @override
  String get shortcutZoomOut => 'Alejar';

  @override
  String get sidePanelLayersSection => 'Capas';

  @override
  String get sidePanelToolsSection => 'Herramientas';

  @override
  String get startOver => 'Nuevo...';

  @override
  String get startOverTooltip => 'Nuevo...';

  @override
  String get strokeStabilizer => 'Estabilizador';

  @override
  String get symmetry => 'Simetría';

  @override
  String get symmetryBoth => 'Reflejar en cuatro cuadrantes';

  @override
  String get symmetryHorizontal => 'Reflejar arriba y abajo';

  @override
  String get symmetryMirrorSegments => 'Reflejar cada segmento';

  @override
  String get symmetryMoveCenter =>
      'Arrastre para mover el centro de simetría. Toque dos veces para volver a centrarlo.';

  @override
  String get symmetryRadial => 'Repetir alrededor del centro';

  @override
  String get symmetryResetAxis => 'Centrar el eje';

  @override
  String get symmetryRotateAxis => 'Arrastre para girar el eje de simetría';

  @override
  String get symmetrySegments => 'Segmentos';

  @override
  String get symmetryVertical => 'Reflejar izquierda y derecha';

  @override
  String get textAlignCenter => 'Centro';

  @override
  String get textAlignLeft => 'Izquierda';

  @override
  String get textAlignRight => 'Derecha';

  @override
  String get textColor => 'Color de texto';

  @override
  String get textStyle => 'Estilo de texto';

  @override
  String get toggleShell => 'Alternar interfaz';

  @override
  String get tolerance => 'Tolerancia';

  @override
  String get toolAdd => 'Agregar';

  @override
  String get toolBlurBrush => 'Pincel Desenfoque';

  @override
  String get toolBrush => 'Pincel';

  @override
  String get toolCircle => 'Círculo';

  @override
  String get toolCrop => 'Recortar';

  @override
  String get toolEraser => 'Borrador';

  @override
  String get toolFill => 'Relleno';

  @override
  String get toolHalftone => 'Semitono';

  @override
  String get toolHatching => 'Rayado';

  @override
  String get toolHatchMarks => 'Trazos de rayado';

  @override
  String get toolInvert => 'Invertir';

  @override
  String get toolLasso => 'Lazo';

  @override
  String get toolLine => 'Línea';

  @override
  String get toolLinearGradient => 'Degradado lineal';

  @override
  String get toolMagic => 'Detección de bordes';

  @override
  String get toolPaintBucket => 'Bote de pintura';

  @override
  String get toolPencil => 'Lápiz';

  @override
  String get toolRadialGradient => 'Degradado radial';

  @override
  String get toolRectangle => 'Rectángulo';

  @override
  String get toolRemove => 'Quitar';

  @override
  String get toolSectionBrush => 'Pincel';

  @override
  String get toolSectionElements => 'Elementos';

  @override
  String get toolSelectionBrush => 'Pincel de selección';

  @override
  String get toolSelector => 'Seleccionador';

  @override
  String get toolSmudge => 'Difuminar';

  @override
  String get toolSolid => 'Sólido';

  @override
  String get toolText => 'Texto';

  @override
  String topColors(Object count) {
    return 'Top $count colores';
  }

  @override
  String get trackpadPressureSubtitle =>
      'Presione mas fuerte en un trackpad Force Touch para pintar trazos de Pincel mas anchos. El Lápiz mantiene un ancho constante.';

  @override
  String get trackpadPressureTitle => 'Presion del trackpad';

  @override
  String get transform => 'Transformar';

  @override
  String get translate => 'Mover';

  @override
  String get undo => 'Deshacer';

  @override
  String get unsavedChanges => 'Cambios no guardados';

  @override
  String get unsavedChangesDiscardAndOpenPrompt =>
      'Tienes cambios no guardados. Quieres descartarlos y abrir el nuevo archivo?';

  @override
  String get unsavedChangesIndicatorTooltip => 'El documento tiene cambios no guardados';

  @override
  String get unsavedChangesQuitPrompt => 'Tienes cambios no guardados. Quieres salir de todos modos?';

  @override
  String get updateAndRestart => 'Actualizar y reiniciar';

  @override
  String updateAvailable(Object version) {
    return 'fPaint $version está disponible.';
  }

  @override
  String updateAvailableTooltip(Object version) {
    return 'Actualizar a fPaint $version y reiniciar';
  }

  @override
  String get updateCheckFailed => 'No se pudo buscar actualizaciones. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get updateChecking => 'Buscando actualizaciones...';

  @override
  String get updateFailed => 'La actualización falló';

  @override
  String get updateFailedInvalidBuild => 'La actualización descargada está dañada. Inténtalo más tarde.';

  @override
  String get updateFailedNetwork => 'No se pudo descargar la actualización. Revisa tu conexión e inténtalo de nuevo.';

  @override
  String updateFailedNotWritable(Object folder) {
    return 'fPaint no puede escribir en $folder. Mueve fPaint a una carpeta donde puedas escribir y vuelve a actualizar.';
  }

  @override
  String get updateFailedUnpack => 'No se pudo descomprimir la actualización descargada.';

  @override
  String get updateInstalling => 'Descargando la actualización...';

  @override
  String get updateUpToDate => 'fPaint está actualizado.';

  @override
  String get webBrowser => 'Navegador web';

  @override
  String get welcomeInvitation => 'Dibuja donde quieras para empezar';

  @override
  String get width => 'Ancho';
}
