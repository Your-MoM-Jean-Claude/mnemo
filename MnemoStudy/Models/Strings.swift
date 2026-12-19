import Foundation

// Central localization — add keys here, extend per language below.
extension AppLanguage {

    // MARK: - Tabs
    var tabLibrary: String     { t("Library",    "Knihovny",    "Biblioteca") }
    var tabStats: String       { t("Statistics", "Statistiky",  "Estadísticas") }
    var tabSettings: String    { t("Settings",   "Nastavení",   "Ajustes") }

    // MARK: - Splash
    var splashGreetingMorning: String  { t("Good morning",   "Dobré ráno",   "Buenos días") }
    var splashGreetingDay: String      { t("Good afternoon", "Dobrý den",    "Buenas tardes") }
    var splashGreetingEvening: String  { t("Good evening",   "Dobrý večer",  "Buenas noches") }
    var splashLastStudied: String      { t("Last studied",   "Naposledy",    "Último estudio") }
    var splashTapToContinue: String    { t("Tap to continue","Klepnutím pokračujte","Toca para continuar") }

    // MARK: - Library
    var libraryEmpty: String      { t("No decks yet",    "Žádné knihovny",   "Sin mazos") }
    var libraryAdd: String        { t("Add deck",        "Přidat knihovnu",  "Añadir mazo") }
    var libraryNewFolder: String  { t("New folder",      "Nová složka",      "Nueva carpeta") }
    var libraryImport: String     { t("Import from file","Importovat soubor","Importar archivo") }
    var librarySearch: String     { t("Search",          "Hledat",           "Buscar") }
    var libraryCards: String      { t("cards",           "karet",            "tarjetas") }
    var libraryTemporary: String  { t("Wrong answers",   "Špatné odpovědi",  "Respuestas erróneas") }
    var libraryDelete: String     { t("Delete",          "Smazat",           "Eliminar") }
    var libraryRename: String     { t("Rename",          "Přejmenovat",      "Renombrar") }
    var libraryEditCards: String  { t("Edit cards",      "Upravit kartičky", "Editar tarjetas") }
    var libraryMoveToFolder: String { t("Move to folder","Přesunout do složky","Mover a carpeta") }
    var libraryShare: String      { t("Share",           "Sdílet",           "Compartir") }
    var libraryStudy: String      { t("Study",           "Studovat",         "Estudiar") }
    var librarySRSDue: String     { t("due today",       "dnes ke zkoušení", "para hoy") }
    var reviewDue: String         { t("Review due",      "Procvičit splatné","Repasar pendientes") }
    var reviewDeckName: String    { t("Daily review",    "Denní opakování",  "Repaso diario") }
    var reviewCardsDue: String    { t("cards due for review", "karet ke zopakování", "tarjetas para repasar") }
    var emptyDeckTitle: String    { t("No cards yet",    "Zatím žádné kartičky", "Sin tarjetas") }
    var emptyDeckMsg: String      {
        t("This deck has no cards. Add or import some first.",
          "Tato knihovna nemá žádné kartičky. Nejprve nějaké přidejte nebo naimportujte.",
          "Este mazo no tiene tarjetas. Añade o importa algunas primero.")
    }
    var deleteDeckConfirm: String {
        t("Delete this deck? This can't be undone.",
          "Smazat tuto knihovnu? Tuto akci nelze vrátit.",
          "¿Eliminar este mazo? No se puede deshacer.")
    }
    var deleteFolderConfirm: String {
        t("Delete this folder? You can keep its decks or delete them too.",
          "Smazat tuto složku? Knihovny v ní můžete ponechat, nebo smazat s ní.",
          "¿Eliminar esta carpeta? Puedes conservar sus mazos o eliminarlos también.")
    }

    // MARK: - Deck editor
    var editorNewDeck: String     { t("New deck",        "Nová knihovna",    "Nuevo mazo") }
    var editorEditDeck: String    { t("Edit deck",       "Upravit knihovnu", "Editar mazo") }
    var editorDeckName: String    { t("Deck name",       "Název knihovny",   "Nombre del mazo") }
    var editorAddCard: String     { t("Add card",        "Přidat kartu",     "Añadir tarjeta") }
    var editorFront: String       { t("Front",           "Přední strana",    "Anverso") }
    var editorBack: String        { t("Back",            "Zadní strana",     "Reverso") }
    var editorFormatHint: String  {
        t("Format: word - translation / alternative",
          "Formát: slovo - překlad / alternativa",
          "Formato: palabra - traducción / alternativa")
    }
    var editorFormatHintTitle: String { t("Format guide", "Formát", "Formato") }
    var editorFormatHintBody: String  {
        t(
            "One pair per line:  front - back\nAlternatives: front - answer1 / answer2\nSkip a line or use # for comments\n\nExamples:\nhello - ahoj / čau\nrun - běžet / utíkat",
            "Jeden pár na řádek:  přední - zadní\nAlternativy: přední - odpověď1 / odpověď2\nPrázdný řádek nebo # = komentář\n\nPříklady:\nhello - ahoj / čau\nrun - běžet / utíkat",
            "Un par por línea:  frente - reverso\nAlternativas: frente - resp1 / resp2\nLínea vacía o # = comentario\n\nEjemplos:\nhello - hola / buenas\nrun - correr / huir"
        )
    }
    var editorCardsText: String   { t("Cards (one per line)", "Kartičky (jeden pár na řádek)", "Tarjetas (un par por línea)") }
    var editorCardCount: String   { t("cards", "karet", "tarjetas") }
    var editorSave: String        { t("Save",            "Uložit",           "Guardar") }
    var editorCancel: String      { t("Cancel",          "Zrušit",           "Cancelar") }
    var editorPaste: String       { t("Paste text",      "Vložit text",      "Pegar texto") }
    var editorPasteHint: String   {
        t("Paste your pairs (one per line):\nword - translation / alternative",
          "Vložte páry (jeden na řádek):\nslovo - překlad / alternativa",
          "Pega tus pares (uno por línea):\npalabra - traducción / alternativa")
    }

