// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get about => 'À propos de fPaint';

  @override
  String aboutVersion(Object version, Object build) {
    return 'Version $version (compilation $build)';
  }

  @override
  String get addAsNewLayer => 'Ajouter comme nouveau calque';

  @override
  String get addText => 'Ajouter du texte';

  @override
  String get apply => 'Appliquer';

  @override
  String get availablePlatforms => 'Plateformes disponibles';

  @override
  String get back => 'Retour';

  @override
  String get blendModeColorBurnDescription =>
      'Assombrit la destination en augmentant le contraste basé sur la couleur source.';

  @override
  String get blendModeColorBurnLabel => 'Densité couleur +';

  @override
  String get blendModeColorDescription =>
      'Utilise la teinte et la saturation de la source, mais conserve la luminance de la destination.';

  @override
  String get blendModeColorDodgeDescription =>
      'Éclaircit la destination en réduisant le contraste basé sur la couleur source.';

  @override
  String get blendModeColorDodgeLabel => 'Densité couleur -';

  @override
  String get blendModeColorLabel => 'Couleur';

  @override
  String get blendModeDarkenDescription => 'Conserve la couleur la plus sombre des pixels source et destination.';

  @override
  String get blendModeDarkenLabel => 'Obscurcir';

  @override
  String get blendModeDifferenceDescription =>
      'Soustrait la plus sombre des couleurs source et destination de la plus claire.';

  @override
  String get blendModeDifferenceLabel => 'Différence';

  @override
  String get blendModeExclusionDescription => 'Semblable à Différence, mais avec moins de contraste.';

  @override
  String get blendModeExclusionLabel => 'Exclusion';

  @override
  String get blendModeHardLightDescription =>
      'Applique multiplication ou écran selon l\'intensité de la couleur source, créant un contraste fort.';

  @override
  String get blendModeHardLightLabel => 'Lumière crue';

  @override
  String get blendModeHueDescription =>
      'Utilise la teinte de la source et la saturation et luminance de la destination.';

  @override
  String get blendModeHueLabel => 'Teinte';

  @override
  String get blendModeLightenDescription => 'Conserve la couleur la plus claire des pixels source et destination.';

  @override
  String get blendModeLightenLabel => 'Éclaircir';

  @override
  String get blendModeLinearDodgeDescription => 'Additionne les couleurs source et destination, plafonné au blanc.';

  @override
  String get blendModeLinearDodgeLabel => 'Densité linéaire - (ajout)';

  @override
  String get blendModeLuminosityDescription =>
      'Utilise la luminance de la source et la teinte et saturation de la destination.';

  @override
  String get blendModeLuminosityLabel => 'Luminosité';

  @override
  String get blendModeMultiplyDescription =>
      'Multiplie les couleurs source et destination, produisant une sortie plus sombre.';

  @override
  String get blendModeMultiplyLabel => 'Produit';

  @override
  String get blendModeNormalDescription => 'Place l\'image source sur la destination sans mélange.';

  @override
  String get blendModeNormalLabel => 'Normal';

  @override
  String get blendModeOverlayDescription =>
      'Combine les modes multiplication et écran : assombrit les zones sombres et éclaircit les zones claires.';

  @override
  String get blendModeOverlayLabel => 'Incrustation';

  @override
  String get blendModeSaturationDescription =>
      'Utilise la saturation de la source et la teinte et luminance de la destination.';

  @override
  String get blendModeSaturationLabel => 'Saturation';

  @override
  String get blendModeScreenDescription =>
      'Multiplie les inverses de la source et de la destination, produisant une sortie plus claire.';

  @override
  String get blendModeScreenLabel => 'Superposition';

  @override
  String get blendModeSoftLightDescription =>
      'Adoucit le contraste en assombrissant ou éclaircissant la destination selon la source.';

  @override
  String get blendModeSoftLightLabel => 'Lumière tamisée';

  @override
  String get bold => 'Gras';

  @override
  String get browseFiles => 'Parcourir...';

  @override
  String get brushCategoryInking => 'Encrage';

  @override
  String get brushCategoryLines => 'Lignes';

  @override
  String get brushCategorySketching => 'Esquisse';

  @override
  String get brushColor => 'Couleur du pinceau';

  @override
  String get brushLibrary => 'Bibliothèque de pinceaux';

  @override
  String get brushSize => 'Taille du pinceau';

  @override
  String get brushSizeSliderEdgeLeft => 'Gauche';

  @override
  String get brushSizeSliderEdgeRight => 'Droite';

  @override
  String get brushSizeSliderEdgeSubtitle =>
      'Affiché sur la toile quand le panneau latéral est réduit ou fermé. Placez-le sous votre main libre.';

  @override
  String get brushSizeSliderEdgeTitle => 'Curseur de taille du pinceau';

  @override
  String get brushStyle => 'Style de pinceau';

  @override
  String get brushStyleCrossHatch => 'Hachures croisées';

  @override
  String get brushStyleDash => 'Tiret';

  @override
  String get brushStyleDashDot => 'Tiret-point';

  @override
  String get brushStyleDotted => 'Pointille';

  @override
  String get brushStyleGrain => 'Granuleux';

  @override
  String get brushStyleHatch => 'Hachures';

  @override
  String get brushStyleHatchMarks => 'Traits de hachure';

  @override
  String get brushStyleSlash => 'Barre oblique';

  @override
  String get brushStyleSoft => 'Doux';

  @override
  String get brushStyleSolid => 'Continu';

  @override
  String get cancel => 'Annuler';

  @override
  String get canvas => 'Taille de la toile...';

  @override
  String get canvasDimensionsMustBePositive => 'Les dimensions de la toile doivent etre positives.';

  @override
  String get canvasSizeTitle => 'Taille de la toile';

  @override
  String get checkForUpdates => 'Rechercher les mises à jour';

  @override
  String get close => 'Fermer';

  @override
  String get colorHue => 'Teinte';

  @override
  String get colorLabel => 'Couleur';

  @override
  String get colorLightness => 'Luminosité';

  @override
  String get colorOpacity => 'Opacité';

  @override
  String get colorPickerModeSliders => 'Curseurs';

  @override
  String get colorPickerModeWheel => 'Roue';

  @override
  String get colorTolerance => 'Tolérance de couleur';

  @override
  String colorUsage(Object percentage) {
    return 'Utilisation $percentage';
  }

  @override
  String get contentAlignment => 'Alignement du contenu';

  @override
  String get controlSizeAutomatic => 'Automatique';

  @override
  String get controlSizeCompact => 'Compacte';

  @override
  String get controlSizeLarge => 'Grande';

  @override
  String get controlSizeSubtitle =>
      'Automatique suit votre saisie : compacte à la souris ou au trackpad, plus grande au toucher et au stylet.';

  @override
  String get controlSizeTitle => 'Taille des commandes';

  @override
  String get copied => 'Copie';

  @override
  String get copyToClipboard => 'Copier dans le presse-papiers';

  @override
  String get create => 'Creer';

  @override
  String get cut => 'Couper';

  @override
  String degreesValue(Object value) {
    return 'Rotation : $value°';
  }

  @override
  String get delete => 'Supprimer';

  @override
  String get desktopSoftware => 'Application de bureau.';

  @override
  String deviceScreenResolution(Object resolution) {
    return 'Resolution de l\'ecran: $resolution';
  }

  @override
  String dimensionsValue(Object width, Object height) {
    return '$width × $height';
  }

  @override
  String get discard => 'Ignorer';

  @override
  String get discardAndOpen => 'Ignorer et ouvrir';

  @override
  String get discardCurrentDocumentQuestion => 'Ignorer le document actuel ?';

  @override
  String downloadAsFile(Object fileName) {
    return 'Telecharger en tant que $fileName';
  }

  @override
  String get dropFileAddLayer => 'Ajouter comme nouveau calque';

  @override
  String get dropFileOpen => 'Ouvrir le fichier';

  @override
  String get dropFilePrompt =>
      'Ouvrir le fichier, l’ajouter comme nouveau calque ou le garder à côté du canevas comme référence ?';

  @override
  String get dropFileReference => 'Utiliser comme référence';

  @override
  String get dropFileTitle => 'Fichier déposé';

  @override
  String get duplicate => 'Dupliquer';

  @override
  String duplicatedOnLayer(Object layerName) {
    return 'Duplique sur $layerName';
  }

  @override
  String get editText => 'Modifier le texte';

  @override
  String get effectBlur => 'Flou';

  @override
  String get effectBrightness => 'Luminosité';

  @override
  String get effectContrast => 'Contraste';

  @override
  String get effectGrayscale => 'Niveaux de gris';

  @override
  String get effectHueRotation => 'Teinte';

  @override
  String get effectIntensity => 'Intensité';

  @override
  String get effectNoise => 'Bruit';

  @override
  String get effectPixelate => 'Pixéliser';

  @override
  String get effects => 'Effets';

  @override
  String get effectSaturation => 'Saturation des couleurs';

  @override
  String get effectShadow => 'Ombre';

  @override
  String get effectSharpness => 'Netteté';

  @override
  String get effectSize => 'Taille';

  @override
  String get effectVignette => 'Vignetage';

  @override
  String get enterYourTextHere => 'Saisissez votre texte ici...';

  @override
  String errorProcessingFile(Object error) {
    return 'Erreur de traitement du fichier : $error';
  }

  @override
  String errorReadingFile(Object error) {
    return 'Erreur de lecture du fichier : $error';
  }

  @override
  String get exportedLabel => 'Exporté';

  @override
  String get exportingLabel => 'Exportation...';

  @override
  String get exportLabel => 'Exporter...';

  @override
  String get exportTitle => 'Exporter';

  @override
  String get exportTooltip => 'Exporter...';

  @override
  String failedToLoadImage(Object error) {
    return 'Echec du chargement de l\'image : $error';
  }

  @override
  String fileFormatNotSupported(Object extension) {
    return 'Le format de fichier .$extension n\'est pas pris en charge';
  }

  @override
  String fileFormatNotSupportedOnPlatform(Object extension) {
    return 'Le format .$extension n\'est pas pris en charge sur cette plateforme';
  }

  @override
  String get fileNotFound => 'Fichier non trouvé';

  @override
  String get fillCloseGaps => 'Combler les ouvertures';

  @override
  String get fillColor => 'Couleur de remplissage';

  @override
  String get fillExpand => 'Étendre sous les traits';

  @override
  String get fingerTapGesturesSubtitle =>
      'Sur un écran tactile, touchez avec deux doigts pour annuler et avec trois doigts pour rétablir. Un appui prolongé ouvre le menu rapide.';

  @override
  String get fingerTapGesturesTitle => 'Gestes de toucher des doigts';

  @override
  String get flipHorizontalTooltip => 'Retourner horizontalement';

  @override
  String get flipVerticalTooltip => 'Retourner verticalement';

  @override
  String get flutterAttribution => 'Attribution';

  @override
  String get fontColor => 'Couleur de police';

  @override
  String get fontSizeLabel => 'Taille de police';

  @override
  String get fpaintLoadImage => 'fPaint Charger une image';

  @override
  String get fromClipboard => 'Depuis le presse-papiers';

  @override
  String get gestureRedo => 'Rétablir';

  @override
  String get gestureUndo => 'Annuler';

  @override
  String get githubRepo => 'Depot GitHub';

  @override
  String get gradientColorAdd => 'Ajouter une étape de couleur';

  @override
  String get gradientColorRemove => 'Supprimer une étape de couleur';

  @override
  String get gradientColors => 'Couleurs du dégradé';

  @override
  String get gradientPointColor => 'Couleur du point de degrade';

  @override
  String get gradientStopPosition => 'Emplacement';

  @override
  String get hatchAngle => 'Inclinaison';

  @override
  String get hatchCrossed => 'Hachures croisées';

  @override
  String get hatchCurve => 'Courbure';

  @override
  String get hatchLength => 'Longueur';

  @override
  String get hatchLineWidth => 'Épaisseur de trait';

  @override
  String get hatchSpacing => 'Espacement';

  @override
  String get hatchTaper => 'Effilage';

  @override
  String get height => 'Hauteur';

  @override
  String get hexColor => 'Couleur Hex';

  @override
  String get hexColorCopiedToClipboard => 'Couleur Hex copiee dans le presse-papiers';

  @override
  String get imageDimensionsMustBePositive => 'Les dimensions de l\'image doivent etre positives.';

  @override
  String get imageSize => 'Taille de l\'image...';

  @override
  String get imageSizeHint => 'Redimensionne tous les calques a la nouvelle taille.';

  @override
  String get imageSizeTitle => 'Taille de l\'image';

  @override
  String get importLabel => 'Ouvrir...';

  @override
  String get importTooltip => 'Ouvrir...';

  @override
  String get invalidImageSizeDimensionsMustBeNumbers =>
      'Taille d\'image invalide: les dimensions doivent etre des nombres.';

  @override
  String get italic => 'Italique';

  @override
  String get keepProportions => 'Conserver les proportions';

  @override
  String get keepSaveBackupsSubtitle =>
      'Avant d\'ecraser un fichier enregistre, conservez jusqu\'a 3 sauvegardes horodatees de la version precedente.';

  @override
  String get keepSaveBackupsTitle => 'Conserver des sauvegardes a l\'enregistrement';

  @override
  String get keyboardShortcuts => 'Raccourcis clavier';

  @override
  String get languageEnglish => 'Anglais';

  @override
  String get languageFrench => 'Francais';

  @override
  String get languageLabel => 'Langue';

  @override
  String get languageSpanish => 'Espagnol';

  @override
  String get languageSubtitle => 'Choisissez la langue de l\'application ou suivez le systeme';

  @override
  String get languageSystem => 'Systeme';

  @override
  String get layerAdd => 'Ajouter un calque';

  @override
  String get layerAddAbove => 'Ajouter un calque au-dessus';

  @override
  String get layerBackgroundColor => 'Couleur d\'arrière-plan';

  @override
  String get layerBlend => 'Fusion : ';

  @override
  String get layerBlendMode => 'Mode de fusion';

  @override
  String get layerChangeBlendMode => 'Changer le mode de fusion';

  @override
  String get layerClippedToBelow => 'Écrêté sur le calque inférieur';

  @override
  String get layerClipToBelow => 'Écrêter sur le calque inférieur';

  @override
  String get layerDelete => 'Supprimer ce calque';

  @override
  String get layerEditsLocked => 'Modification verrouillee';

  @override
  String get layerHidden => 'Masqué';

  @override
  String get layerHide => 'Masquer le calque';

  @override
  String get layerHideAllOthers => 'Masquer tous les autres calques';

  @override
  String layerLockedForEditing(Object layerName) {
    return 'Le calque $layerName est verrouille pour la modification.';
  }

  @override
  String get layerLockEdits => 'Verrouiller la modification du calque';

  @override
  String get layerLockTransparency => 'Verrouiller la transparence';

  @override
  String get layerMergeBelow => 'Fusionner avec le calque inférieur';

  @override
  String get layerModify => 'Modifier';

  @override
  String get layerNameTitle => 'Nom du calque';

  @override
  String get layerOpacity => 'Opacité : ';

  @override
  String get layerPickerNoLayerFound => 'Aucun calque visible n\'a de pixel ici.';

  @override
  String layerPickerSelected(Object layerName) {
    return 'Calque selectionne : $layerName';
  }

  @override
  String get layerPickerTooltip => 'Choisir le calque et la couleur sur la toile';

  @override
  String get layerReleaseClip => 'Ne plus écrêter sur le calque inférieur';

  @override
  String get layerRename => 'Renommer le calque';

  @override
  String get layerShow => 'Afficher le calque';

  @override
  String get layerShowAll => 'Afficher tous les calques';

  @override
  String get layerToggleVisibility => 'Masquer/Afficher ce calque';

  @override
  String get layerTransparencyLocked => 'Transparence verrouillée';

  @override
  String layerTransparencyLockedForErasing(Object layerName) {
    return 'La transparence de $layerName est verrouillée. Déverrouillez-la pour gommer.';
  }

  @override
  String get layerUnlockEdits => 'Deverrouiller la modification du calque';

  @override
  String get layerUnlockTransparency => 'Déverrouiller la transparence';

  @override
  String get menuTooltip => 'Menu principal';

  @override
  String get mobileApp => 'Application mobile.';

  @override
  String get moreOptions => 'Plus d\'options';

  @override
  String get newCanvasSize => 'Nouvelle taille de toile';

  @override
  String get newFromClipboard => 'Importé du Presse-papiers';

  @override
  String get no => 'Non';

  @override
  String get openTitle => 'Ouvrir';

  @override
  String get paletteAddColor => 'Ajouter la couleur actuelle';

  @override
  String paletteDefaultName(Object number) {
    return 'Nouvelle palette $number';
  }

  @override
  String get paletteDelete => 'Supprimer cette palette';

  @override
  String paletteDeleted(Object name) {
    return 'Palette $name supprimée';
  }

  @override
  String get paletteEmpty => 'Gardez ici les couleurs que vous utilisez ensemble.';

  @override
  String get paletteFromArtwork => 'Nouvelle à partir de cette œuvre';

  @override
  String get paletteFromPicture => 'Nouvelle à partir d’une image';

  @override
  String get paletteName => 'Nom de la palette';

  @override
  String get paletteNoColors => 'Cette image n’a pas de couleurs à garder.';

  @override
  String get paletteNoneYet => 'Nouvelle palette';

  @override
  String get paletteOptions => 'Choisir ou créer une palette';

  @override
  String get paletteRemoveColor => 'Retirer cette couleur';

  @override
  String get paletteRename => 'Renommer cette palette';

  @override
  String get palettes => 'Mes palettes';

  @override
  String paletteSaved(Object name) {
    return '$name ajoutée à Mes palettes';
  }

  @override
  String get paste => 'Coller';

  @override
  String get pencilSize => 'Taille du crayon';

  @override
  String get penOnlyDrawingAutoEnabled =>
      'Stylet détecté : désormais seul le stylet dessine, le toucher déplace la vue.';

  @override
  String get penOnlyDrawingSubtitle =>
      'Lorsque cette option est activee, les outils de dessin acceptent uniquement le stylet; le toucher reste disponible pour naviguer sur la toile.';

  @override
  String get penOnlyDrawingTitle => 'Dessin au stylet uniquement';

  @override
  String percentageValue(Object value) {
    return '$value %';
  }

  @override
  String get pickColorFromCanvas => 'Prélever une couleur sur la toile';

  @override
  String pixelsValue(Object value) {
    return '$value pixels';
  }

  @override
  String get platforms => 'Disponible sur...';

  @override
  String get previewUnavailable => 'Aperçu indisponible';

  @override
  String get privacyPolicy => 'Politique de confidentialité';

  @override
  String get quickShapeSubtitle =>
      'Marquez une pause à la fin d\'un trait pour le transformer en ligne, arc, ovale, rectangle ou polygone net.';

  @override
  String get quickShapeTitle => 'Formes nettes par maintien';

  @override
  String get quitWithoutSaving => 'Quitter sans enregistrer';

  @override
  String get recentFilesLabel => 'Récents';

  @override
  String get referenceChoose => 'Choisir une autre image';

  @override
  String get referenceClose => 'Fermer l’image de référence';

  @override
  String get referenceFit => 'Afficher l’image entière';

  @override
  String get referenceMakePalette => 'Créer une palette avec cette image';

  @override
  String get referencePickHint => 'Touchez pour choisir une couleur. Pincez ou défilez pour zoomer.';

  @override
  String get referencePicture => 'Image de référence';

  @override
  String get referenceResize => 'Redimensionner l’image de référence';

  @override
  String get refreshTopColors => 'Actualiser les couleurs';

  @override
  String get resetViewRotation => 'Réinitialiser la rotation';

  @override
  String get resizeRotate => 'Redimensionner / Pivoter';

  @override
  String get rotateCanvasTooltip => 'Pivoter la toile de 90 degres sens horaire';

  @override
  String get ruler => 'Règle';

  @override
  String get rulerAngle => 'Angle de la règle';

  @override
  String get rulerCenter => 'Centrer la règle';

  @override
  String get rulerMoveHint =>
      'Faites glisser pour déplacer la règle. Touchez deux fois pour la mettre à l\'horizontale, puis à la verticale.';

  @override
  String get rulerTurnHint => 'Faites glisser pour faire pivoter la règle autour de son autre extrémité';

  @override
  String get runOnMostBrowsers => 'Fonctionne sur la plupart des navigateurs.';

  @override
  String saveAsFile(Object fileName) {
    return 'Enregistrer sous $fileName';
  }

  @override
  String savedBrushDefaultName(Object style, Object size) {
    return '$style de $size px';
  }

  @override
  String savedBrushDeleted(Object name) {
    return '$name supprimé';
  }

  @override
  String get savedBrushes => 'Mes pinceaux';

  @override
  String get savedBrushName => 'Nom du pinceau';

  @override
  String get savedBrushOptions => 'Options du pinceau';

  @override
  String get savedBrushRename => 'Renommer le pinceau';

  @override
  String get savedBrushSave => 'Enregistrer ce pinceau';

  @override
  String get savedLabel => 'Enregistre';

  @override
  String get saveLabel => 'Enregistrer';

  @override
  String get savingLabel => 'Enregistrement...';

  @override
  String get scale => 'Mettre a l\'echelle';

  @override
  String get selectionAllLayers => 'Tous les calques';

  @override
  String get selectionIsHidden => 'La selection est masquee.';

  @override
  String get settings => 'Parametres...';

  @override
  String get settingsTitle => 'Paramètres';

  @override
  String get shapeArc => 'Arc de cercle';

  @override
  String get shapeEllipse => 'Ovale';

  @override
  String get shapePolygon => 'Polygone';

  @override
  String get shapePolyline => 'Ligne brisée';

  @override
  String get shortcutAddToSelection => 'Ajouter à la sélection';

  @override
  String get shortcutAlternateSeparator => 'ou';

  @override
  String get shortcutCategoryEditing => 'Édition';

  @override
  String get shortcutCategoryFile => 'Opérations sur les fichiers';

  @override
  String get shortcutCategorySelection => 'Sélection';

  @override
  String get shortcutCategoryView => 'Affichage';

  @override
  String get shortcutClickCanvas => 'Clic';

  @override
  String get shortcutCopy => 'Copier';

  @override
  String get shortcutDecreaseBrushSize => 'Réduire la taille du pinceau';

  @override
  String get shortcutDragOrScroll => 'Glisser ou défiler';

  @override
  String get shortcutDragSelection => 'Faire glisser la sélection';

  @override
  String get shortcutDuplicateNewLayer => 'Dupliquer sur un nouveau calque';

  @override
  String get shortcutDuplicateSameLayer => 'Dupliquer sur le même calque';

  @override
  String get shortcutEraseSelection => 'Effacer la sélection';

  @override
  String get shortcutFitCanvasToView => 'Ajuster la toile à la vue';

  @override
  String get shortcutFloodFillSampleAllLayers => 'Remplissage : échantillonner tous les calques';

  @override
  String get shortcutIncreaseBrushSize => 'Augmenter la taille du pinceau';

  @override
  String get shortcutIntersectWithSelection => 'Intersecter avec la sélection';

  @override
  String get shortcutNewLayer => 'Nouveau calque';

  @override
  String get shortcutQuickMenu => 'Menu rapide (outils, couleurs, taille)';

  @override
  String get shortcutResizeBrushDrag => 'Redimensionner le pinceau';

  @override
  String get shortcutRightClickOrHold => 'Clic droit ou appui prolongé';

  @override
  String get shortcutRightDragSelection => 'Glisser avec le bouton droit';

  @override
  String get shortcutRotateViewClockwise => 'Pivoter la vue dans le sens horaire';

  @override
  String get shortcutRotateViewCounterClockwise => 'Pivoter la vue dans le sens antihoraire';

  @override
  String get shortcutRotateViewDrag => 'Pivoter la vue (souris)';

  @override
  String get shortcutRotateViewTwist => 'Pivoter la vue (trackpad ou tactile)';

  @override
  String get shortcutSelectAll => 'Tout sélectionner';

  @override
  String get shortcutSelectLayerAtPixel => 'Sélectionner le calque du pixel touché';

  @override
  String get shortcutSubtractFromSelection => 'Soustraire de la sélection';

  @override
  String shortcutToolName(String tool) {
    return 'Outil $tool';
  }

  @override
  String get shortcutTwoFingerTwist => 'Rotation à deux doigts';

  @override
  String get shortcutWandSampleAllLayers => 'Détection des contours : échantillonner tous les calques';

  @override
  String get shortcutZoomIn => 'Zoom avant';

  @override
  String get shortcutZoomOut => 'Zoom arrière';

  @override
  String get sidePanelLayersSection => 'Calques';

  @override
  String get sidePanelToolsSection => 'Outils';

  @override
  String get startOver => 'Nouveau...';

  @override
  String get startOverTooltip => 'Nouveau...';

  @override
  String get strokeStabilizer => 'Stabilisateur';

  @override
  String get symmetry => 'Symétrie';

  @override
  String get symmetryBoth => 'Miroir dans les quatre quadrants';

  @override
  String get symmetryHorizontal => 'Miroir haut et bas';

  @override
  String get symmetryMirrorSegments => 'Refléter chaque segment';

  @override
  String get symmetryMoveCenter =>
      'Faites glisser pour déplacer le centre de symétrie. Touchez deux fois pour le recentrer.';

  @override
  String get symmetryRadial => 'Répéter autour du centre';

  @override
  String get symmetryResetAxis => 'Centrer l\'axe';

  @override
  String get symmetryRotateAxis => 'Faites glisser pour faire pivoter l\'axe de symétrie';

  @override
  String get symmetrySegments => 'Nombre de segments';

  @override
  String get symmetryVertical => 'Miroir gauche et droite';

  @override
  String get textAlignCenter => 'Centre';

  @override
  String get textAlignLeft => 'Gauche';

  @override
  String get textAlignRight => 'Droite';

  @override
  String get textColor => 'Couleur du texte';

  @override
  String get textStyle => 'Style du texte';

  @override
  String get toggleShell => 'Afficher ou masquer l\'interface';

  @override
  String get tolerance => 'Tolérance';

  @override
  String get toolAdd => 'Ajouter';

  @override
  String get toolBlurBrush => 'Pinceau Flou';

  @override
  String get toolBrush => 'Pinceau';

  @override
  String get toolCircle => 'Cercle';

  @override
  String get toolCrop => 'Recadrer';

  @override
  String get toolEraser => 'Gomme';

  @override
  String get toolFill => 'Remplissage';

  @override
  String get toolHalftone => 'Demi-teinte';

  @override
  String get toolHatching => 'Hachures';

  @override
  String get toolHatchMarks => 'Traits de hachure';

  @override
  String get toolInvert => 'Inverser';

  @override
  String get toolLasso => 'Lasso libre';

  @override
  String get toolLine => 'Ligne';

  @override
  String get toolLinearGradient => 'Dégradé linéaire';

  @override
  String get toolMagic => 'Détection de contours';

  @override
  String get toolPaintBucket => 'Pot de peinture';

  @override
  String get toolPencil => 'Crayon';

  @override
  String get toolRadialGradient => 'Dégradé radial';

  @override
  String get toolRectangle => 'Rectangulaire';

  @override
  String get toolRemove => 'Retirer';

  @override
  String get toolSectionBrush => 'Pinceau';

  @override
  String get toolSectionElements => 'Éléments';

  @override
  String get toolSelectionBrush => 'Pinceau de sélection';

  @override
  String get toolSelector => 'Sélecteur';

  @override
  String get toolSmudge => 'Estomper';

  @override
  String get toolSolid => 'Uni';

  @override
  String get toolText => 'Texte';

  @override
  String topColors(Object count) {
    return 'Top $count couleurs';
  }

  @override
  String get trackpadPressureSubtitle =>
      'Appuyez plus fort sur un trackpad Force Touch pour peindre des traits de Pinceau plus larges. Le Crayon garde une largeur constante.';

  @override
  String get trackpadPressureTitle => 'Pression du trackpad';

  @override
  String get transform => 'Transformer';

  @override
  String get translate => 'Deplacer';

  @override
  String get undo => 'Annuler';

  @override
  String get unsavedChanges => 'Modifications non enregistrees';

  @override
  String get unsavedChangesDiscardAndOpenPrompt =>
      'Vous avez des modifications non enregistrees. Voulez-vous les ignorer et ouvrir le nouveau fichier ?';

  @override
  String get unsavedChangesIndicatorTooltip => 'Le document contient des modifications non enregistrees';

  @override
  String get unsavedChangesQuitPrompt =>
      'Vous avez des modifications non enregistrees. Voulez-vous quitter quand meme ?';

  @override
  String get updateAndRestart => 'Mettre à jour et redémarrer';

  @override
  String updateAvailable(Object version) {
    return 'fPaint $version est disponible.';
  }

  @override
  String updateAvailableTooltip(Object version) {
    return 'Mettre à jour vers fPaint $version et redémarrer';
  }

  @override
  String get updateCheckFailed => 'Impossible de rechercher les mises à jour. Vérifiez votre connexion et réessayez.';

  @override
  String get updateChecking => 'Recherche de mises à jour...';

  @override
  String get updateFailed => 'Échec de la mise à jour';

  @override
  String get updateFailedInvalidBuild => 'La mise à jour téléchargée est endommagée. Réessayez plus tard.';

  @override
  String get updateFailedNetwork =>
      'La mise à jour n\'a pas pu être téléchargée. Vérifiez votre connexion et réessayez.';

  @override
  String updateFailedNotWritable(Object folder) {
    return 'fPaint ne peut pas écrire dans $folder. Déplacez fPaint dans un dossier où vous pouvez écrire, puis relancez la mise à jour.';
  }

  @override
  String get updateFailedUnpack => 'La mise à jour téléchargée n\'a pas pu être décompressée.';

  @override
  String get updateInstalling => 'Téléchargement de la mise à jour...';

  @override
  String get updateUpToDate => 'fPaint est à jour.';

  @override
  String get webBrowser => 'Navigateur Web';

  @override
  String get welcomeInvitation => 'Dessinez où vous voulez pour commencer';

  @override
  String get width => 'Largeur';
}
