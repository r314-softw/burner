// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Peteca';

  @override
  String get betaRibbon =>
      'BETA · A Peteca ainda está em desenvolvimento. Algo pode mudar ou falhar.';

  @override
  String get betaShort => 'BETA · em desenvolvimento';

  @override
  String get closedBetaTitle => 'A Peteca está em beta fechado';

  @override
  String get closedBetaBody =>
      'Estamos testando com um grupo pequeno antes de abrir para todo mundo. Volte em breve!';

  @override
  String get navSend => 'Enviar';

  @override
  String get navReceive => 'Receber';

  @override
  String get navDropmail => 'Dropmail';

  @override
  String get navMyDrops => 'Meus envios';

  @override
  String get account => 'Conta';

  @override
  String get signedInAs => 'Conectado como';

  @override
  String get tierDev => 'Dev';

  @override
  String get tierFree => 'Grátis';

  @override
  String get tierPremium => 'Premium';

  @override
  String accountWithTier(String tier) {
    return 'Conta · $tier';
  }

  @override
  String get signOut => 'Sair';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Padrão do sistema';

  @override
  String get theme => 'Aparência';

  @override
  String get themeSystem => 'Padrão do sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get cancel => 'Cancelar';

  @override
  String get close => 'Fechar';

  @override
  String get delete => 'Excluir';

  @override
  String get retry => 'Tentar de novo';

  @override
  String get tryAgain => 'Tentar novamente';

  @override
  String get done => 'Pronto';

  @override
  String get save => 'Salvar';

  @override
  String get copy => 'Copiar';

  @override
  String get refresh => 'Atualizar';

  @override
  String get codeCopied => 'Código copiado';

  @override
  String get linkCopied => 'Link copiado';

  @override
  String get textCopied => 'Texto copiado';

  @override
  String get expired => 'Expirado';

  @override
  String expiresIn(String time) {
    return 'Expira em $time';
  }

  @override
  String timeLeft(String time) {
    return 'Faltam $time';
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
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String fileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '1 arquivo',
    );
    return '$_temp0';
  }

  @override
  String get aTextNote => 'uma nota de texto';

  @override
  String joinAnd(String a, String b) {
    return '$a e $b';
  }

  @override
  String get contentText => 'texto';

  @override
  String get setupTitle => 'O Firebase não está configurado';

  @override
  String get setupBody =>
      'Copie config/firebase.env.example.json para config/firebase.env.json, preencha os valores do seu projeto e execute:';

  @override
  String get authWelcomeBack => 'Boas-vindas de volta';

  @override
  String get authCreateTitle => 'Crie sua conta';

  @override
  String get authSignInSubtitle =>
      'Entre para enviar e receber entre seus dispositivos.';

  @override
  String get authSignUpSubtitle => 'Uma conta para todos os seus dispositivos.';

  @override
  String get email => 'E-mail';

  @override
  String get password => 'Senha';

  @override
  String get showPassword => 'Mostrar senha';

  @override
  String get hidePassword => 'Ocultar senha';

  @override
  String get invalidEmail => 'Digite um e-mail válido';

  @override
  String get passwordTooShort => 'Pelo menos 6 caracteres';

  @override
  String get forgotPassword => 'Esqueceu a senha?';

  @override
  String get signIn => 'Entrar';

  @override
  String get createAccount => 'Criar conta';

  @override
  String get haveAccount => 'Já tem uma conta? Entre';

  @override
  String get tryWithoutAccount => 'Experimentar sem conta';

  @override
  String tryWithoutAccountHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envios grátis, sem cadastro',
      one: '1 envio grátis, sem cadastro',
    );
    return '$_temp0';
  }

  @override
  String trialBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Teste: restam $count envios grátis',
      one: 'Teste: resta 1 envio grátis',
      zero: 'Seus envios grátis acabaram',
    );
    return '$_temp0';
  }

  @override
  String get trialAccount => 'Experimentando a Peteca, sem conta';

  @override
  String get trialLeave => 'Sair do teste';

  @override
  String get trialUsedUpTitle => 'Seus envios grátis acabaram';

  @override
  String get trialUsedUpBody =>
      'Crie uma conta grátis para continuar enviando. O que você enviou fica nela, e o Premium está a um toque.';

  @override
  String get notNow => 'Agora não';

  @override
  String get errTrialNeedsAccount =>
      'Links públicos e Por perto precisam de uma conta.';

  @override
  String get premiumNeedsAccount => 'Crie uma conta para comprar o Premium.';

  @override
  String get newHere => 'Novo por aqui? Crie uma conta';

  @override
  String get resetEnterEmail =>
      'Digite seu e-mail primeiro e depois toque em \"Esqueceu a senha?\".';

  @override
  String resetSent(String email) {
    return 'Enviamos um e-mail de redefinição de senha para $email';
  }

  @override
  String get heroTitle => 'Mova arquivos entre\nseus dispositivos em segundos.';

  @override
  String get heroSubtitle =>
      'Solte um arquivo, receba um código. Abra em qualquer lugar. Depois ele queima.';

  @override
  String get featureCodeTitle => 'Código, link ou QR';

  @override
  String get featureCodeBody => 'Pegue em qualquer dispositivo, sem cabos.';

  @override
  String get featureNearbyTitle => 'Por perto';

  @override
  String get featureNearbyBody =>
      'Encontre dispositivos ao seu redor por Bluetooth e confirme com um código.';

  @override
  String get featureBurnTitle => 'Queima sozinho';

  @override
  String get featureBurnBody =>
      'Os envios expiram e podem sumir depois da primeira abertura.';

  @override
  String get sendTitle => 'Enviar';

  @override
  String get sendSubtitleMobile =>
      'Escolha arquivos ou compartilhe com a Peteca de qualquer app.';

  @override
  String get sendSubtitleDesktop =>
      'Solte arquivos ou texto e compartilhe um código, link ou QR.';

  @override
  String get newDrop => 'Novo envio';

  @override
  String get dropZoneRelease => 'Solte para adicionar';

  @override
  String get dropZoneMobile => 'Escolha arquivos para enviar';

  @override
  String get dropZoneDesktop => 'Arraste arquivos para cá';

  @override
  String dropZoneHintMobile(int mb) {
    return 'Até $mb MB por envio · ou Compartilhar → Peteca de qualquer app';
  }

  @override
  String dropZoneHintDesktop(int mb) {
    return 'ou procure · até $mb MB por envio';
  }

  @override
  String get browseFiles => 'Procurar arquivos';

  @override
  String filesSummary(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '1 arquivo',
    );
    return '$_temp0 · $size';
  }

  @override
  String get clearAll => 'Limpar tudo';

  @override
  String removeFile(String name) {
    return 'Remover $name';
  }

  @override
  String get textLabel => 'Texto (opcional)';

  @override
  String get textHint => 'Uma nota, link ou trecho…';

  @override
  String get options => 'Opções';

  @override
  String get expiresAfter => 'Expira depois de';

  @override
  String get publicLink => 'Link público';

  @override
  String get publicLinkHint =>
      'Qualquer pessoa com o link pode abrir uma vez, sem entrar.';

  @override
  String get burnAfterOpen => 'Queimar após a primeira abertura';

  @override
  String get burnHintPublic =>
      'Links públicos sempre queimam ao serem abertos.';

  @override
  String get burnHint => 'Só o primeiro dispositivo a abrir o código recebe.';

  @override
  String get creatingDrop => 'Criando envio…';

  @override
  String uploadingPercent(int percent) {
    return 'Enviando… $percent%';
  }

  @override
  String get createPublicLink => 'Criar link público';

  @override
  String createDrop(String duration) {
    return 'Criar envio · $duration';
  }

  @override
  String get sendNearby => 'Enviar para um dispositivo próximo';

  @override
  String get nearbyPublicNote =>
      'Por perto envia em particular para um dispositivo. Desative Link público para usar.';

  @override
  String get deliveredBurns => 'Entregue. Ele queima depois que abrirem.';

  @override
  String addedShared(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos compartilhados adicionados. Escolha como enviar.',
      one: '1 arquivo compartilhado adicionado. Escolha como enviar.',
    );
    return '$_temp0';
  }

  @override
  String skippedFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count itens ignorados por não serem arquivos (pastas ainda não são suportadas).',
      one:
          '1 item ignorado por não ser um arquivo (pastas ainda não são suportadas).',
    );
    return '$_temp0';
  }

  @override
  String filePickerError(String error) {
    return 'Não foi possível abrir o seletor de arquivos: $error';
  }

  @override
  String get dropReady => 'Envio pronto';

  @override
  String get publicLinkReady => 'Link público pronto';

  @override
  String get burnsAfterFirstOpen => 'Queima após a primeira abertura';

  @override
  String get publicLinkOnce =>
      'Qualquer pessoa com o link pode abrir uma vez, sem precisar entrar.';

  @override
  String get setWebUrl => 'Defina BURNER_WEB_URL para criar links públicos.';

  @override
  String get copyCode => 'Copiar código';

  @override
  String get copyLink => 'Copiar link';

  @override
  String get qrLabel => 'QR code deste envio';

  @override
  String codeSemantics(String code) {
    return 'Código $code';
  }

  @override
  String get receiveTitle => 'Receber';

  @override
  String get receiveSubtitle =>
      'Digite um código, cole um link ou deixe um dispositivo próximo encontrar você.';

  @override
  String get pasteAndOpen => 'Colar e abrir';

  @override
  String get openDrop => 'Abrir envio';

  @override
  String get codeInvalid =>
      'Digite um código de 6 caracteres como ABC-234 ou cole um link da Peteca.';

  @override
  String noDropFound(String code) {
    return 'Nenhum envio encontrado para $code. Ele pode ter expirado ou já ter queimado.';
  }

  @override
  String burnFailed(String error) {
    return 'Não foi possível queimar este envio: $error';
  }

  @override
  String get sectionNearby => 'Por perto';

  @override
  String savedTo(String path) {
    return 'Salvo em $path';
  }

  @override
  String savedFile(String name) {
    return '$name salvo';
  }

  @override
  String downloadedFile(String name) {
    return '$name baixado';
  }

  @override
  String get sharedWithYou => 'Compartilhado com você';

  @override
  String get burnedTitle => 'Este envio já queimou';

  @override
  String get burnedBody =>
      'Ninguém mais pode abrir. Salve o que precisar antes de sair desta página.';

  @override
  String get textSection => 'Texto';

  @override
  String get download => 'Baixar';

  @override
  String get copyText => 'Copiar texto';

  @override
  String get downloadAll => 'Baixar tudo';

  @override
  String downloadFile(String name) {
    return 'Baixar $name';
  }

  @override
  String get saved => 'Salvo';

  @override
  String get historyTitle => 'Meus envios';

  @override
  String get historySubtitle => 'Tudo o que você enviou e como foi usado.';

  @override
  String get statSent => 'Enviados';

  @override
  String get statUploaded => 'Enviados (dados)';

  @override
  String get statReceived => 'Recebidos';

  @override
  String get statDownloaded => 'Baixados';

  @override
  String get noDropsTitle => 'Nenhum envio ainda';

  @override
  String get noDropsBody =>
      'Arquivos e notas que você enviar aparecem aqui até expirarem.';

  @override
  String activeSection(int count) {
    return 'Ativos · $count';
  }

  @override
  String pastSection(int count) {
    return 'Expirados ou queimados · $count';
  }

  @override
  String get cleanUp => 'Limpar';

  @override
  String get nothingToClean => 'Nada para limpar';

  @override
  String removedOld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count envios antigos removidos',
      one: '1 envio antigo removido',
    );
    return '$_temp0';
  }

  @override
  String get deletePublicTitle => 'Excluir este link público?';

  @override
  String deleteDropTitle(String code) {
    return 'Excluir $code?';
  }

  @override
  String get deleteBody =>
      'O código para de funcionar e os arquivos são excluídos. Isso não pode ser desfeito.';

  @override
  String get dropDeleted => 'Envio excluído';

  @override
  String get statusBurned => 'Queimado';

  @override
  String openedTimes(int count) {
    return 'Aberto $count×';
  }

  @override
  String get burnOnOpen => 'Queima ao abrir';

  @override
  String get showLink => 'Mostrar link';

  @override
  String get showCode => 'Mostrar código';

  @override
  String get nothingHere => 'Nada por aqui';

  @override
  String get linkUsedOrExpired => 'Este link expirou ou já foi aberto.';

  @override
  String get linkJustOpened =>
      'Alguém acabou de abrir este link, ou ele expirou.';

  @override
  String get openBurner => 'Abrir a Peteca';

  @override
  String get getBurner => 'Conhecer a Peteca';

  @override
  String get someoneSentYou => 'Alguém te enviou uma peteca';

  @override
  String get opensOnce =>
      'Ele abre só uma vez. Depois o link para de funcionar, então abra no dispositivo onde quer guardar.';

  @override
  String get open => 'Abrir';

  @override
  String get publicBurned => 'O link não funciona mais.';

  @override
  String publicDownloadWithin(int minutes) {
    return 'Baixe os arquivos nos próximos $minutes minutos.';
  }

  @override
  String get publicSaveBefore =>
      'Salve o que precisar antes de sair desta página.';

  @override
  String get nearbyReceiveTitle => 'Receber de perto';

  @override
  String get nearbyReceiveBody =>
      'Deixe dispositivos Peteca ao seu redor encontrarem este por 10 minutos.';

  @override
  String get beVisible => 'Ficar visível';

  @override
  String get visible => 'Visível';

  @override
  String visibleAs(String name) {
    return 'Visível como $name';
  }

  @override
  String get visibleBody =>
      'Dispositivos Peteca próximos podem pedir para te enviar arquivos. Você sempre decide se aceita.';

  @override
  String get visibleAccountOnly =>
      'Seus outros dispositivos conectados podem encontrar este. Ative o Bluetooth para que pessoas próximas também possam.';

  @override
  String get visibleWeb =>
      'Seus outros dispositivos conectados podem encontrar este. Para ser encontrado por pessoas próximas, use o app da Peteca no Ubuntu ou Android.';

  @override
  String get stop => 'Parar';

  @override
  String receivingFrom(String name) {
    return 'Recebendo de $name';
  }

  @override
  String get receivingBody =>
      'Abre aqui automaticamente quando o envio terminar.';

  @override
  String get deviceName => 'Nome do dispositivo';

  @override
  String get deviceDefaultPhone => 'Celular Android';

  @override
  String get deviceDefaultComputer => 'Computador Ubuntu';

  @override
  String get deviceDefaultBrowser => 'Navegador web';

  @override
  String get deviceNameLabel => 'Mostrado para dispositivos próximos';

  @override
  String get deviceNameHelper => 'O e-mail da sua conta aparece ao lado.';

  @override
  String wantsToSend(String name, String what) {
    return '$name quer te enviar $what';
  }

  @override
  String filesWithSize(int count, String size) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos',
      one: '1 arquivo',
    );
    return '$_temp0 ($size)';
  }

  @override
  String acceptOnlyIf(String name) {
    return 'Aceite só se $name mostrar este mesmo código.';
  }

  @override
  String get decline => 'Recusar';

  @override
  String get accept => 'Aceitar';

  @override
  String checkCodeSemantics(String digits) {
    return 'Código de verificação $digits';
  }

  @override
  String get nearbySendTitle => 'Enviar para um dispositivo próximo';

  @override
  String get nearbySendBody =>
      'Seus dispositivos conectados e dispositivos Peteca próximos com \"Ficar visível\" ativado. O Bluetooth só os encontra; os arquivos vão pela internet, criptografados.';

  @override
  String get nearbyEmptyHint =>
      'No outro dispositivo, abra Peteca → Receber → Ficar visível.';

  @override
  String get findWithBluetooth => 'Procurar com Bluetooth';

  @override
  String get findWithBluetoothHint =>
      'Chrome e Edge podem encontrar dispositivos Peteca ao seu redor. Escolha um na lista do navegador.';

  @override
  String get sectionYourDevices => 'Seus dispositivos';

  @override
  String get sectionAround => 'Ao seu redor';

  @override
  String get proximityVeryClose => 'Muito perto';

  @override
  String get proximityClose => 'Perto';

  @override
  String get proximityInRange => 'No alcance';

  @override
  String get proximityYourDevice => 'Seu dispositivo';

  @override
  String waitingFor(String name) {
    return 'Aguardando $name';
  }

  @override
  String checkThat(String name) {
    return 'Confira se $name mostra este código e toque em Aceitar lá.';
  }

  @override
  String get cancelRequest => 'Cancelar pedido';

  @override
  String get acceptedSending => 'Aceito, enviando…';

  @override
  String get preparing => 'Preparando';

  @override
  String percentUploaded(int percent) {
    return '$percent% enviado';
  }

  @override
  String sentTo(String name) {
    return 'Enviado para $name';
  }

  @override
  String get openingOnTheirScreen => 'Já está abrindo na tela da outra pessoa.';

  @override
  String declinedBy(String name) {
    return '$name recusou';
  }

  @override
  String get nothingUploaded => 'Nada foi enviado.';

  @override
  String get chooseAnother => 'Escolher outro dispositivo';

  @override
  String get couldntSend => 'Não foi possível enviar';

  @override
  String get somethingWrong => 'Algo deu errado.';

  @override
  String get theOtherDevice => 'o outro dispositivo';

  @override
  String noAnswer(String name) {
    return '$name não respondeu. O pedido expirou.';
  }

  @override
  String get senderCancelled => 'Quem enviou cancelou.';

  @override
  String get btOffTitle => 'O Bluetooth está desligado';

  @override
  String get btOffBody =>
      'Ligue o Bluetooth para que dispositivos próximos se encontrem. Os arquivos continuam indo pela internet.';

  @override
  String get btDeniedTitle => 'Permissão de Bluetooth necessária';

  @override
  String get btDeniedBody =>
      'Permita \"Dispositivos próximos\" para a Peteca nas configurações do sistema e tente de novo.';

  @override
  String get btUnsupportedTitle => 'O Bluetooth não está disponível aqui';

  @override
  String get btUnsupportedBody =>
      'Você ainda pode enviar para seus próprios dispositivos conectados, ou com um código ou link.';

  @override
  String get turnOnBluetooth => 'Ligar o Bluetooth';

  @override
  String get errWrongCredentials => 'E-mail ou senha incorretos.';

  @override
  String get errEmailExists => 'Já existe uma conta com este e-mail.';

  @override
  String get errInvalidEmail => 'Esse e-mail não é válido.';

  @override
  String get filesConsentTitle => 'Antes do seu primeiro envio';

  @override
  String get filesConsentIntro =>
      'Para enviar, a Peteca precisa lidar com o que você compartilha. Funciona assim:';

  @override
  String get filesConsentStored =>
      'Seus arquivos e textos são enviados ao armazenamento em nuvem da Peteca (Google Cloud), criptografados no envio e no armazenamento.';

  @override
  String get filesConsentDeleted =>
      'Eles são apagados quando o envio expira, ou ao serem abertos se você escolher queimar após a primeira abertura. Você pode apagá-los antes em Meus envios.';

  @override
  String get filesConsentAccess =>
      'Só quem tiver o código ou o link, ou os seus próprios dispositivos, consegue abrir. A Peteca não usa o seu conteúdo para mais nada.';

  @override
  String get filesConsentRights =>
      'Envie só o que você tem o direito de compartilhar.';

  @override
  String get filesConsentAgree => 'Concordo';

  @override
  String get cookieTitle => 'Cookies e armazenamento';

  @override
  String get cookieBody =>
      'A Peteca guarda neste navegador o necessário para você entrar e para a segurança. Se você aceitar, ela também mede como o app é usado (Google Analytics) e relata erros, para melhorar. Dá para mudar depois no menu da conta.';

  @override
  String get cookieAccept => 'Aceitar';

  @override
  String get cookieEssential => 'Só essenciais';

  @override
  String get continueWithGoogle => 'Continuar com o Google';

  @override
  String get errGoogleNoAccount =>
      'Ainda não há uma conta da Peteca para esta conta do Google.';

  @override
  String get errGoogleOtherAccount =>
      'Escolha a conta do Google com que você entrou.';

  @override
  String get errGoogleFailed =>
      'Não deu para entrar com o Google. Tente de novo.';

  @override
  String get deleteConfirmWithGoogle => 'Confirmar com o Google';

  @override
  String get deleteGoogleHint =>
      'Para confirmar que é você, entre com o Google de novo.';

  @override
  String get errSignInDisabled =>
      'O login com e-mail e senha está desativado no console do Firebase.';

  @override
  String get errTooManyAttempts => 'Muitas tentativas. Tente mais tarde.';

  @override
  String get errBotCheck =>
      'Não conseguimos confirmar que você não é um robô. Tente de novo.';

  @override
  String get errUserDisabled => 'Esta conta foi desativada.';

  @override
  String get errPermissionDenied =>
      'Permissão negada. Verifique se as regras do Firebase foram publicadas.';

  @override
  String get errNotFound =>
      'Não encontrado. O código pode estar errado, ter expirado ou já ter queimado.';

  @override
  String get errNotSignedIn => 'Você não está conectado.';

  @override
  String get errWeakPassword => 'A senha precisa ter pelo menos 6 caracteres.';

  @override
  String get errNetwork =>
      'Erro de rede. Verifique sua conexão e tente de novo.';

  @override
  String get errEmptyDrop => 'Adicione um texto ou pelo menos um arquivo.';

  @override
  String errTextTooLong(int max) {
    return 'O texto é longo demais (máx. $max caracteres).';
  }

  @override
  String errTooManyFiles(int max) {
    return 'Arquivos demais (máx. $max por envio).';
  }

  @override
  String get errTtlTooLong => 'A validade pode ser de no máximo 7 dias.';

  @override
  String errDropTooLarge(int mb) {
    return 'Um envio pode ter no máximo $mb MB.';
  }

  @override
  String errTierDropTooLarge(int mb) {
    return 'Este envio passa do limite do seu plano de $mb MB por envio.';
  }

  @override
  String get errDropmailPremium => 'O Dropmail faz parte do Premium.';

  @override
  String errTierQuota(int mb) {
    return 'Você atingiu seu limite de envio ($mb MB por dia). Tente mais tarde.';
  }

  @override
  String get maintenanceTitle => 'A Peteca está em pausa';

  @override
  String get maintenanceBody =>
      'Estamos fazendo manutenção. Tente novamente daqui a pouco.';

  @override
  String get maintenanceCheckAgain => 'Verificar de novo';

  @override
  String get termsTitle => 'Termos de uso';

  @override
  String get termsIntro => 'Antes de começar, leia e aceite estes termos.';

  @override
  String get termsContent =>
      '1. Compartilhe apenas o que você tem direito de compartilhar. Nada ilegal, abusivo ou nocivo, nem malware.\n\n2. Os envios são temporários. Expiram ou queimam ao serem abertos, e a Peteca não garante a entrega nem guarda cópias.\n\n3. Qualquer pessoa com o código ou o link pode abrir um envio. A Peteca não criptografa os arquivos de ponta a ponta, então não compartilhe segredos que você não aceita expor.\n\n4. A Peteca é oferecido como está, sem garantia. O uso pode ser limitado, pausado ou suspenso, por exemplo por abuso ou manutenção.\n\n5. Registramos que você aceitou estes termos (versão e data).';

  @override
  String get termsAccept => 'Eu aceito';

  @override
  String get termsDecline => 'Recusar e sair';

  @override
  String get termsLoadError =>
      'Não foi possível carregar sua conta. Verifique sua conexão.';

  @override
  String get trayOpen => 'Abrir a Peteca';

  @override
  String get traySendFiles => 'Enviar arquivos…';

  @override
  String get trayReceive => 'Receber um código';

  @override
  String get trayBeVisible => 'Visível para quem está perto';

  @override
  String get trayStartAtLogin => 'Iniciar com o Ubuntu';

  @override
  String get trayQuit => 'Sair da Peteca';

  @override
  String get showInFolder => 'Mostrar na pasta';

  @override
  String get stayVisible => 'Continuar visível';

  @override
  String get stayVisibleHint =>
      'Continue recebendo mesmo com a Peteca fechado.';

  @override
  String get visibleToEveryone => 'Visível para quem está perto';

  @override
  String get visibleToEveryoneHint =>
      'Qualquer pessoa com a Peteca por perto pode enviar para você. Desativado: só seus dispositivos.';

  @override
  String acceptAlways(String name) {
    return 'Sempre aceitar de $name';
  }

  @override
  String notifReceivedTitle(String name) {
    return 'Recebido de $name';
  }

  @override
  String notifReceivedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arquivos salvos',
      one: '1 arquivo salvo',
    );
    return '$_temp0';
  }

  @override
  String get notifReceivedText => 'Uma nota de texto';

  @override
  String notifReceivedFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Não foi possível salvar $count arquivos',
      one: 'Não foi possível salvar 1 arquivo',
    );
    return '$_temp0';
  }

  @override
  String get notifTapToReview => 'Toque para revisar';

  @override
  String notifCheckCode(String code) {
    return 'Código $code · toque para revisar';
  }

  @override
  String andMoreFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'e mais $count arquivos',
      one: 'e mais 1 arquivo',
    );
    return '$_temp0';
  }

  @override
  String get backgroundTitle => 'A Peteca está visível por perto';

  @override
  String backgroundBody(String name) {
    return 'Pronto para receber como $name';
  }

  @override
  String textFrom(String name) {
    return 'Texto de $name';
  }

  @override
  String updateAvailable(String version) {
    return 'A Peteca $version está disponível';
  }

  @override
  String updateReady(String version) {
    return 'A Peteca $version está pronto para instalar';
  }

  @override
  String updateDownloading(String version, int percent) {
    return 'Baixando a Peteca $version… $percent%';
  }

  @override
  String get updateInstalling => 'Instalando a atualização…';

  @override
  String updateFailed(String version) {
    return 'Não foi possível atualizar para a $version';
  }

  @override
  String get updateNow => 'Atualizar';

  @override
  String get updateRestart => 'Atualizar e reiniciar';

  @override
  String get updateLater => 'Mais tarde';

  @override
  String get automaticUpdates => 'Atualizações automáticas';

  @override
  String get shareDiagnostics => 'Compartilhar uso e relatórios de erros';

  @override
  String get checkForUpdates => 'Verificar atualizações';

  @override
  String get plans => 'Planos';

  @override
  String get premiumTitle => 'Peteca Premium';

  @override
  String get premiumSubtitle =>
      'Envios maiores e seu próprio Dropmail. Pague uma vez, sem assinatura.';

  @override
  String get premiumFeatureDrops => 'Envios de até 80, 150 ou 250 MB';

  @override
  String get premiumFeatureDropmail =>
      'Dropmail: envie para seus próprios dispositivos, mesmo desligados';

  @override
  String get premiumFeatureDaily => 'Até 2 GB por dia';

  @override
  String get premiumFeatureOnce =>
      'Pague uma vez com PIX ou cartão. Não renova sozinho.';

  @override
  String get premiumFeatureOncePlay =>
      'Pague uma vez pelo Google Play. Não renova sozinho.';

  @override
  String get premiumSizeLabel => 'Tamanho por envio';

  @override
  String get premiumDurationLabel => 'Por quanto tempo';

  @override
  String premiumMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count meses',
      one: '1 mês',
    );
    return '$_temp0';
  }

  @override
  String get premiumYear => '1 ano';

  @override
  String premiumPerMonth(String price) {
    return '$price/mês';
  }

  @override
  String premiumSave(int percent) {
    return 'Economize $percent%';
  }

  @override
  String premiumPay(String price) {
    return 'Pagar $price';
  }

  @override
  String premiumActive(int mb, String date) {
    return 'Premium $mb MB até $date';
  }

  @override
  String get premiumExtend => 'Comprar de novo soma o tempo ao seu plano.';

  @override
  String get premiumSandbox => 'Modo de teste: nada é cobrado de verdade.';

  @override
  String get premiumWaiting => 'Aguardando a confirmação do pagamento…';

  @override
  String get premiumWaitingHint =>
      'Conclua o pagamento na página que abriu. Isto se atualiza sozinho.';

  @override
  String get premiumCheckAgain => 'Já paguei, verificar de novo';

  @override
  String get premiumActivated => 'Premium ativado. Aproveite!';

  @override
  String get premiumUnavailable =>
      'As compras não estão disponíveis neste dispositivo agora.';

  @override
  String get premiumTestersOnly =>
      'Pagamentos de teste são só para testadores.';

  @override
  String get dropmailSubtitle =>
      'Arquivos e notas que você envia para si. Todo dispositivo com a sua conta recebe, mesmo se estava desligado.';

  @override
  String get dropmailEmpty => 'Nada por aqui ainda';

  @override
  String get dropmailEmptyHint =>
      'Em Enviar, escolha Para o meu Dropmail. Seus outros dispositivos recebem na próxima vez que a Peteca abrir.';

  @override
  String get dropmailLockedTitle => 'O Dropmail faz parte do Premium';

  @override
  String get dropmailLockedBody =>
      'Envie arquivos para seus próprios dispositivos como uma caixa de correio. Eles esperam até 7 dias, mesmo com o dispositivo desligado.';

  @override
  String get seePlans => 'Ver planos';

  @override
  String get sendToDropmail => 'Para o meu Dropmail';

  @override
  String get sentToDropmail =>
      'No seu Dropmail. Seus outros dispositivos recebem quando a Peteca abrir.';

  @override
  String dropmailFrom(String name, String when) {
    return 'De $name · $when';
  }

  @override
  String get dropmailNew => 'Novo';

  @override
  String get dropmailRemove => 'Tirar do Dropmail';

  @override
  String get dropmailRemoved => 'Removido de todos os seus dispositivos.';

  @override
  String notifDropmailTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count novos no Dropmail',
      one: 'Novo no Dropmail',
    );
    return '$_temp0';
  }

  @override
  String notifDropmailBody(String name) {
    return 'De $name';
  }

  @override
  String get checkoutOpened =>
      'Conclua o pagamento no navegador. Seu plano é ativado quando o pagamento for confirmado.';

  @override
  String get checkoutFailed => 'Não foi possível abrir a página de pagamento.';

  @override
  String get help => 'Ajuda e suporte';

  @override
  String get faqTitle => 'Perguntas frequentes';

  @override
  String get faqSendQ => 'Como envio arquivos?';

  @override
  String get faqSendA =>
      'Em Enviar, arraste os arquivos (ou escolha) e crie o envio. Compartilhe o código, o link ou o QR; o outro dispositivo abre em Receber. Por perto envia direto para um dispositivo ao seu lado.';

  @override
  String get faqExpiryQ => 'Quanto tempo duram os envios?';

  @override
  String get faqExpiryA =>
      'Você escolhe: de 10 minutos a 7 dias. Envios que queimam ao abrir somem após a primeira abertura, e links públicos sempre queimam ao serem abertos.';

  @override
  String get faqNearbyQ => 'Por que não vejo meu outro dispositivo por perto?';

  @override
  String get faqNearbyA =>
      'Os dois dispositivos precisam estar conectados e o que recebe precisa estar visível (Receber → Ficar visível). Seus dispositivos sempre se encontram; pessoas por perto precisam do Bluetooth ligado. Um navegador só vê seus próprios dispositivos.';

  @override
  String get faqLimitsQ => 'Quais são os limites?';

  @override
  String faqLimitsA(int dropMb, int dayMb) {
    return 'No plano gratuito: até $dropMb MB por envio e $dayMb MB por dia, 20 arquivos por envio. O Premium aumenta um envio para 80, 150 ou 250 MB e inclui o Dropmail.';
  }

  @override
  String get faqDownloadsQ => 'Para onde vão os downloads?';

  @override
  String get faqDownloadsA =>
      'Ubuntu: sua pasta Downloads. Android: Download/Peteca. Web: os downloads do navegador. Toque em Mostrar na pasta depois de baixar para abri-la.';

  @override
  String get faqPrivacyQ => 'É privado?';

  @override
  String get faqPrivacyA =>
      'Só usuários conectados podem abrir envios, e só com o código ou o link. Os arquivos não têm criptografia de ponta a ponta, então não envie segredos que você não aceita expor.';

  @override
  String get faqDataQ => 'Quais dados a Peteca coleta?';

  @override
  String get faqDataA =>
      'Eventos de uso anônimos (como \"um envio foi feito\", o tamanho e quanto tempo levou) e relatórios de erros, para corrigir falhas e melhorar o app. Eles usam um id aleatório deste dispositivo, nunca seu e-mail, códigos, nomes de arquivo ou textos. Desative no menu da conta: Compartilhar uso e relatórios de erros.';

  @override
  String get supportStillNeed => 'Ainda precisa de ajuda?';

  @override
  String get supportStillNeedBody =>
      'Abra um chamado e conte o que aconteceu. Responderemos por e-mail.';

  @override
  String get ticketOpen => 'Abrir um chamado';

  @override
  String get ticketCategory => 'Assunto';

  @override
  String get ticketCategoryBug => 'Algo não funciona';

  @override
  String get ticketCategoryQuestion => 'Dúvida';

  @override
  String get ticketCategoryBilling => 'Planos e pagamentos';

  @override
  String get ticketCategoryOther => 'Outro';

  @override
  String get ticketSubject => 'Título';

  @override
  String get ticketMessage => 'O que aconteceu?';

  @override
  String get ticketSend => 'Enviar chamado';

  @override
  String ticketCreated(String ref) {
    return 'Chamado #$ref criado';
  }

  @override
  String get ticketCreatedBody =>
      'Recebemos. Para vermos na hora, envie para nós também:';

  @override
  String get ticketCreatedNoContact => 'Recebemos e responderemos por e-mail.';

  @override
  String get ticketByEmail => 'Enviar por e-mail';

  @override
  String get ticketByTelegram => 'Enviar pelo Telegram';

  @override
  String get ticketsMine => 'Seus chamados';

  @override
  String get ticketStatusOpen => 'Aberto';

  @override
  String get ticketStatusAnswered => 'Respondido';

  @override
  String get ticketStatusClosed => 'Fechado';

  @override
  String get errTicketEmpty => 'Adicione um título e uma mensagem.';

  @override
  String errTicketTooLong(int max) {
    return 'Está longo demais. Use menos de $max caracteres.';
  }

  @override
  String get deleteAccount => 'Excluir conta';

  @override
  String get deleteAccountTitle => 'Excluir sua conta?';

  @override
  String get deleteAccountBody =>
      'Isso exclui para sempre sua conta, seus envios e os arquivos deles, e seus chamados de suporte. Não dá para desfazer. Digite sua senha para confirmar.';

  @override
  String get accountDeleted => 'Sua conta foi excluída.';

  @override
  String get windowMinimize => 'Minimizar';

  @override
  String get windowMaximize => 'Maximizar';

  @override
  String get windowRestore => 'Restaurar';

  @override
  String get closeTitle => 'Manter a Peteca na barra superior?';

  @override
  String get closeBody =>
      'A Peteca pode continuar rodando na barra superior para você abrir quando quiser e continuar visível para dispositivos próximos.';

  @override
  String get closeKeep => 'Manter na barra';

  @override
  String get closeQuit => 'Sair';
}