    // MARK: - Import
    var importTitle: String       { t("Import",          "Import",           "Importar") }
    var importSupported: String   {
        t("Supported format: .txt with \"front - back\" per line",
          "Podporovaný formát: .txt s \"přední - zadní\" na každém řádku",
          "Formato admitido: .txt con \"anverso - reverso\" por línea")
    }
    var importChooseFile: String  { t("Choose file",     "Vybrat soubor",    "Elegir archivo") }
    var importError: String       { t("Import failed",   "Chyba importu",    "Error al importar") }

    // MARK: - Study settings
    var settingsStudyTitle: String   { t("Study settings",  "Nastavení studia",  "Configuración") }
    var settingsDirection: String    { t("Direction",        "Směr",              "Dirección") }
    var settingsFrontToBack: String  { t("Front → Back",     "Přední → Zadní",    "Frente → Atrás") }
    var settingsBackToFront: String  { t("Back → Front",     "Zadní → Přední",    "Atrás → Frente") }
    var settingsRandom: String       { t("Random",           "Náhodně",           "Aleatorio") }
    var settingsSectionSize: String  { t("Section size",     "Velikost sekce",    "Tamaño de sección") }
    var settingsRequired: String     { t("Required correct", "Počet správných",   "Correctas requeridas") }
    var settingsMode: String         { t("Study mode",       "Způsob zkoušení",   "Modo de estudio") }
    var settingsModeTyping: String   { t("Typing",           "Psaní",             "Escribir") }
    var settingsModeShow: String     { t("Show",             "Zobrazení",         "Mostrar") }
    var settingsModeQuiz: String     { t("Quiz",             "Kvíz",              "Cuestionario") }
    var settingsOrder: String        { t("Card order",       "Pořadí karet",      "Orden de tarjetas") }
    var settingsOrderAsc: String     { t("Ascending",        "Vzestupně",         "Ascendente") }
    var settingsOrderDesc: String    { t("Descending",       "Sestupně",          "Descendente") }
    var settingsStart: String        { t("Start",            "Začít",             "Iniciar") }

    // MARK: - Study view
    var studyCardOf: String          { t("of",               "z",                 "de") }
    var studyTypeAnswer: String      { t("Type the answer",  "Napište odpověď",   "Escribe la respuesta") }
    var studyCheck: String           { t("Check",            "Zkontrolovat",      "Comprobar") }
    var studyKnow: String            { t("I know it",        "Znám",              "Lo sé") }
    var studyDontKnow: String        { t("Don't know",       "Neznám",            "No lo sé") }
    var studyCorrect: String         { t("Correct!",         "Správně!",          "¡Correcto!") }
    var studyWrong: String           { t("Wrong",            "Špatně",            "Incorrecto") }
    var studyCorrectAnswer: String   { t("Correct answer:",  "Správná odpověď:",  "Respuesta correcta:") }
    var studyYourAnswer: String      { t("Your answer:",     "Tvoje odpověď:",    "Tu respuesta:") }
    var statsMemoryTitle: String     { t("Memory", "Paměť", "Memoria") }
    func statsRetention(reviews: Int) -> String {
        t("of \(reviews) due reviews recalled (30 days)", "z \(reviews) opakování v termínu si pamatuješ (30 dní)", "de \(reviews) repasos a tiempo recordados (30 días)")
    }
    var statsRetentionEmpty: String  {
        t("Appears once SRS cards come due.", "Ukáže se, až SRS karty přijdou na řadu.", "Aparece cuando toquen repasos SRS.")
    }
    var statsByInterval: String      { t("By gap since last review", "Podle odstupu od minula", "Según el tiempo desde el último repaso") }
    var statsDaysShort: String       { t("d", "d", "d") }
    var statsTopMissed: String       { t("Most missed", "Nejčastější chyby", "Más fallados") }
    func statsAnswersLogged(_ n: Int) -> String {
        t("\(n) answers in history (this device)", "\(n) odpovědí v historii (toto zařízení)", "\(n) respuestas en el historial (este dispositivo)")
    }
    func reminderDue(_ n: Int) -> String {
        let cs = n == 1 ? "1 kartička" : (n < 5 ? "\(n) kartičky" : "\(n) kartiček")
        return t("\(n) card\(n == 1 ? "" : "s") waiting for review today 🧠",
                 "Dnes na tebe čeká \(cs) k opakování 🧠",
                 "Hoy te esperan \(n) tarjeta\(n == 1 ? "" : "s") para repasar 🧠")
    }
    var mistakesFolderName: String   { t("Mistakes", "Chybná slovíčka", "Errores") }
    func mistakesDeckName(_ n: Int) -> String { t("Mistakes \(n)", "Chyby \(n)", "Errores \(n)") }
    var studyTypo: String            { t("Almost!", "Skoro!", "¡Casi!") }
    var studyTypoHint: String        {
        t("One letter off — counts as a mistake. You typed:", "Jedno písmeno vedle — počítá se jako chyba. Napsal(a) jsi:", "Una letra de diferencia — cuenta como error. Escribiste:")
    }
    var studyAccentSlip: String      { t("Watch the accents", "Pozor na diakritiku", "Ojo con las tildes") }

