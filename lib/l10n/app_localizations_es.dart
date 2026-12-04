// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Peteca';

  @override
  String get betaRibbon =>
      'BETA · Peteca todavía está en desarrollo. Algo puede cambiar o fallar.';

  @override
  String get betaShort => 'BETA · en desarrollo';

  @override
  String get closedBetaTitle => 'Peteca está en beta cerrada';

  @override
  String get closedBetaBody =>
      'La estamos probando con un grupo pequeño antes de abrirla a todos. ¡Vuelve pronto!';

  @override
  String get navSend => 'Enviar';

  @override
  String get navReceive => 'Recibir';

  @override
  String get navDropmail => 'Dropmail';

  @override
  String get navMyDrops => 'Mis envíos';

  @override
  String get account => 'Cuenta';

  @override
  String get signedInAs => 'Sesión iniciada como';

  @override
  String get tierDev => 'Dev';

  @override
  String get tierFree => 'Gratis';

  @override
  String get tierPremium => 'Premium';

  @override
  String accountWithTier(String tier) {
    return 'Cuenta · $tier';
  }

  @override
  String get signOut => 'Cerrar sesión';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Predeterminado del sistema';

  @override
  String get theme => 'Apariencia';

  @override
  String get themeSystem => 'Predeterminado del sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Cerrar';

  @override
  String get delete => 'Eliminar';

  @override
  String get retry => 'Reintentar';

  @override
  String get tryAgain => 'Intentar de nuevo';

  @override
  String get done => 'Listo';

  @override
  String get save => 'Guardar';

  @override
  String get copy => 'Copiar';

  @override
  String get refresh => 'Actualizar';

  @override
  String get codeCopied => 'Código copiado';

  @override
  String get linkCopied => 'Enlace copiado';

  @override
  String get textCopied => 'Texto copiado';

  @override
  String get expired => 'Caducado';

  @override
  String expiresIn(String time) {
    return 'Caduca en $time';
  }

  @override
  String timeLeft(String time) {
    return 'Quedan $time';
  }

  @override
  String get ending => 'terminando…';

  @override
  String durationMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String durationHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count horas',
      one: '1 hora',
    );
    return '$_temp0';
  }

  @override
  String durationDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String fileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0';
  }

  @override
  String get aTextNote => 'una nota de texto';

  @override
  String joinAnd(String a, String b) {
    return '$a y $b';
  }

  @override
  String get contentText => 'texto';

  @override
  String get setupTitle => 'Firebase no está configurado';

  @override
  String get setupBody =>
      'Copia config/firebase.env.example.json a config/firebase.env.json, completa los valores de tu proyecto y ejecuta:';

  @override
  String get authWelcomeBack => 'Te damos la bienvenida';

  @override
  String get authCreateTitle => 'Crea tu cuenta';

  @override
  String get authSignInSubtitle =>
      'Inicia sesión para enviar y recibir entre tus dispositivos.';

  @override
  String get authSignUpSubtitle => 'Una cuenta para todos tus dispositivos.';

  @override
  String get email => 'Correo electrónico';

  @override
  String get password => 'Contraseña';

  @override
  String get showPassword => 'Mostrar contraseña';

  @override
  String get hidePassword => 'Ocultar contraseña';

  @override
  String get invalidEmail => 'Introduce un correo válido';

  @override
  String get passwordTooShort => 'Al menos 6 caracteres';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get signIn => 'Iniciar sesión';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get haveAccount => '¿Ya tienes cuenta? Inicia sesión';

  @override
  String get tryWithoutAccount => 'Probar sin cuenta';

  @override
  String tryWithoutAccountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envíos gratis, sin registro',
      one: '1 envío gratis, sin registro',
    );
    return '$_temp0';
  }

  @override
  String trialBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Prueba: te quedan $count envíos gratis',
      one: 'Prueba: te queda 1 envío gratis',
      zero: 'Se acabaron tus envíos gratis',
    );
    return '$_temp0';
  }

  @override
  String get trialAccount => 'Probando Peteca, sin cuenta';

  @override
  String get trialLeave => 'Salir de la prueba';

  @override
  String get trialUsedUpTitle => 'Se acabaron tus envíos gratis';

  @override
  String get trialUsedUpBody =>
      'Crea una cuenta gratis para seguir enviando. Lo que enviaste se queda en ella, y Premium está a un toque.';

  @override
  String get notNow => 'Ahora no';

  @override
  String get errTrialNeedsAccount =>
      'Los enlaces públicos y Cercanos necesitan una cuenta.';

  @override
  String get premiumNeedsAccount => 'Crea una cuenta para comprar Premium.';

  @override
  String get newHere => '¿Eres nuevo? Crea una cuenta';

  @override
  String get resetEnterEmail =>
      'Primero escribe tu correo y luego toca «¿Olvidaste tu contraseña?».';

  @override
  String resetSent(String email) {
    return 'Te enviamos un correo para restablecer la contraseña a $email';
  }

  @override
  String get heroTitle => 'Mueve archivos entre\ntus dispositivos en segundos.';

  @override
  String get heroSubtitle =>
      'Suelta un archivo, recibe un código. Ábrelo donde quieras. Luego se quema.';

  @override
  String get featureCodeTitle => 'Código, enlace o QR';

  @override
  String get featureCodeBody =>
      'Recógelo en cualquier dispositivo, sin cables.';

  @override
  String get featureNearbyTitle => 'Cerca';

  @override
  String get featureNearbyBody =>
      'Encuentra dispositivos a tu alrededor por Bluetooth y confirma con un código.';

  @override
  String get featureBurnTitle => 'Se quema solo';

  @override
  String get featureBurnBody =>
      'Los envíos caducan y pueden desaparecer tras la primera apertura.';

  @override
  String get sendTitle => 'Enviar';

  @override
  String get sendSubtitleMobile =>
      'Elige archivos o compártelos con Peteca desde cualquier app.';

  @override
  String get sendSubtitleDesktop =>
      'Suelta archivos o texto y comparte un código, enlace o QR.';

  @override
  String get newDrop => 'Nuevo envío';

  @override
  String get dropZoneRelease => 'Suelta para añadir';

  @override
  String get dropZoneMobile => 'Elige archivos para enviar';

  @override
  String get dropZoneDesktop => 'Arrastra archivos aquí';

  @override
  String dropZoneHintMobile(int mb) {
    return 'Hasta $mb MB por envío · o Compartir → Peteca desde cualquier app';
  }

  @override
  String dropZoneHintDesktop(int mb) {
    return 'o busca · hasta $mb MB por envío';
  }

  @override
  String get browseFiles => 'Buscar archivos';

  @override
  String filesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0 · $size';
  }

  @override
  String get clearAll => 'Quitar todo';

  @override
  String removeFile(String name) {
    return 'Quitar $name';
  }

  @override
  String get textLabel => 'Texto (opcional)';

  @override
  String get textHint => 'Una nota, enlace o fragmento…';

  @override
  String get options => 'Opciones';

  @override
  String get expiresAfter => 'Caduca después de';

  @override
  String get publicLink => 'Enlace público';

  @override
  String get publicLinkHint =>
      'Cualquiera con el enlace puede abrirlo una vez, sin iniciar sesión.';

  @override
  String get burnAfterOpen => 'Quemar tras la primera apertura';

  @override
  String get burnHintPublic =>
      'Los enlaces públicos siempre se queman al abrirse.';

  @override
  String get burnHint =>
      'Solo el primer dispositivo que abra el código lo recibe.';

  @override
  String get creatingDrop => 'Creando envío…';

  @override
  String uploadingPercent(int percent) {
    return 'Subiendo… $percent%';
  }

  @override
  String get createPublicLink => 'Crear enlace público';

  @override
  String createDrop(String duration) {
    return 'Crear envío · $duration';
  }

  @override
  String get sendNearby => 'Enviar a un dispositivo cercano';

  @override
  String get nearbyPublicNote =>
      'Cerca envía en privado a un dispositivo. Desactiva Enlace público para usarlo.';

  @override
  String get deliveredBurns => 'Entregado. Se quema cuando lo abran.';

  @override
  String addedShared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se añadieron $count archivos compartidos. Elige cómo enviarlos.',
      one: 'Se añadió 1 archivo compartido. Elige cómo enviarlo.',
    );
    return '$_temp0';
  }

  @override
  String skippedFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Se omitieron $count elementos que no son archivos (aún no se admiten carpetas).',
      one:
          'Se omitió 1 elemento que no es un archivo (aún no se admiten carpetas).',
    );
    return '$_temp0';
  }

  @override
  String filePickerError(String error) {
    return 'No se pudo abrir el selector de archivos: $error';
  }

  @override
  String get dropReady => 'Envío listo';

  @override
  String get publicLinkReady => 'Enlace público listo';

  @override
  String get burnsAfterFirstOpen => 'Se quema tras la primera apertura';

  @override
  String get publicLinkOnce =>
      'Cualquiera con el enlace puede abrirlo una vez, sin iniciar sesión.';

  @override
  String get setWebUrl =>
      'Configura BURNER_WEB_URL para crear enlaces públicos.';

  @override
  String get copyCode => 'Copiar código';

  @override
  String get copyLink => 'Copiar enlace';

  @override
  String get qrLabel => 'Código QR de este envío';

  @override
  String codeSemantics(String code) {
    return 'Código $code';
  }

  @override
  String get receiveTitle => 'Recibir';

  @override
  String get receiveSubtitle =>
      'Escribe un código, pega un enlace o deja que un dispositivo cercano te encuentre.';

  @override
  String get pasteAndOpen => 'Pegar y abrir';

  @override
  String get openDrop => 'Abrir envío';

  @override
  String get codeInvalid =>
      'Escribe un código de 6 caracteres como ABC-234, o pega un enlace de Peteca.';

  @override
  String noDropFound(String code) {
    return 'No hay ningún envío con $code. Puede que haya caducado o ya se haya quemado.';
  }

  @override
  String burnFailed(String error) {
    return 'No se pudo quemar este envío: $error';
  }

  @override
  String get sectionNearby => 'Cerca';

  @override
  String savedTo(String path) {
    return 'Guardado en $path';
  }

  @override
  String savedFile(String name) {
    return 'Guardado $name';
  }

  @override
  String downloadedFile(String name) {
    return 'Descargado $name';
  }

  @override
  String get sharedWithYou => 'Compartido contigo';

  @override
  String get burnedTitle => 'Este envío ya se quemó';

  @override
  String get burnedBody =>
      'Nadie más puede abrirlo. Guarda lo que necesites antes de salir de esta página.';

  @override
  String get textSection => 'Texto';

  @override
  String get download => 'Descargar';

  @override
  String get copyText => 'Copiar texto';

  @override
  String get downloadAll => 'Descargar todo';

  @override
  String downloadFile(String name) {
    return 'Descargar $name';
  }

  @override
  String get saved => 'Guardado';

  @override
  String get historyTitle => 'Mis envíos';

  @override
  String get historySubtitle => 'Todo lo que enviaste y cómo se usó.';

  @override
  String get statSent => 'Enviados';

  @override
  String get statUploaded => 'Subidos';

  @override
  String get statReceived => 'Recibidos';

  @override
  String get statDownloaded => 'Descargados';

  @override
  String get noDropsTitle => 'Aún no hay envíos';

  @override
  String get noDropsBody =>
      'Los archivos y notas que envíes aparecen aquí hasta que caduquen.';

  @override
  String activeSection(int count) {
    return 'Activos · $count';
  }

  @override
  String pastSection(int count) {
    return 'Caducados o quemados · $count';
  }

  @override
  String get cleanUp => 'Limpiar';

  @override
  String get nothingToClean => 'No hay nada que limpiar';

  @override
  String removedOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se eliminaron $count envíos antiguos',
      one: 'Se eliminó 1 envío antiguo',
    );
    return '$_temp0';
  }

  @override
  String get deletePublicTitle => '¿Eliminar este enlace público?';

  @override
  String deleteDropTitle(String code) {
    return '¿Eliminar $code?';
  }

  @override
  String get deleteBody =>
      'El código deja de funcionar y sus archivos se eliminan. No se puede deshacer.';

  @override
  String get dropDeleted => 'Envío eliminado';

  @override
  String get statusBurned => 'Quemado';

  @override
  String openedTimes(int count) {
    return 'Abierto $count×';
  }

  @override
  String get burnOnOpen => 'Se quema al abrir';

  @override
  String get showLink => 'Mostrar enlace';

  @override
  String get showCode => 'Mostrar código';

  @override
  String get nothingHere => 'No hay nada aquí';

  @override
  String get linkUsedOrExpired => 'Este enlace caducó o ya se abrió.';

  @override
  String get linkJustOpened => 'Alguien acaba de abrir este enlace, o caducó.';

  @override
  String get openBurner => 'Abrir Peteca';

  @override
  String get getBurner => 'Obtener Peteca';

  @override
  String get someoneSentYou => 'Alguien te envió una peteca';

  @override
  String get opensOnce =>
      'Solo se abre una vez. Después el enlace deja de funcionar, así que ábrelo en el dispositivo donde quieras guardarlo.';

  @override
  String get open => 'Abrir';

  @override
  String get publicBurned => 'El enlace ya no funciona.';

  @override
  String publicDownloadWithin(int minutes) {
    return 'Descarga los archivos en los próximos $minutes minutos.';
  }

  @override
  String get publicSaveBefore =>
      'Guarda lo que necesites antes de salir de esta página.';

  @override
  String get nearbyReceiveTitle => 'Recibir de cerca';

  @override
  String get nearbyReceiveBody =>
      'Deja que los dispositivos Peteca a tu alrededor encuentren este durante 10 minutos.';

  @override
  String get beVisible => 'Hacerse visible';

  @override
  String get visible => 'Visible';

  @override
  String visibleAs(String name) {
    return 'Visible como $name';
  }

  @override
  String get visibleBody =>
      'Los dispositivos Peteca cercanos pueden pedir enviarte archivos. Tú siempre decides si aceptar.';

  @override
  String get visibleAccountOnly =>
      'Tus otros dispositivos con sesión iniciada pueden encontrar este. Activa el Bluetooth para que también puedan las personas cercanas.';

  @override
  String get visibleWeb =>
      'Tus otros dispositivos con sesión iniciada pueden encontrar este. Para que te encuentren personas cercanas, usa la app de Peteca en Ubuntu o Android.';

  @override
  String get stop => 'Detener';

  @override
  String receivingFrom(String name) {
    return 'Recibiendo de $name';
  }

  @override
  String get receivingBody =>
      'Se abrirá aquí automáticamente cuando termine la subida.';

  @override
  String get deviceName => 'Nombre del dispositivo';

  @override
  String get deviceDefaultPhone => 'Teléfono Android';

  @override
  String get deviceDefaultComputer => 'Ordenador Ubuntu';

  @override
  String get deviceDefaultBrowser => 'Navegador web';

  @override
  String get deviceNameLabel => 'Visible para dispositivos cercanos';

  @override
  String get deviceNameHelper => 'Tu correo de la cuenta se muestra al lado.';

  @override
  String wantsToSend(String name, String what) {
    return '$name quiere enviarte $what';
  }

  @override
  String filesWithSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos',
      one: '1 archivo',
    );
    return '$_temp0 ($size)';
  }

  @override
  String acceptOnlyIf(String name) {
    return 'Acepta solo si $name muestra este mismo código.';
  }

  @override
  String get decline => 'Rechazar';

  @override
  String get accept => 'Aceptar';

  @override
  String checkCodeSemantics(String digits) {
    return 'Código de verificación $digits';
  }

  @override
  String get nearbySendTitle => 'Enviar a un dispositivo cercano';

  @override
  String get nearbySendBody =>
      'Tus dispositivos con sesión iniciada y los dispositivos Peteca cercanos con «Hacerse visible» activado. El Bluetooth solo los encuentra; los archivos viajan por internet, cifrados.';

  @override
  String get nearbyEmptyHint =>
      'En el otro dispositivo, abre Peteca → Recibir → Hacerse visible.';

  @override
  String get findWithBluetooth => 'Buscar con Bluetooth';

  @override
  String get findWithBluetoothHint =>
      'Chrome y Edge pueden encontrar dispositivos Peteca a tu alrededor. Elige uno en la lista del navegador.';

  @override
  String get sectionYourDevices => 'Tus dispositivos';

  @override
  String get sectionAround => 'A tu alrededor';

  @override
  String get proximityVeryClose => 'Muy cerca';

  @override
  String get proximityClose => 'Cerca';

  @override
  String get proximityInRange => 'Al alcance';

  @override
  String get proximityYourDevice => 'Tu dispositivo';

  @override
  String waitingFor(String name) {
    return 'Esperando a $name';
  }

  @override
  String checkThat(String name) {
    return 'Comprueba que $name muestre este código y toca Aceptar allí.';
  }

  @override
  String get cancelRequest => 'Cancelar solicitud';

  @override
  String get acceptedSending => 'Aceptado, enviando…';

  @override
  String get preparing => 'Preparando';

  @override
  String percentUploaded(int percent) {
    return '$percent% subido';
  }

  @override
  String sentTo(String name) {
    return 'Enviado a $name';
  }

  @override
  String get openingOnTheirScreen => 'Ya se está abriendo en su pantalla.';

  @override
  String declinedBy(String name) {
    return '$name rechazó';
  }

  @override
  String get nothingUploaded => 'No se subió nada.';

  @override
  String get chooseAnother => 'Elegir otro dispositivo';

  @override
  String get couldntSend => 'No se pudo enviar';

  @override
  String get somethingWrong => 'Algo salió mal.';

  @override
  String get theOtherDevice => 'el otro dispositivo';

  @override
  String noAnswer(String name) {
    return '$name no respondió. La solicitud caducó.';
  }

  @override
  String get senderCancelled => 'El remitente canceló.';

  @override
  String get btOffTitle => 'El Bluetooth está desactivado';

  @override
  String get btOffBody =>
      'Activa el Bluetooth para que los dispositivos cercanos se encuentren. Los archivos siguen viajando por internet.';

  @override
  String get btDeniedTitle => 'Se necesita permiso de Bluetooth';

  @override
  String get btDeniedBody =>
      'Permite «Dispositivos cercanos» para Peteca en los ajustes del sistema y vuelve a intentarlo.';

  @override
  String get btUnsupportedTitle => 'El Bluetooth no está disponible aquí';

  @override
  String get btUnsupportedBody =>
      'Aún puedes enviar a tus propios dispositivos con sesión iniciada, o con un código o enlace.';

  @override
  String get turnOnBluetooth => 'Activar Bluetooth';

  @override
  String get errWrongCredentials => 'Correo o contraseña incorrectos.';

  @override
  String get errEmailExists => 'Ya existe una cuenta con este correo.';

  @override
  String get errInvalidEmail => 'Ese correo no es válido.';

  @override
  String get filesConsentTitle => 'Antes de tu primer envío';

  @override
  String get filesConsentIntro =>
      'Para enviar, Peteca tiene que manejar lo que compartes. Así es como:';

  @override
  String get filesConsentStored =>
      'Tus archivos y textos se suben al almacenamiento en la nube de Peteca (Google Cloud), cifrados en tránsito y en reposo.';

  @override
  String get filesConsentDeleted =>
      'Se borran cuando el envío caduca, o al abrirse si eliges quemar tras la primera apertura. Puedes borrarlos antes en Mis envíos.';

  @override
  String get filesConsentAccess =>
      'Solo quien tenga el código o el enlace, o tus propios dispositivos, puede abrirlos. Peteca no usa tu contenido para nada más.';

  @override
  String get filesConsentRights =>
      'Envía solo lo que tienes derecho a compartir.';

  @override
  String get filesConsentAgree => 'Acepto';

  @override
  String get cookieTitle => 'Cookies y almacenamiento';

  @override
  String get cookieBody =>
      'Peteca guarda en este navegador lo necesario para iniciar sesión y mantenerse segura. Si aceptas, también mide cómo se usa la app (Google Analytics) e informa errores, para mejorarla. Puedes cambiarlo después en el menú de la cuenta.';

  @override
  String get cookieAccept => 'Aceptar';

  @override
  String get cookieEssential => 'Solo esenciales';

  @override
  String get continueWithGoogle => 'Continuar con Google';

  @override
  String get errGoogleNoAccount =>
      'Todavía no hay una cuenta de Peteca para esta cuenta de Google.';

  @override
  String get errGoogleOtherAccount =>
      'Elige la cuenta de Google con la que iniciaste sesión.';

  @override
  String get errGoogleFailed =>
      'No se pudo iniciar sesión con Google. Inténtalo de nuevo.';

  @override
  String get deleteConfirmWithGoogle => 'Confirmar con Google';

  @override
  String get deleteGoogleHint =>
      'Para confirmar que eres tú, vuelve a iniciar sesión con Google.';

  @override
  String get errSignInDisabled =>
      'El inicio de sesión con correo y contraseña está desactivado en la consola de Firebase.';

  @override
  String get errTooManyAttempts => 'Demasiados intentos. Inténtalo más tarde.';

  @override
  String get errBotCheck =>
      'No pudimos confirmar que no eres un bot. Inténtalo de nuevo.';

  @override
  String get errUserDisabled => 'Esta cuenta está desactivada.';

  @override
  String get errPermissionDenied =>
      'Permiso denegado. Comprueba que las reglas de Firebase estén desplegadas.';

  @override
  String get errNotFound =>
      'No encontrado. El código puede ser incorrecto, haber caducado o ya haberse quemado.';

  @override
  String get errNotSignedIn => 'No has iniciado sesión.';

  @override
  String get errWeakPassword =>
      'La contraseña debe tener al menos 6 caracteres.';

  @override
  String get errNetwork =>
      'Error de red. Comprueba tu conexión e inténtalo de nuevo.';

  @override
  String get errEmptyDrop => 'Añade texto o al menos un archivo.';

  @override
  String errTextTooLong(int max) {
    return 'El texto es demasiado largo (máx. $max caracteres).';
  }

  @override
  String errTooManyFiles(int max) {
    return 'Demasiados archivos (máx. $max por envío).';
  }

  @override
  String get errTtlTooLong => 'La caducidad puede ser de 7 días como máximo.';

  @override
  String errDropTooLarge(int mb) {
    return 'Un envío puede tener como máximo $mb MB.';
  }

  @override
  String errTierDropTooLarge(int mb) {
    return 'Este envío supera el límite de tu plan de $mb MB por envío.';
  }

  @override
  String get errDropmailPremium => 'Dropmail es parte de Premium.';

  @override
  String errTierQuota(int mb) {
    return 'Has alcanzado tu límite de envío ($mb MB al día). Inténtalo más tarde.';
  }

  @override
  String get maintenanceTitle => 'Peteca está en pausa';

  @override
  String get maintenanceBody =>
      'Estamos haciendo mantenimiento. Inténtalo de nuevo en un rato.';

  @override
  String get maintenanceCheckAgain => 'Comprobar de nuevo';

  @override
  String get termsTitle => 'Términos de uso';

  @override
  String get termsIntro => 'Antes de empezar, lee y acepta estos términos.';

  @override
  String get termsContent =>
      '1. Comparte solo lo que tengas derecho a compartir. Nada ilegal, abusivo o dañino, ni malware.\n\n2. Los envíos son temporales. Caducan o se queman al abrirse, y Peteca no garantiza la entrega ni guarda copias.\n\n3. Cualquiera que tenga el código o el enlace puede abrir un envío. Peteca no cifra los archivos de extremo a extremo, así que no compartas secretos que no estés dispuesto a exponer.\n\n4. Peteca se ofrece tal cual, sin garantía. El uso puede limitarse, pausarse o suspenderse, por ejemplo por abuso o mantenimiento.\n\n5. Registramos que aceptaste estos términos (versión y fecha).';

  @override
  String get termsAccept => 'Acepto';

  @override
  String get termsDecline => 'Rechazar y cerrar sesión';

  @override
  String get termsLoadError =>
      'No se pudo cargar tu cuenta. Comprueba tu conexión.';

  @override
  String get trayOpen => 'Abrir Peteca';

  @override
  String get traySendFiles => 'Enviar archivos…';

  @override
  String get trayReceive => 'Recibir un código';

  @override
  String get trayBeVisible => 'Visible para cercanos';

  @override
  String get trayStartAtLogin => 'Iniciar con Ubuntu';

  @override
  String get trayQuit => 'Salir de Peteca';

  @override
  String get showInFolder => 'Mostrar en la carpeta';

  @override
  String get stayVisible => 'Seguir visible';

  @override
  String get stayVisibleHint => 'Sigue recibiendo aunque Peteca esté cerrado.';

  @override
  String get visibleToEveryone => 'Visible para quien esté cerca';

  @override
  String get visibleToEveryoneHint =>
      'Cualquiera con Peteca cerca puede enviarte. Desactivado: solo tus dispositivos.';

  @override
  String acceptAlways(String name) {
    return 'Aceptar siempre de $name';
  }

  @override
  String notifReceivedTitle(String name) {
    return 'Recibido de $name';
  }

  @override
  String notifReceivedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos guardados',
      one: '1 archivo guardado',
    );
    return '$_temp0';
  }

  @override
  String get notifReceivedText => 'Una nota de texto';

  @override
  String notifReceivedFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'No se pudieron guardar $count archivos',
      one: 'No se pudo guardar 1 archivo',
    );
    return '$_temp0';
  }

  @override
  String get notifTapToReview => 'Toca para revisar';

  @override
  String notifCheckCode(String code) {
    return 'Código $code · toca para revisar';
  }

  @override
  String andMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'y $count archivos más',
      one: 'y 1 archivo más',
    );
    return '$_temp0';
  }

  @override
  String get backgroundTitle => 'Peteca está visible cerca';

  @override
  String backgroundBody(String name) {
    return 'Listo para recibir como $name';
  }

  @override
  String textFrom(String name) {
    return 'Texto de $name';
  }

  @override
  String updateAvailable(String version) {
    return 'Peteca $version está disponible';
  }

  @override
  String updateReady(String version) {
    return 'Peteca $version está listo para instalar';
  }

  @override
  String updateDownloading(String version, int percent) {
    return 'Descargando Peteca $version… $percent%';
  }

  @override
  String get updateInstalling => 'Instalando la actualización…';

  @override
  String updateFailed(String version) {
    return 'No se pudo actualizar a $version';
  }

  @override
  String get updateNow => 'Actualizar';

  @override
  String get updateRestart => 'Actualizar y reiniciar';

  @override
  String get updateLater => 'Más tarde';

  @override
  String get automaticUpdates => 'Actualizaciones automáticas';

  @override
  String get shareDiagnostics => 'Compartir uso e informes de errores';

  @override
  String get checkForUpdates => 'Buscar actualizaciones';

  @override
  String get plans => 'Planes';

  @override
  String get premiumTitle => 'Peteca Premium';

  @override
  String get premiumSubtitle =>
      'Envíos más grandes y tu propio Dropmail. Pagas una vez, sin suscripción.';

  @override
  String get premiumFeatureDrops => 'Envíos de hasta 80, 150 o 250 MB';

  @override
  String get premiumFeatureDropmail =>
      'Dropmail: envía a tus propios dispositivos, aunque estén apagados';

  @override
  String get premiumFeatureDaily => 'Hasta 2 GB al día';

  @override
  String get premiumFeatureOnce =>
      'Pagas una vez con PIX o tarjeta. No se renueva solo.';

  @override
  String get premiumFeatureOncePlay =>
      'Pagas una vez con Google Play. No se renueva solo.';

  @override
  String get premiumSizeLabel => 'Tamaño por envío';

  @override
  String get premiumDurationLabel => 'Por cuánto tiempo';

  @override
  String premiumMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mes',
    );
    return '$_temp0';
  }

  @override
  String get premiumYear => '1 año';

  @override
  String premiumPerMonth(String price) {
    return '$price/mes';
  }

  @override
  String premiumSave(int percent) {
    return 'Ahorra $percent%';
  }

  @override
  String premiumPay(String price) {
    return 'Pagar $price';
  }

  @override
  String premiumActive(int mb, String date) {
    return 'Premium $mb MB hasta el $date';
  }

  @override
  String get premiumExtend =>
      'Si compras de nuevo, el tiempo se suma a tu plan.';

  @override
  String get premiumSandbox => 'Modo de prueba: no se cobra nada de verdad.';

  @override
  String get premiumWaiting => 'Esperando la confirmación del pago…';

  @override
  String get premiumWaitingHint =>
      'Termina el pago en la página que se abrió. Esto se actualiza solo.';

  @override
  String get premiumCheckAgain => 'Ya pagué, comprobar de nuevo';

  @override
  String get premiumActivated => 'Premium activado. ¡Disfrútalo!';

  @override
  String get premiumUnavailable =>
      'Las compras no están disponibles en este dispositivo ahora.';

  @override
  String get premiumTestersOnly => 'Los pagos de prueba son solo para testers.';

  @override
  String get dropmailSubtitle =>
      'Archivos y notas que te envías a ti. Todos los dispositivos con tu cuenta los reciben, aunque estuvieran apagados.';

  @override
  String get dropmailEmpty => 'Nada por aquí todavía';

  @override
  String get dropmailEmptyHint =>
      'En Enviar, elige A mi Dropmail. Tus otros dispositivos lo reciben la próxima vez que abran Peteca.';

  @override
  String get dropmailLockedTitle => 'Dropmail es parte de Premium';

  @override
  String get dropmailLockedBody =>
      'Envía archivos a tus propios dispositivos como un buzón. Esperan hasta 7 días, aunque el dispositivo esté apagado.';

  @override
  String get seePlans => 'Ver planes';

  @override
  String get sendToDropmail => 'A mi Dropmail';

  @override
  String get sentToDropmail =>
      'En tu Dropmail. Tus otros dispositivos lo reciben al abrir Peteca.';

  @override
  String dropmailFrom(String name, String when) {
    return 'De $name · $when';
  }

  @override
  String get dropmailNew => 'Nuevo';

  @override
  String get dropmailRemove => 'Quitar de Dropmail';

  @override
  String get dropmailRemoved => 'Quitado de todos tus dispositivos.';

  @override
  String notifDropmailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuevos en Dropmail',
      one: 'Nuevo en Dropmail',
    );
    return '$_temp0';
  }

  @override
  String notifDropmailBody(String name) {
    return 'De $name';
  }

  @override
  String get checkoutOpened =>
      'Termina el pago en el navegador. Tu plan se activa cuando se confirme el pago.';

  @override
  String get checkoutFailed => 'No se pudo abrir la página de pago.';

  @override
  String get help => 'Ayuda y soporte';

  @override
  String get faqTitle => 'Preguntas frecuentes';

  @override
  String get faqSendQ => '¿Cómo envío archivos?';

  @override
  String get faqSendA =>
      'En Enviar, arrastra los archivos (o elígelos) y crea el envío. Comparte el código, el enlace o el QR; el otro dispositivo lo abre en Recibir. Cercanos envía directo a un dispositivo a tu lado.';

  @override
  String get faqExpiryQ => '¿Cuánto duran los envíos?';

  @override
  String get faqExpiryA =>
      'Tú eliges: de 10 minutos a 7 días. Los envíos que se queman al abrir desaparecen tras la primera apertura, y los enlaces públicos siempre se queman al abrirse.';

  @override
  String get faqNearbyQ => '¿Por qué no veo mi otro dispositivo cerca?';

  @override
  String get faqNearbyA =>
      'Ambos dispositivos deben tener la sesión iniciada y el que recibe debe estar visible (Recibir → Ser visible). Tus dispositivos siempre se encuentran; las personas cercanas necesitan el Bluetooth activado. Un navegador solo ve tus propios dispositivos.';

  @override
  String get faqLimitsQ => '¿Cuáles son los límites?';

  @override
  String faqLimitsA(int dropMb, int dayMb) {
    return 'En el plan gratuito: hasta $dropMb MB por envío y $dayMb MB al día, 20 archivos por envío. Premium sube un envío a 80, 150 o 250 MB y suma Dropmail.';
  }

  @override
  String get faqDownloadsQ => '¿Dónde quedan las descargas?';

  @override
  String get faqDownloadsA =>
      'Ubuntu: tu carpeta Descargas. Android: Download/Peteca. Web: las descargas del navegador. Toca Mostrar en la carpeta después de descargar para abrirla.';

  @override
  String get faqPrivacyQ => '¿Es privado?';

  @override
  String get faqPrivacyA =>
      'Solo los usuarios con sesión iniciada pueden abrir envíos, y solo con el código o el enlace. Los archivos no tienen cifrado de extremo a extremo, así que no envíes secretos que no estés dispuesto a exponer.';

  @override
  String get faqDataQ => '¿Qué datos recoge Peteca?';

  @override
  String get faqDataA =>
      'Eventos de uso anónimos (como \"se envió algo\", su tamaño y cuánto tardó) e informes de errores, para corregir fallos y mejorar la app. Usan un id aleatorio de este dispositivo, nunca tu correo, códigos, nombres de archivo ni textos. Desactívalo en el menú de la cuenta: Compartir uso e informes de errores.';

  @override
  String get supportStillNeed => '¿Aún necesitas ayuda?';

  @override
  String get supportStillNeedBody =>
      'Abre un ticket y cuéntanos qué pasó. Te responderemos por correo.';

  @override
  String get ticketOpen => 'Abrir un ticket';

  @override
  String get ticketCategory => 'Tema';

  @override
  String get ticketCategoryBug => 'Algo no funciona';

  @override
  String get ticketCategoryQuestion => 'Pregunta';

  @override
  String get ticketCategoryBilling => 'Planes y pagos';

  @override
  String get ticketCategoryOther => 'Otro';

  @override
  String get ticketSubject => 'Asunto';

  @override
  String get ticketMessage => '¿Qué pasó?';

  @override
  String get ticketSend => 'Enviar ticket';

  @override
  String ticketCreated(String ref) {
    return 'Ticket #$ref creado';
  }

  @override
  String get ticketCreatedBody =>
      'Lo recibimos. Para que lo veamos enseguida, envíanoslo también:';

  @override
  String get ticketCreatedNoContact =>
      'Lo recibimos y te responderemos por correo.';

  @override
  String get ticketByEmail => 'Enviar por correo';

  @override
  String get ticketByTelegram => 'Enviar por Telegram';

  @override
  String get ticketsMine => 'Tus tickets';

  @override
  String get ticketStatusOpen => 'Abierto';

  @override
  String get ticketStatusAnswered => 'Respondido';

  @override
  String get ticketStatusClosed => 'Cerrado';

  @override
  String get errTicketEmpty => 'Añade un asunto y un mensaje.';

  @override
  String errTicketTooLong(int max) {
    return 'Es demasiado largo. Usa menos de $max caracteres.';
  }

  @override
  String get deleteAccount => 'Eliminar cuenta';

  @override
  String get deleteAccountTitle => '¿Eliminar tu cuenta?';

  @override
  String get deleteAccountBody =>
      'Esto elimina para siempre tu cuenta, tus envíos y sus archivos, y tus tickets de soporte. No se puede deshacer. Escribe tu contraseña para confirmar.';

  @override
  String get accountDeleted => 'Tu cuenta fue eliminada.';

  @override
  String get windowMinimize => 'Minimizar';

  @override
  String get windowMaximize => 'Maximizar';

  @override
  String get windowRestore => 'Restaurar';

  @override
  String get closeTitle => '¿Mantener Peteca en la barra superior?';

  @override
  String get closeBody =>
      'Peteca puede seguir funcionando en la barra superior para que lo abras cuando quieras y sigas visible para dispositivos cercanos.';

  @override
  String get closeKeep => 'Mantener en la barra';

  @override
  String get closeQuit => 'Salir';
}
