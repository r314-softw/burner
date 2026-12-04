#!/usr/bin/env python3
"""Source of truth for Peteca's UI strings in English, Spanish and Portuguese.

Generates lib/l10n/app_{en,es,pt}.arb (Flutter gen-l10n input). Edit strings
here, then run:

    python3 tool/l10n_strings.py && flutter gen-l10n

Each entry: key -> (en, es, pt[, placeholders]). Placeholders map a name to
its Dart type ("String" or "int"); plural messages use ICU syntax.
"""

import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

S = "String"
I = "int"

STRINGS = {
    # ---- General ----------------------------------------------------------
    "appTitle": ("Peteca", "Peteca", "Peteca"),
    "betaRibbon": (
        "BETA · Peteca is still in development. Things may change or break.",
        "BETA · Peteca todavía está en desarrollo. Algo puede cambiar o fallar.",
        "BETA · A Peteca ainda está em desenvolvimento. Algo pode mudar ou falhar.",
    ),
    "betaShort": ("BETA · in development", "BETA · en desarrollo", "BETA · em desenvolvimento"),
    "closedBetaTitle": ("Peteca is in closed beta", "Peteca está en beta cerrada", "A Peteca está em beta fechado"),
    "closedBetaBody": (
        "We're testing it with a small group before opening it to everyone. Come back soon!",
        "La estamos probando con un grupo pequeño antes de abrirla a todos. ¡Vuelve pronto!",
        "Estamos testando com um grupo pequeno antes de abrir para todo mundo. Volte em breve!",
    ),
    "navSend": ("Send", "Enviar", "Enviar"),
    "navReceive": ("Receive", "Recibir", "Receber"),
    "navDropmail": ("Dropmail", "Dropmail", "Dropmail"),
    "navMyDrops": ("My drops", "Mis envíos", "Meus envios"),
    "account": ("Account", "Cuenta", "Conta"),
    "signedInAs": ("Signed in as", "Sesión iniciada como", "Conectado como"),
    "tierDev": ("Dev", "Dev", "Dev"),
    "tierFree": ("Free", "Gratis", "Grátis"),
    "tierPremium": ("Premium", "Premium", "Premium"),
    "accountWithTier": ("Account · {tier}", "Cuenta · {tier}", "Conta · {tier}", {"tier": S}),
    "signOut": ("Sign out", "Cerrar sesión", "Sair"),
    "language": ("Language", "Idioma", "Idioma"),
    "languageSystem": ("System default", "Predeterminado del sistema", "Padrão do sistema"),
    "theme": ("Appearance", "Apariencia", "Aparência"),
    "themeSystem": ("System default", "Predeterminado del sistema", "Padrão do sistema"),
    "themeLight": ("Light", "Claro", "Claro"),
    "themeDark": ("Dark", "Oscuro", "Escuro"),
    "cancel": ("Cancel", "Cancelar", "Cancelar"),
    "close": ("Close", "Cerrar", "Fechar"),
    "delete": ("Delete", "Eliminar", "Excluir"),
    "retry": ("Retry", "Reintentar", "Tentar de novo"),
    "tryAgain": ("Try again", "Intentar de nuevo", "Tentar novamente"),
    "done": ("Done", "Listo", "Pronto"),
    "save": ("Save", "Guardar", "Salvar"),
    "copy": ("Copy", "Copiar", "Copiar"),
    "refresh": ("Refresh", "Actualizar", "Atualizar"),
    "codeCopied": ("Code copied", "Código copiado", "Código copiado"),
    "linkCopied": ("Link copied", "Enlace copiado", "Link copiado"),
    "textCopied": ("Text copied", "Texto copiado", "Texto copiado"),
    "expired": ("Expired", "Caducado", "Expirado"),
    "expiresIn": ("Expires in {time}", "Caduca en {time}", "Expira em {time}", {"time": S}),
    "timeLeft": ("{time} left", "Quedan {time}", "Faltam {time}", {"time": S}),
    "ending": ("ending…", "terminando…", "terminando…"),
    "durationMinutes": (
        "{count, plural, =1{1 minute} other{{count} minutes}}",
        "{count, plural, =1{1 minuto} other{{count} minutos}}",
        "{count, plural, =1{1 minuto} other{{count} minutos}}",
        {"count": I},
    ),
    "durationHours": (
        "{count, plural, =1{1 hour} other{{count} hours}}",
        "{count, plural, =1{1 hora} other{{count} horas}}",
        "{count, plural, =1{1 hora} other{{count} horas}}",
        {"count": I},
    ),
    "durationDays": (
        "{count, plural, =1{1 day} other{{count} days}}",
        "{count, plural, =1{1 día} other{{count} días}}",
        "{count, plural, =1{1 dia} other{{count} dias}}",
        {"count": I},
    ),
    "fileCount": (
        "{count, plural, =1{1 file} other{{count} files}}",
        "{count, plural, =1{1 archivo} other{{count} archivos}}",
        "{count, plural, =1{1 arquivo} other{{count} arquivos}}",
        {"count": I},
    ),
    "aTextNote": ("a text note", "una nota de texto", "uma nota de texto"),
    "joinAnd": ("{a} and {b}", "{a} y {b}", "{a} e {b}", {"a": S, "b": S}),
    "contentText": ("text", "texto", "texto"),

    # ---- Setup ------------------------------------------------------------
    "setupTitle": ("Firebase is not configured", "Firebase no está configurado", "O Firebase não está configurado"),
    "setupBody": (
        "Copy config/firebase.env.example.json to config/firebase.env.json, fill in your project values, and run:",
        "Copia config/firebase.env.example.json a config/firebase.env.json, completa los valores de tu proyecto y ejecuta:",
        "Copie config/firebase.env.example.json para config/firebase.env.json, preencha os valores do seu projeto e execute:",
    ),

    # ---- Auth -------------------------------------------------------------
    "authWelcomeBack": ("Welcome back", "Te damos la bienvenida", "Boas-vindas de volta"),
    "authCreateTitle": ("Create your account", "Crea tu cuenta", "Crie sua conta"),
    "authSignInSubtitle": (
        "Sign in to send and receive between your devices.",
        "Inicia sesión para enviar y recibir entre tus dispositivos.",
        "Entre para enviar e receber entre seus dispositivos.",
    ),
    "authSignUpSubtitle": (
        "One account for all your devices.",
        "Una cuenta para todos tus dispositivos.",
        "Uma conta para todos os seus dispositivos.",
    ),
    "email": ("Email", "Correo electrónico", "E-mail"),
    "password": ("Password", "Contraseña", "Senha"),
    "showPassword": ("Show password", "Mostrar contraseña", "Mostrar senha"),
    "hidePassword": ("Hide password", "Ocultar contraseña", "Ocultar senha"),
    "invalidEmail": ("Enter a valid email", "Introduce un correo válido", "Digite um e-mail válido"),
    "passwordTooShort": ("At least 6 characters", "Al menos 6 caracteres", "Pelo menos 6 caracteres"),
    "forgotPassword": ("Forgot password?", "¿Olvidaste tu contraseña?", "Esqueceu a senha?"),
    "signIn": ("Sign in", "Iniciar sesión", "Entrar"),
    "createAccount": ("Create account", "Crear cuenta", "Criar conta"),
    "haveAccount": (
        "Already have an account? Sign in",
        "¿Ya tienes cuenta? Inicia sesión",
        "Já tem uma conta? Entre",
    ),
    "tryWithoutAccount": ("Try without an account", "Probar sin cuenta", "Experimentar sem conta"),
    "tryWithoutAccountHint": (
        "{count, plural, =1{1 free send, no sign-up} other{{count} free sends, no sign-up}}",
        "{count, plural, =1{1 envío gratis, sin registro} other{{count} envíos gratis, sin registro}}",
        "{count, plural, =1{1 envio grátis, sem cadastro} other{{count} envios grátis, sem cadastro}}",
        {"count": I},
    ),
    "trialBanner": (
        "{count, plural, =0{Your free tries are used up} =1{Trial: 1 free send left} other{Trial: {count} free sends left}}",
        "{count, plural, =0{Se acabaron tus envíos gratis} =1{Prueba: te queda 1 envío gratis} other{Prueba: te quedan {count} envíos gratis}}",
        "{count, plural, =0{Seus envios grátis acabaram} =1{Teste: resta 1 envio grátis} other{Teste: restam {count} envios grátis}}",
        {"count": I},
    ),
    "trialAccount": ("Trying Peteca, no account", "Probando Peteca, sin cuenta", "Experimentando a Peteca, sem conta"),
    "trialLeave": ("Leave the trial", "Salir de la prueba", "Sair do teste"),
    "trialUsedUpTitle": ("Your free tries are used up", "Se acabaron tus envíos gratis", "Seus envios grátis acabaram"),
    "trialUsedUpBody": (
        "Create a free account to keep sending. What you sent stays with it, and Premium is one tap away.",
        "Crea una cuenta gratis para seguir enviando. Lo que enviaste se queda en ella, y Premium está a un toque.",
        "Crie uma conta grátis para continuar enviando. O que você enviou fica nela, e o Premium está a um toque.",
    ),
    "notNow": ("Not now", "Ahora no", "Agora não"),
    "errTrialNeedsAccount": (
        "Public links and Nearby need an account.",
        "Los enlaces públicos y Cercanos necesitan una cuenta.",
        "Links públicos e Por perto precisam de uma conta.",
    ),
    "premiumNeedsAccount": (
        "Create an account to buy Premium.",
        "Crea una cuenta para comprar Premium.",
        "Crie uma conta para comprar o Premium.",
    ),
    "newHere": ("New here? Create an account", "¿Eres nuevo? Crea una cuenta", "Novo por aqui? Crie uma conta"),
    "resetEnterEmail": (
        "Enter your email first, then tap \"Forgot password?\".",
        "Primero escribe tu correo y luego toca «¿Olvidaste tu contraseña?».",
        "Digite seu e-mail primeiro e depois toque em \"Esqueceu a senha?\".",
    ),
    "resetSent": (
        "Password reset email sent to {email}",
        "Te enviamos un correo para restablecer la contraseña a {email}",
        "Enviamos um e-mail de redefinição de senha para {email}",
        {"email": S},
    ),
    "heroTitle": (
        "Move files between\nyour devices in seconds.",
        "Mueve archivos entre\ntus dispositivos en segundos.",
        "Mova arquivos entre\nseus dispositivos em segundos.",
    ),
    "heroSubtitle": (
        "Drop a file, get a code. Open it anywhere. Then it burns.",
        "Suelta un archivo, recibe un código. Ábrelo donde quieras. Luego se quema.",
        "Solte um arquivo, receba um código. Abra em qualquer lugar. Depois ele queima.",
    ),
    "featureCodeTitle": ("Code, link or QR", "Código, enlace o QR", "Código, link ou QR"),
    "featureCodeBody": (
        "Pick it up on any device, no cables.",
        "Recógelo en cualquier dispositivo, sin cables.",
        "Pegue em qualquer dispositivo, sem cabos.",
    ),
    "featureNearbyTitle": ("Nearby", "Cerca", "Por perto"),
    "featureNearbyBody": (
        "Find devices around you over Bluetooth, confirm with a code.",
        "Encuentra dispositivos a tu alrededor por Bluetooth y confirma con un código.",
        "Encontre dispositivos ao seu redor por Bluetooth e confirme com um código.",
    ),
    "featureBurnTitle": ("Burns on its own", "Se quema solo", "Queima sozinho"),
    "featureBurnBody": (
        "Drops expire, and can vanish after the first open.",
        "Los envíos caducan y pueden desaparecer tras la primera apertura.",
        "Os envios expiram e podem sumir depois da primeira abertura.",
    ),

    # ---- Send -------------------------------------------------------------
    "sendTitle": ("Send", "Enviar", "Enviar"),
    "sendSubtitleMobile": (
        "Pick files or share them to Peteca from any app.",
        "Elige archivos o compártelos con Peteca desde cualquier app.",
        "Escolha arquivos ou compartilhe com a Peteca de qualquer app.",
    ),
    "sendSubtitleDesktop": (
        "Drop files or text, then share a code, link or QR.",
        "Suelta archivos o texto y comparte un código, enlace o QR.",
        "Solte arquivos ou texto e compartilhe um código, link ou QR.",
    ),
    "newDrop": ("New drop", "Nuevo envío", "Novo envio"),
    "dropZoneRelease": ("Release to add", "Suelta para añadir", "Solte para adicionar"),
    "dropZoneMobile": ("Choose files to send", "Elige archivos para enviar", "Escolha arquivos para enviar"),
    "dropZoneDesktop": ("Drag files here", "Arrastra archivos aquí", "Arraste arquivos para cá"),
    "dropZoneHintMobile": (
        "Up to {mb} MB per drop · or Share → Peteca from any app",
        "Hasta {mb} MB por envío · o Compartir → Peteca desde cualquier app",
        "Até {mb} MB por envio · ou Compartilhar → Peteca de qualquer app",
        {"mb": I},
    ),
    "dropZoneHintDesktop": (
        "or browse · up to {mb} MB per drop",
        "o busca · hasta {mb} MB por envío",
        "ou procure · até {mb} MB por envio",
        {"mb": I},
    ),
    "browseFiles": ("Browse files", "Buscar archivos", "Procurar arquivos"),
    "filesSummary": (
        "{count, plural, =1{1 file} other{{count} files}} · {size}",
        "{count, plural, =1{1 archivo} other{{count} archivos}} · {size}",
        "{count, plural, =1{1 arquivo} other{{count} arquivos}} · {size}",
        {"count": I, "size": S},
    ),
    "clearAll": ("Clear all", "Quitar todo", "Limpar tudo"),
    "removeFile": ("Remove {name}", "Quitar {name}", "Remover {name}", {"name": S}),
    "textLabel": ("Text (optional)", "Texto (opcional)", "Texto (opcional)"),
    "textHint": ("A note, link or snippet…", "Una nota, enlace o fragmento…", "Uma nota, link ou trecho…"),
    "options": ("Options", "Opciones", "Opções"),
    "expiresAfter": ("Expires after", "Caduca después de", "Expira depois de"),
    "publicLink": ("Public link", "Enlace público", "Link público"),
    "publicLinkHint": (
        "Anyone with the link can open it once, without signing in.",
        "Cualquiera con el enlace puede abrirlo una vez, sin iniciar sesión.",
        "Qualquer pessoa com o link pode abrir uma vez, sem entrar.",
    ),
    "burnAfterOpen": ("Burn after first open", "Quemar tras la primera apertura", "Queimar após a primeira abertura"),
    "burnHintPublic": (
        "Public links always burn when opened.",
        "Los enlaces públicos siempre se queman al abrirse.",
        "Links públicos sempre queimam ao serem abertos.",
    ),
    "burnHint": (
        "Only the first device to open the code gets it.",
        "Solo el primer dispositivo que abra el código lo recibe.",
        "Só o primeiro dispositivo a abrir o código recebe.",
    ),
    "creatingDrop": ("Creating drop…", "Creando envío…", "Criando envio…"),
    "uploadingPercent": ("Uploading… {percent}%", "Subiendo… {percent}%", "Enviando… {percent}%", {"percent": I}),
    "createPublicLink": ("Create public link", "Crear enlace público", "Criar link público"),
    "createDrop": ("Create drop · {duration}", "Crear envío · {duration}", "Criar envio · {duration}", {"duration": S}),
    "sendNearby": ("Send to a nearby device", "Enviar a un dispositivo cercano", "Enviar para um dispositivo próximo"),
    "nearbyPublicNote": (
        "Nearby sends privately to one device. Turn off Public link to use it.",
        "Cerca envía en privado a un dispositivo. Desactiva Enlace público para usarlo.",
        "Por perto envia em particular para um dispositivo. Desative Link público para usar.",
    ),
    "deliveredBurns": (
        "Delivered. It burns after they open it.",
        "Entregado. Se quema cuando lo abran.",
        "Entregue. Ele queima depois que abrirem.",
    ),
    "addedShared": (
        "{count, plural, =1{Added 1 shared file. Choose how to send.} other{Added {count} shared files. Choose how to send.}}",
        "{count, plural, =1{Se añadió 1 archivo compartido. Elige cómo enviarlo.} other{Se añadieron {count} archivos compartidos. Elige cómo enviarlos.}}",
        "{count, plural, =1{1 arquivo compartilhado adicionado. Escolha como enviar.} other{{count} arquivos compartilhados adicionados. Escolha como enviar.}}",
        {"count": I},
    ),
    "skippedFolders": (
        "{count, plural, =1{Skipped 1 item that isn't a file (folders aren't supported yet).} other{Skipped {count} items that aren't files (folders aren't supported yet).}}",
        "{count, plural, =1{Se omitió 1 elemento que no es un archivo (aún no se admiten carpetas).} other{Se omitieron {count} elementos que no son archivos (aún no se admiten carpetas).}}",
        "{count, plural, =1{1 item ignorado por não ser um arquivo (pastas ainda não são suportadas).} other{{count} itens ignorados por não serem arquivos (pastas ainda não são suportadas).}}",
        {"count": I},
    ),
    "filePickerError": (
        "Could not open the file picker: {error}",
        "No se pudo abrir el selector de archivos: {error}",
        "Não foi possível abrir o seletor de arquivos: {error}",
        {"error": S},
    ),

    # ---- Share card -------------------------------------------------------
    "dropReady": ("Drop ready", "Envío listo", "Envio pronto"),
    "publicLinkReady": ("Public link ready", "Enlace público listo", "Link público pronto"),
    "burnsAfterFirstOpen": ("Burns after first open", "Se quema tras la primera apertura", "Queima após a primeira abertura"),
    "publicLinkOnce": (
        "Anyone with the link can open it once, no sign-in needed.",
        "Cualquiera con el enlace puede abrirlo una vez, sin iniciar sesión.",
        "Qualquer pessoa com o link pode abrir uma vez, sem precisar entrar.",
    ),
    "setWebUrl": (
        "Set BURNER_WEB_URL to create public links.",
        "Configura BURNER_WEB_URL para crear enlaces públicos.",
        "Defina BURNER_WEB_URL para criar links públicos.",
    ),
    "copyCode": ("Copy code", "Copiar código", "Copiar código"),
    "copyLink": ("Copy link", "Copiar enlace", "Copiar link"),
    "qrLabel": ("QR code for this drop", "Código QR de este envío", "QR code deste envio"),
    "codeSemantics": ("Code {code}", "Código {code}", "Código {code}", {"code": S}),

    # ---- Receive ----------------------------------------------------------
    "receiveTitle": ("Receive", "Recibir", "Receber"),
    "receiveSubtitle": (
        "Enter a code, paste a link, or let a nearby device find you.",
        "Escribe un código, pega un enlace o deja que un dispositivo cercano te encuentre.",
        "Digite um código, cole um link ou deixe um dispositivo próximo encontrar você.",
    ),
    "pasteAndOpen": ("Paste and open", "Pegar y abrir", "Colar e abrir"),
    "openDrop": ("Open drop", "Abrir envío", "Abrir envio"),
    "codeInvalid": (
        "Enter a 6-character code like ABC-234, or paste a Peteca link.",
        "Escribe un código de 6 caracteres como ABC-234, o pega un enlace de Peteca.",
        "Digite um código de 6 caracteres como ABC-234 ou cole um link da Peteca.",
    ),
    "noDropFound": (
        "No drop found for {code}. It may have expired or already been burned.",
        "No hay ningún envío con {code}. Puede que haya caducado o ya se haya quemado.",
        "Nenhum envio encontrado para {code}. Ele pode ter expirado ou já ter queimado.",
        {"code": S},
    ),
    "burnFailed": (
        "Could not burn this drop: {error}",
        "No se pudo quemar este envío: {error}",
        "Não foi possível queimar este envio: {error}",
        {"error": S},
    ),
    "sectionNearby": ("Nearby", "Cerca", "Por perto"),
    "savedTo": ("Saved to {path}", "Guardado en {path}", "Salvo em {path}", {"path": S}),
    "savedFile": ("Saved {name}", "Guardado {name}", "{name} salvo", {"name": S}),
    "downloadedFile": ("Downloaded {name}", "Descargado {name}", "{name} baixado", {"name": S}),

    # ---- Drop contents ----------------------------------------------------
    "sharedWithYou": ("Shared with you", "Compartido contigo", "Compartilhado com você"),
    "burnedTitle": ("This drop is now burned", "Este envío ya se quemó", "Este envio já queimou"),
    "burnedBody": (
        "Nobody else can open it. Save what you need before leaving this page.",
        "Nadie más puede abrirlo. Guarda lo que necesites antes de salir de esta página.",
        "Ninguém mais pode abrir. Salve o que precisar antes de sair desta página.",
    ),
    "textSection": ("Text", "Texto", "Texto"),
    "download": ("Download", "Descargar", "Baixar"),
    "copyText": ("Copy text", "Copiar texto", "Copiar texto"),
    "downloadAll": ("Download all", "Descargar todo", "Baixar tudo"),
    "downloadFile": ("Download {name}", "Descargar {name}", "Baixar {name}", {"name": S}),
    "saved": ("Saved", "Guardado", "Salvo"),

    # ---- History ----------------------------------------------------------
    "historyTitle": ("My drops", "Mis envíos", "Meus envios"),
    "historySubtitle": (
        "Everything you sent, and how it was used.",
        "Todo lo que enviaste y cómo se usó.",
        "Tudo o que você enviou e como foi usado.",
    ),
    "statSent": ("Sent", "Enviados", "Enviados"),
    "statUploaded": ("Uploaded", "Subidos", "Enviados (dados)"),
    "statReceived": ("Received", "Recibidos", "Recebidos"),
    "statDownloaded": ("Downloaded", "Descargados", "Baixados"),
    "noDropsTitle": ("No drops yet", "Aún no hay envíos", "Nenhum envio ainda"),
    "noDropsBody": (
        "Files and notes you send show up here until they expire.",
        "Los archivos y notas que envíes aparecen aquí hasta que caduquen.",
        "Arquivos e notas que você enviar aparecem aqui até expirarem.",
    ),
    "activeSection": ("Active · {count}", "Activos · {count}", "Ativos · {count}", {"count": I}),
    "pastSection": ("Expired or burned · {count}", "Caducados o quemados · {count}", "Expirados ou queimados · {count}", {"count": I}),
    "cleanUp": ("Clean up", "Limpiar", "Limpar"),
    "nothingToClean": ("Nothing to clean up", "No hay nada que limpiar", "Nada para limpar"),
    "removedOld": (
        "{count, plural, =1{Removed 1 old drop} other{Removed {count} old drops}}",
        "{count, plural, =1{Se eliminó 1 envío antiguo} other{Se eliminaron {count} envíos antiguos}}",
        "{count, plural, =1{1 envio antigo removido} other{{count} envios antigos removidos}}",
        {"count": I},
    ),
    "deletePublicTitle": ("Delete this public link?", "¿Eliminar este enlace público?", "Excluir este link público?"),
    "deleteDropTitle": ("Delete {code}?", "¿Eliminar {code}?", "Excluir {code}?", {"code": S}),
    "deleteBody": (
        "The code stops working and its files are deleted. This cannot be undone.",
        "El código deja de funcionar y sus archivos se eliminan. No se puede deshacer.",
        "O código para de funcionar e os arquivos são excluídos. Isso não pode ser desfeito.",
    ),
    "dropDeleted": ("Drop deleted", "Envío eliminado", "Envio excluído"),
    "statusBurned": ("Burned", "Quemado", "Queimado"),
    "openedTimes": ("Opened {count}×", "Abierto {count}×", "Aberto {count}×", {"count": I}),
    "burnOnOpen": ("Burn on open", "Se quema al abrir", "Queima ao abrir"),
    "showLink": ("Show link", "Mostrar enlace", "Mostrar link"),
    "showCode": ("Show code", "Mostrar código", "Mostrar código"),

    # ---- Public link ------------------------------------------------------
    "nothingHere": ("Nothing here", "No hay nada aquí", "Nada por aqui"),
    "linkUsedOrExpired": (
        "This link has expired or was already opened.",
        "Este enlace caducó o ya se abrió.",
        "Este link expirou ou já foi aberto.",
    ),
    "linkJustOpened": (
        "This link was just opened by someone else, or it expired.",
        "Alguien acaba de abrir este enlace, o caducó.",
        "Alguém acabou de abrir este link, ou ele expirou.",
    ),
    "openBurner": ("Open Peteca", "Abrir Peteca", "Abrir a Peteca"),
    "getBurner": ("Get Peteca", "Obtener Peteca", "Conhecer a Peteca"),
    "someoneSentYou": ("Someone sent you a peteca", "Alguien te envió una peteca", "Alguém te enviou uma peteca"),
    "opensOnce": (
        "It opens only once. After you open it the link stops working, so open it on the device where you want to keep it.",
        "Solo se abre una vez. Después el enlace deja de funcionar, así que ábrelo en el dispositivo donde quieras guardarlo.",
        "Ele abre só uma vez. Depois o link para de funcionar, então abra no dispositivo onde quer guardar.",
    ),
    "open": ("Open", "Abrir", "Abrir"),
    "publicBurned": ("The link no longer works.", "El enlace ya no funciona.", "O link não funciona mais."),
    "publicDownloadWithin": (
        "Download the files within {minutes} minutes.",
        "Descarga los archivos en los próximos {minutes} minutos.",
        "Baixe os arquivos nos próximos {minutes} minutos.",
        {"minutes": I},
    ),
    "publicSaveBefore": (
        "Save what you need before leaving this page.",
        "Guarda lo que necesites antes de salir de esta página.",
        "Salve o que precisar antes de sair desta página.",
    ),

    # ---- Nearby: receive --------------------------------------------------
    "nearbyReceiveTitle": ("Receive from nearby", "Recibir de cerca", "Receber de perto"),
    "nearbyReceiveBody": (
        "Let Peteca devices around you find this one for 10 minutes.",
        "Deja que los dispositivos Peteca a tu alrededor encuentren este durante 10 minutos.",
        "Deixe dispositivos Peteca ao seu redor encontrarem este por 10 minutos.",
    ),
    "beVisible": ("Be visible", "Hacerse visible", "Ficar visível"),
    "visible": ("Visible", "Visible", "Visível"),
    "visibleAs": ("Visible as {name}", "Visible como {name}", "Visível como {name}", {"name": S}),
    "visibleBody": (
        "Nearby Peteca devices can ask to send you files. You always choose whether to accept.",
        "Los dispositivos Peteca cercanos pueden pedir enviarte archivos. Tú siempre decides si aceptar.",
        "Dispositivos Peteca próximos podem pedir para te enviar arquivos. Você sempre decide se aceita.",
    ),
    "visibleAccountOnly": (
        "Your other signed-in devices can find this one. Turn on Bluetooth so people nearby can too.",
        "Tus otros dispositivos con sesión iniciada pueden encontrar este. Activa el Bluetooth para que también puedan las personas cercanas.",
        "Seus outros dispositivos conectados podem encontrar este. Ative o Bluetooth para que pessoas próximas também possam.",
    ),
    "visibleWeb": (
        "Your other signed-in devices can find this one. To be found by people nearby, use the Peteca app on Ubuntu or Android.",
        "Tus otros dispositivos con sesión iniciada pueden encontrar este. Para que te encuentren personas cercanas, usa la app de Peteca en Ubuntu o Android.",
        "Seus outros dispositivos conectados podem encontrar este. Para ser encontrado por pessoas próximas, use o app da Peteca no Ubuntu ou Android.",
    ),
    "stop": ("Stop", "Detener", "Parar"),
    "receivingFrom": ("Receiving from {name}", "Recibiendo de {name}", "Recebendo de {name}", {"name": S}),
    "receivingBody": (
        "It opens here automatically when the upload finishes.",
        "Se abrirá aquí automáticamente cuando termine la subida.",
        "Abre aqui automaticamente quando o envio terminar.",
    ),
    "deviceName": ("Device name", "Nombre del dispositivo", "Nome do dispositivo"),
    "deviceDefaultPhone": ("Android phone", "Teléfono Android", "Celular Android"),
    "deviceDefaultComputer": ("Ubuntu computer", "Ordenador Ubuntu", "Computador Ubuntu"),
    "deviceDefaultBrowser": ("Web browser", "Navegador web", "Navegador web"),
    "deviceNameLabel": ("Shown to nearby devices", "Visible para dispositivos cercanos", "Mostrado para dispositivos próximos"),
    "deviceNameHelper": (
        "Your account email is shown next to it.",
        "Tu correo de la cuenta se muestra al lado.",
        "O e-mail da sua conta aparece ao lado.",
    ),
    "wantsToSend": ("{name} wants to send you {what}", "{name} quiere enviarte {what}", "{name} quer te enviar {what}", {"name": S, "what": S}),
    "filesWithSize": (
        "{count, plural, =1{1 file} other{{count} files}} ({size})",
        "{count, plural, =1{1 archivo} other{{count} archivos}} ({size})",
        "{count, plural, =1{1 arquivo} other{{count} arquivos}} ({size})",
        {"count": I, "size": S},
    ),
    "acceptOnlyIf": (
        "Accept only if {name} shows this same code.",
        "Acepta solo si {name} muestra este mismo código.",
        "Aceite só se {name} mostrar este mesmo código.",
        {"name": S},
    ),
    "decline": ("Decline", "Rechazar", "Recusar"),
    "accept": ("Accept", "Aceptar", "Aceitar"),
    "checkCodeSemantics": ("Check code {digits}", "Código de verificación {digits}", "Código de verificação {digits}", {"digits": S}),

    # ---- Nearby: send -----------------------------------------------------
    "nearbySendTitle": ("Send to a nearby device", "Enviar a un dispositivo cercano", "Enviar para um dispositivo próximo"),
    "nearbySendBody": (
        "Your signed-in devices and Peteca devices around you with \"Be visible\" on. Bluetooth only finds them; files go over the internet, encrypted in transit.",
        "Tus dispositivos con sesión iniciada y los dispositivos Peteca cercanos con «Hacerse visible» activado. El Bluetooth solo los encuentra; los archivos viajan por internet, cifrados.",
        "Seus dispositivos conectados e dispositivos Peteca próximos com \"Ficar visível\" ativado. O Bluetooth só os encontra; os arquivos vão pela internet, criptografados.",
    ),
    "nearbyEmptyHint": (
        "On the other device, open Peteca → Receive → Be visible.",
        "En el otro dispositivo, abre Peteca → Recibir → Hacerse visible.",
        "No outro dispositivo, abra Peteca → Receber → Ficar visível.",
    ),
    "findWithBluetooth": ("Find with Bluetooth", "Buscar con Bluetooth", "Procurar com Bluetooth"),
    "findWithBluetoothHint": (
        "Chrome and Edge can find Peteca devices around you. Pick one in the browser's list.",
        "Chrome y Edge pueden encontrar dispositivos Peteca a tu alrededor. Elige uno en la lista del navegador.",
        "Chrome e Edge podem encontrar dispositivos Peteca ao seu redor. Escolha um na lista do navegador.",
    ),
    "sectionYourDevices": ("Your devices", "Tus dispositivos", "Seus dispositivos"),
    "sectionAround": ("Around you", "A tu alrededor", "Ao seu redor"),
    "proximityVeryClose": ("Very close", "Muy cerca", "Muito perto"),
    "proximityClose": ("Close", "Cerca", "Perto"),
    "proximityInRange": ("In range", "Al alcance", "No alcance"),
    "proximityYourDevice": ("Your device", "Tu dispositivo", "Seu dispositivo"),
    "waitingFor": ("Waiting for {name}", "Esperando a {name}", "Aguardando {name}", {"name": S}),
    "checkThat": (
        "Check that {name} shows this code, then tap Accept there.",
        "Comprueba que {name} muestre este código y toca Aceptar allí.",
        "Confira se {name} mostra este código e toque em Aceitar lá.",
        {"name": S},
    ),
    "cancelRequest": ("Cancel request", "Cancelar solicitud", "Cancelar pedido"),
    "acceptedSending": ("Accepted, sending…", "Aceptado, enviando…", "Aceito, enviando…"),
    "preparing": ("Preparing", "Preparando", "Preparando"),
    "percentUploaded": ("{percent}% uploaded", "{percent}% subido", "{percent}% enviado", {"percent": I}),
    "sentTo": ("Sent to {name}", "Enviado a {name}", "Enviado para {name}", {"name": S}),
    "openingOnTheirScreen": (
        "It's opening on their screen now.",
        "Ya se está abriendo en su pantalla.",
        "Já está abrindo na tela da outra pessoa.",
    ),
    "declinedBy": ("{name} declined", "{name} rechazó", "{name} recusou", {"name": S}),
    "nothingUploaded": ("Nothing was uploaded.", "No se subió nada.", "Nada foi enviado."),
    "chooseAnother": ("Choose another device", "Elegir otro dispositivo", "Escolher outro dispositivo"),
    "couldntSend": ("Couldn't send", "No se pudo enviar", "Não foi possível enviar"),
    "somethingWrong": ("Something went wrong.", "Algo salió mal.", "Algo deu errado."),
    "theOtherDevice": ("the other device", "el otro dispositivo", "o outro dispositivo"),
    "noAnswer": (
        "No answer from {name}. The request expired.",
        "{name} no respondió. La solicitud caducó.",
        "{name} não respondeu. O pedido expirou.",
        {"name": S},
    ),
    "senderCancelled": ("The sender cancelled.", "El remitente canceló.", "Quem enviou cancelou."),
    "btOffTitle": ("Bluetooth is off", "El Bluetooth está desactivado", "O Bluetooth está desligado"),
    "btOffBody": (
        "Turn on Bluetooth so nearby devices can find each other. Files still travel over the internet.",
        "Activa el Bluetooth para que los dispositivos cercanos se encuentren. Los archivos siguen viajando por internet.",
        "Ligue o Bluetooth para que dispositivos próximos se encontrem. Os arquivos continuam indo pela internet.",
    ),
    "btDeniedTitle": ("Bluetooth permission needed", "Se necesita permiso de Bluetooth", "Permissão de Bluetooth necessária"),
    "btDeniedBody": (
        "Allow \"Nearby devices\" for Peteca in your system settings, then try again.",
        "Permite «Dispositivos cercanos» para Peteca en los ajustes del sistema y vuelve a intentarlo.",
        "Permita \"Dispositivos próximos\" para a Peteca nas configurações do sistema e tente de novo.",
    ),
    "btUnsupportedTitle": ("Bluetooth isn't available here", "El Bluetooth no está disponible aquí", "O Bluetooth não está disponível aqui"),
    "btUnsupportedBody": (
        "You can still send to your own signed-in devices, or with a code or link.",
        "Aún puedes enviar a tus propios dispositivos con sesión iniciada, o con un código o enlace.",
        "Você ainda pode enviar para seus próprios dispositivos conectados, ou com um código ou link.",
    ),
    "turnOnBluetooth": ("Turn on Bluetooth", "Activar Bluetooth", "Ligar o Bluetooth"),

    # ---- Errors -----------------------------------------------------------
    "errWrongCredentials": ("Wrong email or password.", "Correo o contraseña incorrectos.", "E-mail ou senha incorretos."),
    "errEmailExists": (
        "An account with this email already exists.",
        "Ya existe una cuenta con este correo.",
        "Já existe uma conta com este e-mail.",
    ),
    "errInvalidEmail": ("That email address is not valid.", "Ese correo no es válido.", "Esse e-mail não é válido."),
    "filesConsentTitle": ("Before your first send", "Antes de tu primer envío", "Antes do seu primeiro envio"),
    "filesConsentIntro": ("To send, Peteca has to handle what you share. Here's how:", "Para enviar, Peteca tiene que manejar lo que compartes. Así es como:", "Para enviar, a Peteca precisa lidar com o que você compartilha. Funciona assim:"),
    "filesConsentStored": ("Your files and text are uploaded to Peteca's cloud storage (Google Cloud), encrypted in transit and at rest.", "Tus archivos y textos se suben al almacenamiento en la nube de Peteca (Google Cloud), cifrados en tránsito y en reposo.", "Seus arquivos e textos são enviados ao armazenamento em nuvem da Peteca (Google Cloud), criptografados no envio e no armazenamento."),
    "filesConsentDeleted": ("They're deleted when the drop expires, or once it's opened if you pick burn after first open. You can delete them sooner in My drops.", "Se borran cuando el envío caduca, o al abrirse si eliges quemar tras la primera apertura. Puedes borrarlos antes en Mis envíos.", "Eles são apagados quando o envio expira, ou ao serem abertos se você escolher queimar após a primeira abertura. Você pode apagá-los antes em Meus envios."),
    "filesConsentAccess": ("Only someone with the code or link, or your own devices, can open them. Peteca doesn't use your content for anything else.", "Solo quien tenga el código o el enlace, o tus propios dispositivos, puede abrirlos. Peteca no usa tu contenido para nada más.", "Só quem tiver o código ou o link, ou os seus próprios dispositivos, consegue abrir. A Peteca não usa o seu conteúdo para mais nada."),
    "filesConsentRights": ("Send only what you have the right to share.", "Envía solo lo que tienes derecho a compartir.", "Envie só o que você tem o direito de compartilhar."),
    "filesConsentAgree": ("I agree", "Acepto", "Concordo"),
    "cookieTitle": ("Cookies and storage", "Cookies y almacenamiento", "Cookies e armazenamento"),
    "cookieBody": ("Peteca keeps what it needs on this browser to sign you in and stay secure. With your OK it also measures how the app is used (Google Analytics) and reports errors, to improve it. You can change this later in the account menu.", "Peteca guarda en este navegador lo necesario para iniciar sesión y mantenerse segura. Si aceptas, también mide cómo se usa la app (Google Analytics) e informa errores, para mejorarla. Puedes cambiarlo después en el menú de la cuenta.", "A Peteca guarda neste navegador o necessário para você entrar e para a segurança. Se você aceitar, ela também mede como o app é usado (Google Analytics) e relata erros, para melhorar. Dá para mudar depois no menu da conta."),
    "cookieAccept": ("Accept", "Aceptar", "Aceitar"),
    "cookieEssential": ("Essential only", "Solo esenciales", "Só essenciais"),
    "continueWithGoogle": ("Continue with Google", "Continuar con Google", "Continuar com o Google"),
    "errGoogleNoAccount": ("There's no Peteca account for this Google account yet.", "Todavía no hay una cuenta de Peteca para esta cuenta de Google.", "Ainda não há uma conta da Peteca para esta conta do Google."),
    "errGoogleOtherAccount": ("Choose the Google account you signed in with.", "Elige la cuenta de Google con la que iniciaste sesión.", "Escolha a conta do Google com que você entrou."),
    "errGoogleFailed": ("Signing in with Google didn't work. Try again.", "No se pudo iniciar sesión con Google. Inténtalo de nuevo.", "Não deu para entrar com o Google. Tente de novo."),
    "deleteConfirmWithGoogle": ("Confirm with Google", "Confirmar con Google", "Confirmar com o Google"),
    "deleteGoogleHint": ("To confirm it's you, sign in with Google again.", "Para confirmar que eres tú, vuelve a iniciar sesión con Google.", "Para confirmar que é você, entre com o Google de novo."),
    "errSignInDisabled": (
        "Email/password sign-in is disabled in the Firebase console.",
        "El inicio de sesión con correo y contraseña está desactivado en la consola de Firebase.",
        "O login com e-mail e senha está desativado no console do Firebase.",
    ),
    "errTooManyAttempts": ("Too many attempts. Try again later.", "Demasiados intentos. Inténtalo más tarde.", "Muitas tentativas. Tente mais tarde."),
    "errBotCheck": (
        "We couldn't confirm you're not a bot. Try again.",
        "No pudimos confirmar que no eres un bot. Inténtalo de nuevo.",
        "Não conseguimos confirmar que você não é um robô. Tente de novo.",
    ),
    "errUserDisabled": ("This account has been disabled.", "Esta cuenta está desactivada.", "Esta conta foi desativada."),
    "errPermissionDenied": (
        "Permission denied. Check that the Firebase rules are deployed.",
        "Permiso denegado. Comprueba que las reglas de Firebase estén desplegadas.",
        "Permissão negada. Verifique se as regras do Firebase foram publicadas.",
    ),
    "errNotFound": (
        "Not found. The code may be wrong, expired or already burned.",
        "No encontrado. El código puede ser incorrecto, haber caducado o ya haberse quemado.",
        "Não encontrado. O código pode estar errado, ter expirado ou já ter queimado.",
    ),
    "errNotSignedIn": ("You are not signed in.", "No has iniciado sesión.", "Você não está conectado."),
    "errWeakPassword": ("Password must be at least 6 characters.", "La contraseña debe tener al menos 6 caracteres.", "A senha precisa ter pelo menos 6 caracteres."),
    "errNetwork": (
        "Network error. Check your connection and try again.",
        "Error de red. Comprueba tu conexión e inténtalo de nuevo.",
        "Erro de rede. Verifique sua conexão e tente de novo.",
    ),
    "errEmptyDrop": ("Add some text or at least one file.", "Añade texto o al menos un archivo.", "Adicione um texto ou pelo menos um arquivo."),
    "errTextTooLong": (
        "Text is too long (max {max} characters).",
        "El texto es demasiado largo (máx. {max} caracteres).",
        "O texto é longo demais (máx. {max} caracteres).",
        {"max": I},
    ),
    "errTooManyFiles": (
        "Too many files (max {max} per drop).",
        "Demasiados archivos (máx. {max} por envío).",
        "Arquivos demais (máx. {max} por envio).",
        {"max": I},
    ),
    "errTtlTooLong": ("Expiry can be at most 7 days.", "La caducidad puede ser de 7 días como máximo.", "A validade pode ser de no máximo 7 dias."),

    "errDropTooLarge": (
        "A drop can be at most {mb} MB.",
        "Un envío puede tener como máximo {mb} MB.",
        "Um envio pode ter no máximo {mb} MB.",
        {"mb": I},
    ),
    "errTierDropTooLarge": (
        "This drop is over your plan's limit of {mb} MB per drop.",
        "Este envío supera el límite de tu plan de {mb} MB por envío.",
        "Este envio passa do limite do seu plano de {mb} MB por envio.",
        {"mb": I},
    ),
    "errDropmailPremium": (
        "Dropmail is part of Premium.",
        "Dropmail es parte de Premium.",
        "O Dropmail faz parte do Premium.",
    ),
    "errTierQuota": (
        "You have reached your sending limit ({mb} MB per day). Try again later.",
        "Has alcanzado tu límite de envío ({mb} MB al día). Inténtalo más tarde.",
        "Você atingiu seu limite de envio ({mb} MB por dia). Tente mais tarde.",
        {"mb": I},
    ),

    # ---- Maintenance, terms, plans ------------------------------------------
    "maintenanceTitle": ("Peteca is taking a break", "Peteca está en pausa", "A Peteca está em pausa"),
    "maintenanceBody": (
        "We are doing some maintenance. Please try again in a little while.",
        "Estamos haciendo mantenimiento. Inténtalo de nuevo en un rato.",
        "Estamos fazendo manutenção. Tente novamente daqui a pouco.",
    ),
    "maintenanceCheckAgain": ("Check again", "Comprobar de nuevo", "Verificar de novo"),
    "termsTitle": ("Terms of use", "Términos de uso", "Termos de uso"),
    "termsIntro": (
        "Before you start, please read and accept these terms.",
        "Antes de empezar, lee y acepta estos términos.",
        "Antes de começar, leia e aceite estes termos.",
    ),
    "termsContent": (
        "1. Share only what you have the right to share. No illegal, abusive or harmful content, and no malware.\n\n"
        "2. Drops are temporary. They expire or burn after being opened, and Peteca does not promise delivery or keep copies.\n\n"
        "3. Anyone who has a drop code or link can open it. Peteca does not encrypt files end to end, so do not share secrets you are not ready to expose.\n\n"
        "4. Peteca is provided as is, without warranty. Usage may be limited, paused or suspended, for example for abuse or maintenance.\n\n"
        "5. We record that you accepted these terms (version and date).",
        "1. Comparte solo lo que tengas derecho a compartir. Nada ilegal, abusivo o dañino, ni malware.\n\n"
        "2. Los envíos son temporales. Caducan o se queman al abrirse, y Peteca no garantiza la entrega ni guarda copias.\n\n"
        "3. Cualquiera que tenga el código o el enlace puede abrir un envío. Peteca no cifra los archivos de extremo a extremo, así que no compartas secretos que no estés dispuesto a exponer.\n\n"
        "4. Peteca se ofrece tal cual, sin garantía. El uso puede limitarse, pausarse o suspenderse, por ejemplo por abuso o mantenimiento.\n\n"
        "5. Registramos que aceptaste estos términos (versión y fecha).",
        "1. Compartilhe apenas o que você tem direito de compartilhar. Nada ilegal, abusivo ou nocivo, nem malware.\n\n"
        "2. Os envios são temporários. Expiram ou queimam ao serem abertos, e a Peteca não garante a entrega nem guarda cópias.\n\n"
        "3. Qualquer pessoa com o código ou o link pode abrir um envio. A Peteca não criptografa os arquivos de ponta a ponta, então não compartilhe segredos que você não aceita expor.\n\n"
        "4. A Peteca é oferecido como está, sem garantia. O uso pode ser limitado, pausado ou suspenso, por exemplo por abuso ou manutenção.\n\n"
        "5. Registramos que você aceitou estes termos (versão e data).",
    ),
    "termsAccept": ("I accept", "Acepto", "Eu aceito"),
    "termsDecline": ("Decline and sign out", "Rechazar y cerrar sesión", "Recusar e sair"),
    "termsLoadError": (
        "Could not load your account. Check your connection.",
        "No se pudo cargar tu cuenta. Comprueba tu conexión.",
        "Não foi possível carregar sua conta. Verifique sua conexão.",
    ),

    # ---- Ubuntu top bar ---------------------------------------------------
    "trayOpen": ("Open Peteca", "Abrir Peteca", "Abrir a Peteca"),
    "traySendFiles": ("Send files…", "Enviar archivos…", "Enviar arquivos…"),
    "trayReceive": ("Receive a code", "Recibir un código", "Receber um código"),
    "trayBeVisible": ("Be visible nearby", "Visible para cercanos", "Visível para quem está perto"),
    "trayStartAtLogin": ("Start with Ubuntu", "Iniciar con Ubuntu", "Iniciar com o Ubuntu"),
    "trayQuit": ("Quit Peteca", "Salir de Peteca", "Sair da Peteca"),
    "showInFolder": ("Show in folder", "Mostrar en la carpeta", "Mostrar na pasta"),
    "stayVisible": ("Stay visible", "Seguir visible", "Continuar visível"),
    "stayVisibleHint": (
        "Keep receiving even when Peteca is closed.",
        "Sigue recibiendo aunque Peteca esté cerrado.",
        "Continue recebendo mesmo com a Peteca fechado.",
    ),
    "visibleToEveryone": ("Visible to people nearby", "Visible para quien esté cerca", "Visível para quem está perto"),
    "visibleToEveryoneHint": (
        "Anyone with Peteca nearby can send to you. Off: only your own devices.",
        "Cualquiera con Peteca cerca puede enviarte. Desactivado: solo tus dispositivos.",
        "Qualquer pessoa com a Peteca por perto pode enviar para você. Desativado: só seus dispositivos.",
    ),
    "acceptAlways": ("Always accept from {name}", "Aceptar siempre de {name}", "Sempre aceitar de {name}", {"name": S}),
    "notifReceivedTitle": ("Received from {name}", "Recibido de {name}", "Recebido de {name}", {"name": S}),
    "notifReceivedFiles": (
        "{count, plural, =1{1 file saved} other{{count} files saved}}",
        "{count, plural, =1{1 archivo guardado} other{{count} archivos guardados}}",
        "{count, plural, =1{1 arquivo salvo} other{{count} arquivos salvos}}",
        {"count": I},
    ),
    "notifReceivedText": ("A text note", "Una nota de texto", "Uma nota de texto"),
    "notifReceivedFailed": (
        "{count, plural, =1{1 file could not be saved} other{{count} files could not be saved}}",
        "{count, plural, =1{No se pudo guardar 1 archivo} other{No se pudieron guardar {count} archivos}}",
        "{count, plural, =1{Não foi possível salvar 1 arquivo} other{Não foi possível salvar {count} arquivos}}",
        {"count": I},
    ),
    "notifTapToReview": ("Tap to review", "Toca para revisar", "Toque para revisar"),
    "notifCheckCode": (
        "Code {code} · tap to review",
        "Código {code} · toca para revisar",
        "Código {code} · toque para revisar",
        {"code": S},
    ),
    "andMoreFiles": (
        "{count, plural, =1{and 1 more file} other{and {count} more files}}",
        "{count, plural, =1{y 1 archivo más} other{y {count} archivos más}}",
        "{count, plural, =1{e mais 1 arquivo} other{e mais {count} arquivos}}",
        {"count": I},
    ),
    "backgroundTitle": ("Peteca is visible nearby", "Peteca está visible cerca", "A Peteca está visível por perto"),
    "backgroundBody": (
        "Ready to receive as {name}",
        "Listo para recibir como {name}",
        "Pronto para receber como {name}",
        {"name": S},
    ),
    "textFrom": ("Text from {name}", "Texto de {name}", "Texto de {name}", {"name": S}),
    "updateAvailable": ("Peteca {version} is available", "Peteca {version} está disponible", "A Peteca {version} está disponível", {"version": S}),
    "updateReady": ("Peteca {version} is ready to install", "Peteca {version} está listo para instalar", "A Peteca {version} está pronto para instalar", {"version": S}),
    "updateDownloading": ("Downloading Peteca {version}… {percent}%", "Descargando Peteca {version}… {percent}%", "Baixando a Peteca {version}… {percent}%", {"version": S, "percent": I}),
    "updateInstalling": ("Installing the update…", "Instalando la actualización…", "Instalando a atualização…"),
    "updateFailed": ("Could not update to {version}", "No se pudo actualizar a {version}", "Não foi possível atualizar para a {version}", {"version": S}),
    "updateNow": ("Update", "Actualizar", "Atualizar"),
    "updateRestart": ("Update and restart", "Actualizar y reiniciar", "Atualizar e reiniciar"),
    "updateLater": ("Later", "Más tarde", "Mais tarde"),
    "automaticUpdates": ("Automatic updates", "Actualizaciones automáticas", "Atualizações automáticas"),
    "shareDiagnostics": ("Share usage and crash reports", "Compartir uso e informes de errores", "Compartilhar uso e relatórios de erros"),
    "checkForUpdates": ("Check for updates", "Buscar actualizaciones", "Verificar atualizações"),
    "plans": ("Plans", "Planes", "Planos"),
    "premiumTitle": ("Peteca Premium", "Peteca Premium", "Peteca Premium"),
    "premiumSubtitle": (
        "Bigger drops and your own Dropmail. Pay once, no subscription.",
        "Envíos más grandes y tu propio Dropmail. Pagas una vez, sin suscripción.",
        "Envios maiores e seu próprio Dropmail. Pague uma vez, sem assinatura.",
    ),
    "premiumFeatureDrops": (
        "Drops up to 80, 150 or 250 MB",
        "Envíos de hasta 80, 150 o 250 MB",
        "Envios de até 80, 150 ou 250 MB",
    ),
    "premiumFeatureDropmail": (
        "Dropmail: send to your own devices, even when they're off",
        "Dropmail: envía a tus propios dispositivos, aunque estén apagados",
        "Dropmail: envie para seus próprios dispositivos, mesmo desligados",
    ),
    "premiumFeatureDaily": ("Up to 2 GB per day", "Hasta 2 GB al día", "Até 2 GB por dia"),
    "premiumFeatureOnce": (
        "Pay once with PIX or card. It doesn't renew by itself.",
        "Pagas una vez con PIX o tarjeta. No se renueva solo.",
        "Pague uma vez com PIX ou cartão. Não renova sozinho.",
    ),
    "premiumFeatureOncePlay": (
        "Pay once with Google Play. It doesn't renew by itself.",
        "Pagas una vez con Google Play. No se renueva solo.",
        "Pague uma vez pelo Google Play. Não renova sozinho.",
    ),
    "premiumSizeLabel": ("Drop size", "Tamaño por envío", "Tamanho por envio"),
    "premiumDurationLabel": ("For how long", "Por cuánto tiempo", "Por quanto tempo"),
    "premiumMonths": (
        "{count, plural, =1{1 month} other{{count} months}}",
        "{count, plural, =1{1 mes} other{{count} meses}}",
        "{count, plural, =1{1 mês} other{{count} meses}}",
        {"count": I},
    ),
    "premiumYear": ("1 year", "1 año", "1 ano"),
    "premiumPerMonth": ("{price}/month", "{price}/mes", "{price}/mês", {"price": S}),
    "premiumSave": ("Save {percent}%", "Ahorra {percent}%", "Economize {percent}%", {"percent": I}),
    "premiumPay": ("Pay {price}", "Pagar {price}", "Pagar {price}", {"price": S}),
    "premiumActive": (
        "Premium {mb} MB until {date}",
        "Premium {mb} MB hasta el {date}",
        "Premium {mb} MB até {date}",
        {"mb": I, "date": S},
    ),
    "premiumExtend": (
        "Buying again adds the time to your plan.",
        "Si compras de nuevo, el tiempo se suma a tu plan.",
        "Comprar de novo soma o tempo ao seu plano.",
    ),
    "premiumSandbox": (
        "Test mode: nothing is really charged.",
        "Modo de prueba: no se cobra nada de verdad.",
        "Modo de teste: nada é cobrado de verdade.",
    ),
    "premiumWaiting": (
        "Waiting for the payment to be confirmed…",
        "Esperando la confirmación del pago…",
        "Aguardando a confirmação do pagamento…",
    ),
    "premiumWaitingHint": (
        "Finish paying on the page that opened. This updates by itself.",
        "Termina el pago en la página que se abrió. Esto se actualiza solo.",
        "Conclua o pagamento na página que abriu. Isto se atualiza sozinho.",
    ),
    "premiumCheckAgain": ("I've paid, check again", "Ya pagué, comprobar de nuevo", "Já paguei, verificar de novo"),
    "premiumActivated": ("Premium is on. Enjoy!", "Premium activado. ¡Disfrútalo!", "Premium ativado. Aproveite!"),
    "premiumUnavailable": (
        "Purchases aren't available on this device right now.",
        "Las compras no están disponibles en este dispositivo ahora.",
        "As compras não estão disponíveis neste dispositivo agora.",
    ),
    "premiumTestersOnly": (
        "Test payments are only open to testers.",
        "Los pagos de prueba son solo para testers.",
        "Pagamentos de teste são só para testadores.",
    ),
    "dropmailSubtitle": (
        "Files and notes you send to yourself. Every device signed in to your account gets them, even one that was off.",
        "Archivos y notas que te envías a ti. Todos los dispositivos con tu cuenta los reciben, aunque estuvieran apagados.",
        "Arquivos e notas que você envia para si. Todo dispositivo com a sua conta recebe, mesmo se estava desligado.",
    ),
    "dropmailEmpty": ("Nothing here yet", "Nada por aquí todavía", "Nada por aqui ainda"),
    "dropmailEmptyHint": (
        "On Send, choose To my Dropmail. Your other devices pick it up the next time Peteca opens.",
        "En Enviar, elige A mi Dropmail. Tus otros dispositivos lo reciben la próxima vez que abran Peteca.",
        "Em Enviar, escolha Para o meu Dropmail. Seus outros dispositivos recebem na próxima vez que a Peteca abrir.",
    ),
    "dropmailLockedTitle": ("Dropmail is part of Premium", "Dropmail es parte de Premium", "O Dropmail faz parte do Premium"),
    "dropmailLockedBody": (
        "Send files to your own devices like a mailbox. They wait up to 7 days, even if the device is off.",
        "Envía archivos a tus propios dispositivos como un buzón. Esperan hasta 7 días, aunque el dispositivo esté apagado.",
        "Envie arquivos para seus próprios dispositivos como uma caixa de correio. Eles esperam até 7 dias, mesmo com o dispositivo desligado.",
    ),
    "seePlans": ("See plans", "Ver planes", "Ver planos"),
    "sendToDropmail": ("To my Dropmail", "A mi Dropmail", "Para o meu Dropmail"),
    "sentToDropmail": (
        "In your Dropmail. Your other devices get it when Peteca opens.",
        "En tu Dropmail. Tus otros dispositivos lo reciben al abrir Peteca.",
        "No seu Dropmail. Seus outros dispositivos recebem quando a Peteca abrir.",
    ),
    "dropmailFrom": ("From {name} · {when}", "De {name} · {when}", "De {name} · {when}", {"name": S, "when": S}),
    "dropmailNew": ("New", "Nuevo", "Novo"),
    "dropmailRemove": ("Remove from Dropmail", "Quitar de Dropmail", "Tirar do Dropmail"),
    "dropmailRemoved": ("Removed from all your devices.", "Quitado de todos tus dispositivos.", "Removido de todos os seus dispositivos."),
    "notifDropmailTitle": (
        "{count, plural, =1{New in Dropmail} other{{count} new in Dropmail}}",
        "{count, plural, =1{Nuevo en Dropmail} other{{count} nuevos en Dropmail}}",
        "{count, plural, =1{Novo no Dropmail} other{{count} novos no Dropmail}}",
        {"count": I},
    ),
    "notifDropmailBody": ("From {name}", "De {name}", "De {name}", {"name": S}),
    "checkoutOpened": (
        "Finish the payment in your browser. Your plan is activated once the payment is confirmed.",
        "Termina el pago en el navegador. Tu plan se activa cuando se confirme el pago.",
        "Conclua o pagamento no navegador. Seu plano é ativado quando o pagamento for confirmado.",
    ),
    "checkoutFailed": ("Could not open the payment page.", "No se pudo abrir la página de pago.", "Não foi possível abrir a página de pagamento."),
    "help": ("Help & support", "Ayuda y soporte", "Ajuda e suporte"),
    "faqTitle": ("Frequently asked questions", "Preguntas frecuentes", "Perguntas frequentes"),
    "faqSendQ": ("How do I send files?", "¿Cómo envío archivos?", "Como envio arquivos?"),
    "faqSendA": (
        "On Send, drag files in (or pick them) and create the drop. Share the code, the link or the QR code; the other device opens it on Receive. Nearby sends straight to a device close to you.",
        "En Enviar, arrastra los archivos (o elígelos) y crea el envío. Comparte el código, el enlace o el QR; el otro dispositivo lo abre en Recibir. Cercanos envía directo a un dispositivo a tu lado.",
        "Em Enviar, arraste os arquivos (ou escolha) e crie o envio. Compartilhe o código, o link ou o QR; o outro dispositivo abre em Receber. Por perto envia direto para um dispositivo ao seu lado.",
    ),
    "faqExpiryQ": ("How long do drops last?", "¿Cuánto duran los envíos?", "Quanto tempo duram os envios?"),
    "faqExpiryA": (
        "You choose: 10 minutes to 7 days. Burn-after-read drops disappear after the first open, and public links always burn once opened.",
        "Tú eliges: de 10 minutos a 7 días. Los envíos que se queman al abrir desaparecen tras la primera apertura, y los enlaces públicos siempre se queman al abrirse.",
        "Você escolhe: de 10 minutos a 7 dias. Envios que queimam ao abrir somem após a primeira abertura, e links públicos sempre queimam ao serem abertos.",
    ),
    "faqNearbyQ": ("Why can't I see my other device nearby?", "¿Por qué no veo mi otro dispositivo cerca?", "Por que não vejo meu outro dispositivo por perto?"),
    "faqNearbyA": (
        "Both devices need to be signed in, and the receiving one must be visible (Receive → Be visible). Your own devices always find each other; people nearby need Bluetooth on. A browser only sees your own devices.",
        "Ambos dispositivos deben tener la sesión iniciada y el que recibe debe estar visible (Recibir → Ser visible). Tus dispositivos siempre se encuentran; las personas cercanas necesitan el Bluetooth activado. Un navegador solo ve tus propios dispositivos.",
        "Os dois dispositivos precisam estar conectados e o que recebe precisa estar visível (Receber → Ficar visível). Seus dispositivos sempre se encontram; pessoas por perto precisam do Bluetooth ligado. Um navegador só vê seus próprios dispositivos.",
    ),
    "faqLimitsQ": ("What are the limits?", "¿Cuáles son los límites?", "Quais são os limites?"),
    "faqLimitsA": (
        "On the free plan: up to {dropMb} MB per drop and {dayMb} MB per day, 20 files per drop. Premium raises a drop to 80, 150 or 250 MB and adds Dropmail.",
        "En el plan gratuito: hasta {dropMb} MB por envío y {dayMb} MB al día, 20 archivos por envío. Premium sube un envío a 80, 150 o 250 MB y suma Dropmail.",
        "No plano gratuito: até {dropMb} MB por envio e {dayMb} MB por dia, 20 arquivos por envio. O Premium aumenta um envio para 80, 150 ou 250 MB e inclui o Dropmail.",
        {"dropMb": I, "dayMb": I},
    ),
    "faqDownloadsQ": ("Where do downloads go?", "¿Dónde quedan las descargas?", "Para onde vão os downloads?"),
    "faqDownloadsA": (
        "Ubuntu: your Downloads folder. Android: Download/Peteca. Web: your browser's downloads. Tap Show in folder after a download to open it.",
        "Ubuntu: tu carpeta Descargas. Android: Download/Peteca. Web: las descargas del navegador. Toca Mostrar en la carpeta después de descargar para abrirla.",
        "Ubuntu: sua pasta Downloads. Android: Download/Peteca. Web: os downloads do navegador. Toque em Mostrar na pasta depois de baixar para abri-la.",
    ),
    "faqPrivacyQ": ("Is it private?", "¿Es privado?", "É privado?"),
    "faqPrivacyA": (
        "Only signed-in users can open drops, and only with the code or link. Files are not end-to-end encrypted, so don't send secrets you aren't ready to expose.",
        "Solo los usuarios con sesión iniciada pueden abrir envíos, y solo con el código o el enlace. Los archivos no tienen cifrado de extremo a extremo, así que no envíes secretos que no estés dispuesto a exponer.",
        "Só usuários conectados podem abrir envios, e só com o código ou o link. Os arquivos não têm criptografia de ponta a ponta, então não envie segredos que você não aceita expor.",
    ),
    "faqDataQ": ("What data does Peteca collect?", "¿Qué datos recoge Peteca?", "Quais dados a Peteca coleta?"),
    "faqDataA": (
        "Anonymous usage events (like \"a drop was sent\", its size and how long it took) and crash reports, to fix bugs and improve the app. They use a random id for this device, never your email, codes, file names or text. Turn it off in the account menu: Share usage and crash reports.",
        "Eventos de uso anónimos (como \"se envió algo\", su tamaño y cuánto tardó) e informes de errores, para corregir fallos y mejorar la app. Usan un id aleatorio de este dispositivo, nunca tu correo, códigos, nombres de archivo ni textos. Desactívalo en el menú de la cuenta: Compartir uso e informes de errores.",
        "Eventos de uso anônimos (como \"um envio foi feito\", o tamanho e quanto tempo levou) e relatórios de erros, para corrigir falhas e melhorar o app. Eles usam um id aleatório deste dispositivo, nunca seu e-mail, códigos, nomes de arquivo ou textos. Desative no menu da conta: Compartilhar uso e relatórios de erros.",
    ),
    "supportStillNeed": ("Still need help?", "¿Aún necesitas ayuda?", "Ainda precisa de ajuda?"),
    "supportStillNeedBody": (
        "Open a ticket and tell us what happened. We'll answer by email.",
        "Abre un ticket y cuéntanos qué pasó. Te responderemos por correo.",
        "Abra um chamado e conte o que aconteceu. Responderemos por e-mail.",
    ),
    "ticketOpen": ("Open a ticket", "Abrir un ticket", "Abrir um chamado"),
    "ticketCategory": ("Topic", "Tema", "Assunto"),
    "ticketCategoryBug": ("Something is broken", "Algo no funciona", "Algo não funciona"),
    "ticketCategoryQuestion": ("Question", "Pregunta", "Dúvida"),
    "ticketCategoryBilling": ("Plans and payments", "Planes y pagos", "Planos e pagamentos"),
    "ticketCategoryOther": ("Other", "Otro", "Outro"),
    "ticketSubject": ("Subject", "Asunto", "Título"),
    "ticketMessage": ("What happened?", "¿Qué pasó?", "O que aconteceu?"),
    "ticketSend": ("Send ticket", "Enviar ticket", "Enviar chamado"),
    "ticketCreated": ("Ticket #{ref} created", "Ticket #{ref} creado", "Chamado #{ref} criado", {"ref": S}),
    "ticketCreatedBody": (
        "We got it. To make sure we see it right away, send it to us too:",
        "Lo recibimos. Para que lo veamos enseguida, envíanoslo también:",
        "Recebemos. Para vermos na hora, envie para nós também:",
    ),
    "ticketCreatedNoContact": ("We got it and will get back to you by email.", "Lo recibimos y te responderemos por correo.", "Recebemos e responderemos por e-mail."),
    "ticketByEmail": ("Send by email", "Enviar por correo", "Enviar por e-mail"),
    "ticketByTelegram": ("Send on Telegram", "Enviar por Telegram", "Enviar pelo Telegram"),
    "ticketsMine": ("Your tickets", "Tus tickets", "Seus chamados"),
    "ticketStatusOpen": ("Open", "Abierto", "Aberto"),
    "ticketStatusAnswered": ("Answered", "Respondido", "Respondido"),
    "ticketStatusClosed": ("Closed", "Cerrado", "Fechado"),
    "errTicketEmpty": ("Add a subject and a message.", "Añade un asunto y un mensaje.", "Adicione um título e uma mensagem."),
    "errTicketTooLong": ("That's too long. Keep it under {max} characters.", "Es demasiado largo. Usa menos de {max} caracteres.", "Está longo demais. Use menos de {max} caracteres.", {"max": I}),
    "deleteAccount": ("Delete account", "Eliminar cuenta", "Excluir conta"),
    "deleteAccountTitle": ("Delete your account?", "¿Eliminar tu cuenta?", "Excluir sua conta?"),
    "deleteAccountBody": (
        "This permanently deletes your account, your drops and their files, and your support tickets. It can't be undone. Enter your password to confirm.",
        "Esto elimina para siempre tu cuenta, tus envíos y sus archivos, y tus tickets de soporte. No se puede deshacer. Escribe tu contraseña para confirmar.",
        "Isso exclui para sempre sua conta, seus envios e os arquivos deles, e seus chamados de suporte. Não dá para desfazer. Digite sua senha para confirmar.",
    ),
    "accountDeleted": ("Your account was deleted.", "Tu cuenta fue eliminada.", "Sua conta foi excluída."),
    "windowMinimize": ("Minimize", "Minimizar", "Minimizar"),
    "windowMaximize": ("Maximize", "Maximizar", "Maximizar"),
    "windowRestore": ("Restore", "Restaurar", "Restaurar"),
    "closeTitle": ("Keep Peteca in the top bar?", "¿Mantener Peteca en la barra superior?", "Manter a Peteca na barra superior?"),
    "closeBody": (
        "Peteca can keep running in the top bar, so you can open it any time and stay visible to nearby devices.",
        "Peteca puede seguir funcionando en la barra superior para que lo abras cuando quieras y sigas visible para dispositivos cercanos.",
        "A Peteca pode continuar rodando na barra superior para você abrir quando quiser e continuar visível para dispositivos próximos.",
    ),
    "closeKeep": ("Keep in top bar", "Mantener en la barra", "Manter na barra"),
    "closeQuit": ("Quit", "Salir", "Sair"),
}


def main():
    locales = ["en", "es", "pt"]
    out = {loc: {"@@locale": loc} for loc in locales}
    for key, entry in STRINGS.items():
        texts, placeholders = entry[:3], (entry[3] if len(entry) > 3 else None)
        for loc, text in zip(locales, texts):
            out[loc][key] = text
        if placeholders:
            out["en"]["@" + key] = {
                "placeholders": {name: {"type": t} for name, t in placeholders.items()}
            }
    for loc in locales:
        path = os.path.join(ROOT, "lib", "l10n", f"app_{loc}.arb")
        with open(path, "w", encoding="utf-8") as f:
            json.dump(out[loc], f, ensure_ascii=False, indent=2)
            f.write("\n")
        print("wrote", os.path.relpath(path, ROOT), len(out[loc]) - 1, "entries")


if __name__ == "__main__":
    main()