    // MARK: - SRS daily queue / answer checking settings
    var srsTodayTitle: String        { t("Today (SRS)", "Dnes podle SRS", "Hoy (SRS)") }
    func srsToday(due: Int, new: Int) -> String {
        t("\(due) to review · \(new) new", "\(due) k opakování · \(new) nových", "\(due) para repasar · \(new) nuevas")
    }
    func srsNothingDue(inDays: Int?) -> String {
        guard let d = inDays else {
            return t("All done for today.", "Na dnes hotovo.", "Todo listo por hoy.")
        }
        let cs = d == 1 ? "zítra" : (d < 5 ? "za \(d) dny" : "za \(d) dní")
        let en = d == 1 ? "tomorrow" : "in \(d) days"
        let es = d == 1 ? "mañana" : "en \(d) días"
        return t("All done for today. Next review \(en).", "Na dnes hotovo. Další opakování \(cs).", "Todo listo por hoy. Próximo repaso \(es).")
    }
    var srsPracticeAll: String       { t("Practise the whole deck", "Procvičit celý balíček", "Practicar todo el mazo") }
    var srsPracticeAllHint: String   {
        t("Cards that aren't due keep their schedule — unless you get them wrong.",
          "Karty, které ještě nejsou na řadě, si plán ponechají — pokud je nezodpovíte špatně.",
          "Las tarjetas que no tocan mantienen su plan, salvo que falles.")
    }
    var settingsNewPerDay: String    { t("New cards per day", "Nových karet denně", "Tarjetas nuevas al día") }
    var settingsNewPerDayHint: String {
        t("Per deck. Fewer new cards = fewer reviews piling up later.",
          "Na balíček. Méně nových karet = méně opakování, která se později nahromadí.",
          "Por mazo. Menos nuevas = menos repasos acumulados después.")
    }
    var settingsAccents: String      { t("Forgive missing accents", "Tolerovat diakritiku", "Perdonar tildes") }
    var settingsAccentsDesc: String  {
        t("“kvetinac” counts for “květináč”. You'll still see the correct spelling.",
          "„kvetinac“ se uzná za „květináč“. Správný tvar se vždy ukáže.",
          "“cafe” cuenta como “café”. Siempre verás la forma correcta.")
    }
    var studyFinish: String          { t("Finish",           "Dokončit",          "Finalizar") }
    var studyReveal: String          { t("Reveal answer",    "Odkrýt odpověď",    "Revelar respuesta") }

    // MARK: - Results
    var resultsTitle: String         { t("Session results",  "Výsledky sezení",   "Resultados") }
    var resultsAccuracy: String      { t("Accuracy",         "Úspěšnost",         "Precisión") }
    var resultsAnswered: String      { t("Answered",         "Zodpovězeno",       "Respondidas") }
    var resultsTime: String          { t("Time",             "Čas",               "Tiempo") }
    var resultsDone: String          { t("Done",             "Hotovo",            "Listo") }
    var resultsStudyAgain: String    { t("Study again",      "Znovu studovat",    "Estudiar de nuevo") }
    var resultsWrongCreated: String  {
        t("A \"Wrong answers\" deck has been created.",
          "Byla vytvořena knihovna se špatnými odpověďmi.",
          "Se creó un mazo de respuestas incorrectas.")
    }

    // MARK: - Statistics
    var statsStreak: String          { t("Day streak",       "Série dní",         "Racha") }
    var statsAccuracy: String        { t("Accuracy",         "Úspěšnost",         "Precisión") }
    var statsSessions: String        { t("Sessions",         "Sezení",            "Sesiones") }
    var statsAllDecks: String        { t("All decks",        "Všechny knihovny",  "Todos los mazos") }
    var statsSessionHistory: String  { t("Session history",  "Historie sezení",   "Historial") }
    var statsToday: String           { t("Today",            "Dnes",              "Hoy") }
    var statsNoData: String          { t("No study sessions yet.", "Zatím žádná sezení.", "Sin sesiones aún.") }

    // MARK: - Settings
    var settingsDailyGoal: String    { t("Daily goal",       "Denní cíl",         "Meta diaria") }
    var settingsMinutes: String      { t("min",              "min",               "min") }
    var settingsNotifications: String{ t("Reminders",        "Připomínky",        "Recordatorios") }
    var settingsAddReminder: String  { t("Add reminder",     "Přidat připomínku", "Añadir recordatorio") }
    var settingsSnooze: String       { t("Pause reminders for 10 min", "Pozastavit připomínky na 10 min", "Pausar recordatorios 10 min") }
    var settingsSnoozed: String      { t("Reminders paused for 10 minutes", "Připomínky pozastaveny na 10 minut", "Recordatorios pausados 10 minutos") }
    var settingsLanguage: String     { t("Language",         "Jazyk",             "Idioma") }
    var settingsSRS: String          { t("Spaced Repetition (SRS)", "Opakování se rozestupy (SRS)", "Repetición espaciada (SRS)") }
    var settingsSRSDesc: String      {
        t("SRS schedules each card for review at the optimal time — right before you forget it. Cards answered correctly appear less often; wrong answers sooner.",
          "SRS naplánuje každou kartu k zopakování ve správný čas — těsně před tím, než zapomenete. Správné odpovědi se zobrazují méně, špatné dříve.",
          "SRS programa cada tarjeta para revisarla en el momento óptimo. Las respuestas correctas aparecen menos; las incorrectas, antes.")
    }
    var settingsVersion: String      { t("Version",          "Verze",             "Versión") }
    var settingsFileFormats: String  { t("Supported file formats", "Podporované formáty souborů", "Formatos admitidos") }
    var settingsFileFormatsDesc: String {
        t("Import .txt files with one pair per line:\nword - translation / alternative\n\nAlso works: CSV and tab-separated files (Excel, Numbers, Google Sheets), Quizlet export, and Anki: File → Export → “Notes in Plain Text”. The first two columns become the card.\n\nLines starting with # are ignored (comments).",
          "Importujte .txt soubory s jedním párem na řádek:\nslovo - překlad / alternativa\n\nFunguje i: CSV a soubory s tabulátory (Excel, Numbers, Google Tabulky), export z Quizletu a Anki: Soubor → Exportovat → „Poznámky jako prostý text“. Karta vznikne z prvních dvou sloupců.\n\nŘádky začínající # jsou ignorovány (komentáře).",
          "Importa archivos .txt con un par por línea:\npalabra - traducción / alternativa\n\nTambién: CSV y archivos con tabuladores (Excel, Numbers, Google Sheets), exportación de Quizlet y Anki: Archivo → Exportar → “Notas en texto plano”. Las dos primeras columnas forman la tarjeta.\n\nLas líneas que empiezan por # se ignoran.")
    }

    // MARK: - Paywall
    var paywallTitle: String         { t("Mnemo Study Pro",  "Mnemo Study Pro",   "Mnemo Study Pro") }
    var paywallSubtitle: String      {
        t("Your free trial has ended. Unlock full access to continue.",
          "Vaše zkušební doba skončila. Odemkněte plný přístup.",
          "Tu período de prueba ha terminado. Desbloquea el acceso completo.")
    }
    var paywallFeature1: String      { t("Unlimited decks & cards",      "Neomezené knihovny a karty",   "Mazos y tarjetas ilimitados") }
    var paywallFeature2: String      { t("All study modes",              "Všechny způsoby zkoušení",     "Todos los modos de estudio") }
    var paywallFeature3: String      { t("Spaced repetition (SRS)",      "Opakování se rozestupy",       "Repetición espaciada") }
    var paywallFeature4: String      { t("Statistics & progress",        "Statistiky a pokrok",          "Estadísticas y progreso") }
    var paywallPurchase: String      { t("Unlock",                       "Odemknout",                    "Desbloquear") }
    var paywallRestore: String       { t("Restore purchase",             "Obnovit nákup",                "Restaurar compra") }
    var paywallCancelAnytime: String { t("One-time purchase · yours forever", "Jednorázově · navždy vaše", "Pago único · tuyo para siempre") }
    var paywallFounder: String       { t("🚀 Launch price — going up soon", "🚀 Zaváděcí cena — brzy se zvýší", "🚀 Precio de lanzamiento — subirá pronto") }
    var paywallProActive: String     { t("Pro unlocked — thank you! 🎉", "Pro odemčeno — děkujeme! 🎉", "Pro desbloqueado — ¡gracias! 🎉") }
    var paywallNothingToRestore: String {
        t("No previous purchase found on this Apple ID.",
          "K tomuto Apple ID nebyl nalezen žádný dřívější nákup.",
          "No se encontró ninguna compra previa con este Apple ID.")
    }
    var proRow: String               { t("Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro") }
    var proTrialLeft: String         { t("sessions of full access left", "sezení s plným přístupem", "sesiones de acceso completo") }
    var gateDecksMsg: String         {
        t("The free version includes 1 custom deck. Unlock Pro for unlimited decks, SRS, import and more.",
          "Verze zdarma obsahuje 1 vlastní knihovnu. Odemkněte Pro pro neomezené knihovny, SRS, import a další.",
          "La versión gratuita incluye 1 mazo propio. Desbloquea Pro para mazos ilimitados, SRS, importación y más.")
    }
    var gateSRSMsg: String           {
        t("Spaced Repetition is a Pro feature. Unlock Pro to let Mnemo schedule your reviews automatically.",
          "Opakování s rozestupy je funkce Pro. Odemkněte Pro a nechte Mnemo plánovat opakování automaticky.",
          "La repetición espaciada es una función Pro. Desbloquea Pro para que Mnemo programe tus repasos.")
    }

    // MARK: - Folder
    var folderName: String           { t("Folder name",      "Název složky",      "Nombre de carpeta") }
    var folderCreate: String         { t("Create folder",    "Vytvořit složku",   "Crear carpeta") }
    var libraryMoveOut: String       { t("Remove from folder","Vyjmout ze složky", "Quitar de la carpeta") }
    var libraryMoveToFolderTitle: String { t("Move to folder", "Přesunout do složky", "Mover a carpeta") }

    // MARK: - Library (build 47: folders, bulk actions)
    var libraryStartTitle: String    { t("Start your first deck", "Založte první knihovnu", "Crea tu primer mazo") }
    var libraryStartHint: String {
        t("Write your own word pairs or import a .txt file. Folders keep larger collections tidy.",
          "Napište vlastní dvojice slov nebo naimportujte .txt soubor. Složky udrží pořádek i ve větší sbírce.",
          "Escribe tus propios pares de palabras o importa un archivo .txt. Las carpetas mantienen el orden.")
    }
    var libraryFolders: String       { t("Folders", "Složky", "Carpetas") }
    var libraryDecksSection: String  { t("Decks", "Knihovny", "Mazos") }
    var libraryUnfiled: String       { t("Not in a folder", "Mimo složky", "Sin carpeta") }
    var libraryEdit: String          { t("Edit", "Upravit", "Editar") }
    var libraryDone: String          { t("Done", "Hotovo", "Listo") }
    var libraryEditText: String      { t("Edit as text", "Upravit jako text", "Editar como texto") }
    var libraryMoveSelected: String  { t("Move", "Přesunout", "Mover") }
    var librarySelectedCount: String { t("selected", "vybráno", "seleccionados") }
    var bulkDeleteConfirm: String {
        t("Delete the selected items? This can't be undone.",
          "Smazat vybrané položky? Tuto akci nelze vrátit.",
          "¿Eliminar los elementos seleccionados? No se puede deshacer.")
    }
    var folderOpen: String           { t("Open", "Otevřít", "Abrir") }
    var folderAddDeck: String        { t("New deck here", "Nová knihovna sem", "Nuevo mazo aquí") }
    var folderImportHere: String     { t("Import file here", "Importovat sem", "Importar aquí") }
    var folderDelete: String         { t("Delete folder", "Smazat složku", "Eliminar carpeta") }
    var folderDeleteKeep: String     { t("Delete folder, keep its decks", "Smazat složku, knihovny ponechat", "Eliminar carpeta, conservar mazos") }
    var folderDeleteAll: String      { t("Delete folder and its decks", "Smazat složku i s knihovnami", "Eliminar carpeta y sus mazos") }
    var folderDecksCount: String     { t("decks", "knihoven", "mazos") }
    var folderColor: String          { t("Folder colour", "Barva složky", "Color de carpeta") }
    var folderEmptyTitle: String     { t("This folder is empty", "Složka je prázdná", "Carpeta vacía") }
    var folderEmptyHint: String {
        t("Create a deck here, import a file, or move decks in from the library (swipe a deck → Move).",
          "Vytvořte tu knihovnu, naimportujte soubor, nebo sem přesuňte knihovny (přejeďte po knihovně → Přesunout).",
          "Crea un mazo aquí, importa un archivo o mueve mazos (desliza un mazo → Mover).")
    }
    var moveSheetTitle: String       { t("Move to…", "Přesunout do…", "Mover a…") }
    var moveNoFolder: String         { t("No folder", "Bez složky", "Sin carpeta") }
    var moveNewFolder: String        { t("New folder…", "Nová složka…", "Nueva carpeta…") }
    var homeStreak: String           { t("day streak", "dní v řadě", "días seguidos") }
    var homeTodayMinutes: String     { t("min today", "min dnes", "min hoy") }
    var editorFolder: String         { t("Folder", "Složka", "Carpeta") }
    var resultsCorrect: String       { t("Correct", "Správně", "Correctas") }

    // MARK: - Study setup (build 48)
    var studyHowTitle: String        { t("How you'll learn", "Jak se budete učit", "Cómo aprenderás") }
    var studyBatchTitle: String      { t("Words at a time", "Slovíček naráz", "Palabras a la vez") }
    var studyBatchHint: String {
        t("They take turns. When one is learned, the next word from the deck joins in. Minimum 5.",
          "Střídají se mezi sebou. Když se jedno naučíte, přidá se další z knihovny. Minimum je 5.",
          "Se van turnando. Cuando aprendes una, entra la siguiente del mazo. Mínimo 5.")
    }
    func studyBatchSmallDeck(_ n: Int) -> String {
        t("This deck has only \(n) cards, so all of them are in play.",
          "Knihovna má jen \(n) kartiček, takže se procvičují všechny naráz.",
          "Este mazo solo tiene \(n) tarjetas, así que todas entran a la vez.")
    }
    var studyRepeatTitle: String {
        t("Correct answers before a word moves on",
          "Kolikrát správně, než slovíčko odejde",
          "Aciertos antes de que una palabra salga")
    }
    var studyRepeatHint: String {
        t("A mistake starts that word's count again from zero.",
          "Chyba vrací počítání toho slovíčka zpět na nulu.",
          "Un error reinicia el contador de esa palabra.")
    }
    func studySummary(batch: Int, required: Int, total: Int) -> String {
        let times: String
        switch self {
        case .cs: times = required == 1 ? "jednou" : "\(required)× za sebou"
        case .es: times = required == 1 ? "una vez" : "\(required) veces seguidas"
        case .en: times = required == 1 ? "once" : "\(required) times in a row"
        }
        let csWords: String = {
            if batch == 1 { return "Ve hře je 1 slovíčko" }
            if batch < 5 { return "Ve hře jsou vždy \(batch) slovíčka" }
            return "Ve hře je vždy \(batch) slovíček"
        }()
        return t("\(batch) words are in play and take turns. A word leaves once you answer it \(times); the next one takes its place until you've been through all \(total).",
                 "\(csWords) a střídají se. Slovíčko odejde, až ho zodpovíte správně \(times); jeho místo zaujme další, dokud neprojdete všech \(total).",
                 "Hay \(batch) palabras en juego que se van turnando. Una palabra sale cuando la aciertas \(times); entra la siguiente hasta completar las \(total).")
    }
    var sampleFolderName: String     { t("Sample decks", "Ukázkové knihovny", "Mazos de ejemplo") }

    // MARK: - Paywall states
    var paywallLoading: String       { t("Loading price…", "Načítám cenu…", "Cargando precio…") }
    var paywallUnavailable: String {
        t("The App Store isn't responding. Check your connection and try again.",
          "App Store neodpovídá. Zkontrolujte připojení a zkuste to znovu.",
          "La App Store no responde. Revisa tu conexión e inténtalo de nuevo.")
    }
    var paywallRetry: String         { t("Try again", "Zkusit znovu", "Reintentar") }
    var paywallPending: String {
        t("Purchase is waiting for approval. Pro unlocks as soon as it's approved.",
          "Nákup čeká na schválení. Pro se odemkne, jakmile bude schválen.",
          "La compra está pendiente de aprobación. Pro se desbloqueará al aprobarse.")
    }
    var paywallRestoreFailed: String {
        t("Couldn't reach the App Store to restore. Try again when you're online.",
          "Nepodařilo se spojit s App Store. Zkuste obnovit znovu, až budete online.",
          "No se pudo contactar con la App Store. Inténtalo de nuevo con conexión.")
    }
    var paywallTrialIntro: String {
        t("Unlock everything, once and for good.",
          "Odemkněte vše jednou provždy.",
          "Desbloquéalo todo, de una vez.")
    }

    // MARK: - Common
    var commonOK: String             { t("OK",    "OK",     "OK") }
    var commonAdd: String            { t("Add",   "Přidat", "Añadir") }
    var commonClose: String          { t("Close", "Zavřít", "Cerrar") }
    var commonOptional: String       { t("optional", "nepovinné", "opcional") }

    // MARK: - Library empty / search states
    var libraryEmptyHint: String {
        t("Tap + to add a deck or import a file",
          "Klepnutím na + přidáte knihovnu nebo naimportujete soubor",
          "Toca + para añadir un mazo o importar un archivo")
    }
    var librarySearchNoResults: String {
        t("Nothing found", "Nic nenalezeno", "Sin resultados")
    }
    var librarySearchNoResultsHint: String {
        t("No deck matches that name.",
          "Žádná knihovna tomu názvu neodpovídá.",
          "Ningún mazo coincide con ese nombre.")
    }

    // MARK: - Quick-start presets
    var presetQuickStart: String { t("Quick start", "Rychlý start",  "Inicio rápido") }
    var presetStudent: String    { t("Student",     "Student",       "Estudiante") }
    var presetCasual: String     { t("Casual",      "Pohoda",        "Relajado") }
    var presetTraveler: String   { t("Traveler",    "Cestovatel",    "Viajero") }
    var presetIntensive: String  { t("Intensive",   "Intenzivní",    "Intensivo") }
    var settingsQuizNeedsCards: String {
        t("Quiz needs at least 4 cards",
          "Kvíz potřebuje aspoň 4 kartičky",
          "El cuestionario necesita al menos 4 tarjetas")
    }

    // MARK: - Statistics
    var statsLast7Days: String { t("Last 7 days", "Posledních 7 dní", "Últimos 7 días") }

    // MARK: - Tabs (info + feedback)
    var tabInfo: String              { t("Info",     "Info",       "Info") }
    var tabFeedback: String          { t("Feedback", "Zpětná vazba","Opiniones") }

    // MARK: - Feedback
    var feedbackTitle: String        { t("Feedback", "Zpětná vazba", "Opiniones") }
    var feedbackHeader: String       { t("Help shape Mnemo Study", "Pomozte utvářet Mnemo Study", "Ayuda a mejorar Mnemo Study") }
    var feedbackIntro: String        {
        t("Which features would you like to see next? Your vote directly influences what we build.",
          "Které funkce byste chtěli příště? Váš hlas přímo ovlivňuje, co vytvoříme.",
          "¿Qué funciones te gustaría ver? Tu voto influye directamente en lo que creamos.")
    }
    var feedbackQuestion: String     { t("What would you like to see?", "Co byste si přáli?", "¿Qué te gustaría ver?") }
    var feedbackSyncDesc: String     { t("Keep decks & progress across all your devices", "Knihovny a pokrok na všech zařízeních", "Mazos y progreso en todos tus dispositivos") }
    var feedbackAudioDesc: String    { t("Hear native pronunciation for every card", "Nativní výslovnost u každé karty", "Pronunciación nativa en cada tarjeta") }
    var feedbackDecksDesc: String    { t("More languages, topics, and vocabulary sets", "Více jazyků, témat a sad slovíček", "Más idiomas, temas y vocabulario") }
    var feedbackWatchDesc: String    { t("5 quick cards on your wrist every morning", "5 rychlých karet na zápěstí každé ráno", "5 tarjetas rápidas en tu muñeca cada mañana") }
    var feedbackAIDesc: String       { t("Paste any text and generate cards automatically", "Vložte text a karty se vytvoří samy", "Pega texto y genera tarjetas automáticamente") }
    var feedbackSharingDesc: String  { t("Share your decks with friends via link", "Sdílejte knihovny s přáteli přes odkaz", "Comparte tus mazos con amigos por enlace") }
    var feedbackAudio: String        { t("Audio Pronunciation", "Výslovnost (audio)", "Pronunciación") }
    var feedbackSync: String         { t("iCloud Sync", "Synchronizace iCloud", "Sincronización iCloud") }
    var feedbackMoreDecks: String    { t("More Built-in Decks", "Více vestavěných knihoven", "Más mazos integrados") }
    var feedbackWatch: String        { t("Apple Watch App", "Aplikace pro Apple Watch", "App para Apple Watch") }
    var feedbackAI: String           { t("AI Card Generator", "AI generátor karet", "Generador de tarjetas con IA") }
    var feedbackSharing: String      { t("Deck Sharing", "Sdílení knihoven", "Compartir mazos") }
    var feedbackElse: String         { t("Anything else on your mind?", "Cokoliv dalšího?", "¿Algo más?") }
    var feedbackSend: String         { t("Send Feedback", "Odeslat zpětnou vazbu", "Enviar opinión") }
    var feedbackWriteDirect: String  { t("Write directly:", "Napište přímo:", "Escribe directamente:") }
    var feedbackRate: String         { t("Rate Mnemo Study on the App Store", "Ohodnoťte Mnemo Study v App Store", "Califica Mnemo Study en la App Store") }
    var feedbackThanks: String       { t("Thank you! 🙏", "Děkujeme! 🙏", "¡Gracias! 🙏") }
    var feedbackThanksBody: String   {
        t("Your feedback has been sent. We'll use it to prioritize upcoming features.",
          "Vaše zpětná vazba byla odeslána. Použijeme ji k určení priorit dalších funkcí.",
          "Tu opinión ha sido enviada. La usaremos para priorizar próximas funciones.")
    }

    // MARK: - Onboarding
    var onbContinue: String          { t("Continue", "Pokračovat", "Continuar") }
    var onbStart: String             { t("Get Started", "Začít", "Empezar") }
    var onbTagline: String           { t("Master any language,\none card at a time", "Zvládněte jakýkoliv jazyk,\nkartu po kartě", "Domina cualquier idioma,\nuna tarjeta a la vez") }
    var onbHowTitle: String          { t("How it works", "Jak to funguje", "Cómo funciona") }
    var onbTypingDesc: String        { t("Type the answer from memory", "Napište odpověď zpaměti", "Escribe la respuesta de memoria") }
    var onbShowDesc: String          { t("Reveal the answer, judge yourself", "Odkryjte odpověď, ohodnoťte se", "Revela la respuesta, evalúate") }
    var onbQuizDesc: String          { t("Pick from 4 options", "Vyberte ze 4 možností", "Elige entre 4 opciones") }
    var onbSRSTitle: String          { t("Spaced Repetition", "Opakování s rozestupy", "Repetición espaciada") }
    var onbSRSDesc: String           {
        t("Wrong answers get flagged automatically.\n\nEnable SRS in Settings to schedule each card for review at the perfect moment — right before you forget it.",
          "Špatné odpovědi se automaticky označí.\n\nZapněte SRS v Nastavení a každá karta se naplánuje k zopakování ve správný okamžik — těsně než ji zapomenete.",
          "Las respuestas incorrectas se marcan automáticamente.\n\nActiva SRS en Ajustes para programar cada tarjeta en el momento justo, antes de olvidarla.")
    }

    // MARK: - Notifications — 10 funny + 10 philosophical, rotated randomly
    var notificationMessages: [String] {
        switch self {
        case .en: return [
            // funny
            "Your brain called. It's bored. Feed it words 🧠",
            "Be honest — you've opened Instagram 3× already 👀",
            "Skip today and a kitten forgets a word somewhere 🐱",
            "2 minutes. That's it. I'll even wait ⏳",
            "Polyglots aren't born. They tap this notification 😎",
            "Your flashcards left 47 unread messages 🥺",
            "Your couch will still be there after. Promise 🛋️",
            "Procrastination: 9th dan black belt. Now study 🥋",
            "Words won't learn themselves. Trust me, I tried 🤷",
            "Don't make me send another one of these 😤",
            // philosophical / focus
            "We are what we repeatedly do. A few minutes today is an investment 🌱",
            "Focus is a muscle. Every review strengthens it 💪",
            "Calm. One word. Then another. That's how a language is built 🧱",
            "Five focused minutes beat an hour of distraction 🎯",
            "The master was once a beginner who didn't quit 🧭",
            "The brain grows where you aim your attention 🧠",
            "You don't have to be great to start. Start to be great 🚀",
            "Small progress is still progress ✨",
            "You don't learn a language for a test, but for life 🌍",
            "Discipline is the bridge between goals and results 🌉"
        ]
        case .cs: return [
            // vtipné
            "Volal tvůj mozek. Nudí se. Nakrm ho slovíčky 🧠",
            "Buď upřímný — Instagram už jsi dnes otevřel 3× 👀",
            "Když to dnes vynecháš, někde kotě zapomene slovíčko 🐱",
            "2 minuty. To je vše. Klidně počkám ⏳",
            "Polygloti se nerodí. Ťuknou na tuhle notifikaci 😎",
            "Tvoje kartičky ti nechaly 47 nepřečtených zpráv 🥺",
            "Gauč tu po tom pořád bude. Slibuju 🛋️",
            "Prokrastinace: 9. dan černý pásek. Teď se uč 🥋",
            "Slovíčka se sama nenaučí. Věř mi, zkoušel jsem 🤷",
            "Nenuť mě poslat další takovou 😤",
            // filozoficko-motivační
            "Jsme to, co opakovaně děláme. Pár minut dnes je investice 🌱",
            "Soustředění je sval. Každé opakování ho posiluje 💪",
            "Klid. Jedno slovo. Pak další. Tak se staví jazyk 🧱",
            "Pět minut soustředění porazí hodinu roztěkanosti 🎯",
            "Mistr byl kdysi začátečník, který se nevzdal 🧭",
            "Mozek roste tam, kam směřuješ pozornost 🧠",
            "Nemusíš být skvělý, abys začal. Začni, abys byl skvělý 🚀",
            "Malý pokrok je pořád pokrok ✨",
            "Jazyk se neučíš na zkoušku, ale na celý život 🌍",
            "Disciplína je most mezi cílem a výsledkem 🌉"
        ]
        case .es: return [
            // graciosas
            "Tu cerebro llamó. Está aburrido. Dale palabras 🧠",
            "Sé honesto — ya abriste Instagram 3 veces 👀",
            "Si lo saltas hoy, un gatito olvida una palabra 🐱",
            "2 minutos. Nada más. Hasta espero ⏳",
            "Los políglotas no nacen. Tocan esta notificación 😎",
            "Tus tarjetas te dejaron 47 mensajes sin leer 🥺",
            "El sofá seguirá ahí después. Lo prometo 🛋️",
            "Procrastinación: cinturón negro 9º dan. Ahora estudia 🥋",
            "Las palabras no se aprenden solas. Créeme, lo intenté 🤷",
            "No me hagas enviar otra de estas 😤",
            // filosóficas / concentración
            "Somos lo que hacemos repetidamente. Unos minutos hoy son una inversión 🌱",
            "La concentración es un músculo. Cada repaso lo fortalece 💪",
            "Calma. Una palabra. Luego otra. Así se construye un idioma 🧱",
            "Cinco minutos de concentración vencen una hora de distracción 🎯",
            "El maestro fue un principiante que no se rindió 🧭",
            "El cerebro crece donde diriges tu atención 🧠",
            "No tienes que ser grande para empezar. Empieza para ser grande 🚀",
            "Un pequeño progreso sigue siendo progreso ✨",
            "No aprendes un idioma para un examen, sino para la vida 🌍",
            "La disciplina es el puente entre metas y resultados 🌉"
        ]
        }
    }

    // MARK: - Info / Help
    var infoTitle: String            { t("How it works", "Jak to funguje", "Cómo funciona") }

    var infoAppTitle: String         { t("Getting started", "Začínáme", "Primeros pasos") }
    var infoAppBody: String          {
        t("Mnemo Study helps you memorize anything using flashcards. Each card has a front (the prompt) and a back (the answer). Pick a deck, choose how you want to be tested, and start learning. Wrong answers are collected into a 'Wrong answers' deck pinned under the original so you can drill them until they stick.",
          "Mnemo Study vám pomáhá zapamatovat si cokoliv pomocí kartiček. Každá karta má přední stranu (otázku) a zadní (odpověď). Vyberte knihovnu, zvolte způsob zkoušení a začněte. Špatné odpovědi se sbírají do knihovny „Špatné odpovědi“ připnuté pod původní, abyste je mohli procvičovat, dokud je neumíte.",
          "Mnemo Study te ayuda a memorizar con tarjetas. Cada tarjeta tiene un anverso (la pregunta) y un reverso (la respuesta). Elige un mazo, elige cómo quieres practicar y empieza. Las respuestas incorrectas se recogen en un mazo de «Respuestas erróneas» fijado bajo el original para que las practiques hasta dominarlas.")
    }

    var infoModesTitle: String       { t("Study modes", "Způsoby zkoušení", "Modos de estudio") }
    var infoModesBody: String        {
        t("Typing — type the answer from memory.\nShow — reveal the answer and judge yourself.\nQuiz — pick the right answer from 4 options (needs at least 4 cards).\n\nQuick-start presets (Student, Casual, Traveler, Intensive) set everything up for you in one tap.",
          "Psaní — napište odpověď zpaměti.\nZobrazení — odkryjte odpověď a ohodnoťte se.\nKvíz — vyberte správnou odpověď ze 4 možností (potřebuje aspoň 4 karty).\n\nPresety (Student, Pohoda, Cestovatel, Intenzivní) vám vše nastaví jedním klepnutím.",
          "Escribir — escribe la respuesta de memoria.\nMostrar — revela la respuesta y evalúate.\nCuestionario — elige la respuesta correcta entre 4 opciones (mín. 4 tarjetas).\n\nLos preajustes (Estudiante, Casual, Viajero, Intensivo) lo configuran todo con un toque.")
    }

    var infoSRSTitle: String         { t("What is SRS?", "Co je SRS?", "¿Qué es SRS?") }
    var infoSRSBody: String          {
        t("SRS (Spaced Repetition System) schedules each card for review at the optimal moment — right before you would forget it. Cards you know well come back less often; cards you struggle with come back sooner. This is the most efficient way to move words into long-term memory. Enable it in Settings.",
          "SRS (systém opakování s rozestupy) plánuje každou kartu k zopakování v optimální okamžik — těsně předtím, než byste ji zapomněli. Karty, které umíte, se vracejí méně často; karty, se kterými bojujete, dříve. Je to nejefektivnější způsob, jak dostat slovíčka do dlouhodobé paměti. Zapnete ji v Nastavení.",
          "SRS (repetición espaciada) programa cada tarjeta para repasarla en el momento óptimo — justo antes de olvidarla. Las que dominas vuelven menos; las difíciles, antes. Es la forma más eficiente de llevar palabras a la memoria a largo plazo. Actívalo en Ajustes.")
    }

    var infoOurSRSTitle: String      { t("Our smart SRS", "Náš chytrý SRS", "Nuestro SRS inteligente") }
    var infoOurSRSBody: String       {
        t("Unlike other apps, you never have to rate yourself ('easy/hard'). Mnemo Study measures how quickly and accurately you answer — in the background — and figures out how well you know each card on its own. During your first 5 sessions it watches your pace and calibrates to YOU personally. A fast answer means 'easy' (longer interval); a slow or wrong one means 'review soon'. Word length is taken into account so longer words get more time.",
          "Na rozdíl od jiných aplikací se nikdy nemusíte sami hodnotit („snadné/těžké“). Mnemo Study na pozadí měří, jak rychle a správně odpovídáte, a samo pozná, jak dobře každou kartu umíte. Během prvních 5 sezení sleduje vaše tempo a kalibruje se přímo VÁM. Rychlá odpověď znamená „snadné“ (delší interval); pomalá nebo špatná znamená „brzy zopakovat“. Zohledňuje se i délka slova — delší slova dostanou víc času.",
          "A diferencia de otras apps, nunca tienes que evaluarte ('fácil/difícil'). Mnemo Study mide en segundo plano qué tan rápido y bien respondes, y deduce cuánto sabes cada tarjeta. Durante tus primeras 5 sesiones observa tu ritmo y se calibra a TI. Una respuesta rápida es 'fácil' (intervalo más largo); una lenta o incorrecta significa 'repasar pronto'. Se considera la longitud de la palabra.")
    }

    var infoImportTitle: String      { t("Adding & importing decks", "Přidávání a import knihoven", "Añadir e importar mazos") }
    var infoImportBody: String       {
        t("Create a deck with the + button and type or paste your cards. Or import a .txt file from Files, iCloud, or another app.\n\nFormat — one pair per line:\n  word - translation\n\nLines starting with # are ignored (use them as notes/headers). Empty lines are skipped.",
          "Vytvořte knihovnu tlačítkem + a napište nebo vložte karty. Nebo importujte soubor .txt ze Souborů, iCloudu či jiné aplikace.\n\nFormát — jeden pár na řádek:\n  slovo - překlad\n\nŘádky začínající # se ignorují (použijte je jako poznámky/nadpisy). Prázdné řádky se přeskakují.",
          "Crea un mazo con el botón + y escribe o pega tus tarjetas. O importa un archivo .txt desde Archivos, iCloud u otra app.\n\nFormato — un par por línea:\n  palabra - traducción\n\nLas líneas que empiezan por # se ignoran (úsalas como notas). Las líneas vacías se omiten.")
    }

    var infoEditTitle: String        { t("Editing decks", "Úprava knihoven", "Editar mazos") }
    var infoEditBody: String         {
        t("Long-press a deck for options: Rename, Edit cards (change individual cards one by one), Move to folder, Share, or Delete. Long-press a folder to rename or delete it. Folders are one level deep — move decks in and out freely.",
          "Podržte prst na knihovně pro možnosti: Přejmenovat, Upravit kartičky (měňte jednotlivé karty), Přesunout do složky, Sdílet nebo Smazat. Podržením složky ji přejmenujete či smažete. Složky jsou jednoúrovňové — knihovny můžete volně přesouvat dovnitř i ven.",
          "Mantén pulsado un mazo para ver opciones: Renombrar, Editar tarjetas (cambiar tarjetas una a una), Mover a carpeta, Compartir o Eliminar. Mantén pulsada una carpeta para renombrarla o eliminarla. Las carpetas son de un nivel — mueve mazos dentro y fuera libremente.")
    }

    var infoAnswersTitle: String     { t("How answers are checked", "Jak se kontrolují odpovědi", "Cómo se revisan las respuestas") }
    var infoAnswersBody: String      {
        t("Answers are case-insensitive: 'Hello', 'hello' and 'HELLO' all count.\n\nMultiple correct answers — separate them with a slash:\n  hello - ahoj / čau\nNow either 'ahoj' OR 'čau' is accepted.\n\nLeading/trailing spaces are ignored. You must type one full alternative exactly (no partial matches). Missing accents are forgiven unless you turn that off in Settings — the correct spelling is always shown.",
          "Na velikosti písmen nezáleží: „Ahoj“, „ahoj“ i „AHOJ“ se počítají.\n\nVíce správných odpovědí — oddělte je lomítkem:\n  hello - ahoj / čau\nUznají se „ahoj“ NEBO „čau“.\n\nMezery na začátku a konci se ignorují. Musíte napsat přesně jednu celou variantu (ne částečnou shodu). Chybějící diakritika se toleruje, pokud to nevypnete v Nastavení — správný tvar se vždy ukáže.",
          "No distingue mayúsculas: 'Hola', 'hola' y 'HOLA' valen.\n\nVarias respuestas correctas — sepáralas con una barra:\n  hello - hola / buenas\nSe acepta 'hola' O 'buenas'.\n\nLos espacios al inicio/final se ignoran. Debes escribir una alternativa completa exacta (sin coincidencias parciales). Las tildes que faltan se perdonan salvo que lo desactives en Ajustes; siempre verás la forma correcta.")
    }

    // MARK: - Greeting helper
    var currentGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12:  return splashGreetingMorning
        case 12..<18: return splashGreetingDay
        default:      return splashGreetingEvening
        }
    }

    // MARK: - Private helper
    private func t(_ en: String, _ cs: String, _ es: String) -> String {
        switch self {
        case .en: return en
        case .cs: return cs
        case .es: return es
        }
    }
}
