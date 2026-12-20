import Foundation

// Central localization — add keys here, extend per language below.
extension AppLanguage {

    // MARK: - Tabs
    var tabLibrary: String     { t("Library", "Knihovny", "Biblioteca", "Bibliothek", "Biblioteka") }
    var tabStats: String       { t("Statistics", "Statistiky", "Estadísticas", "Statistik", "Statystyki") }
    var tabSettings: String    { t("Settings", "Nastavení", "Ajustes", "Einstellungen", "Ustawienia") }

    // MARK: - Splash
    var splashGreetingMorning: String  { t("Good morning", "Dobré ráno", "Buenos días", "Guten Morgen", "Dzień dobry") }
    var splashGreetingDay: String      { t("Good afternoon", "Dobrý den", "Buenas tardes", "Guten Tag", "Dzień dobry") }
    var splashGreetingEvening: String  { t("Good evening", "Dobrý večer", "Buenas noches", "Guten Abend", "Dobry wieczór") }
    var splashLastStudied: String      { t("Last studied", "Naposledy", "Último estudio", "Zuletzt gelernt", "Ostatnio") }
    var splashTapToContinue: String    { t("Tap to continue", "Klepnutím pokračujte", "Toca para continuar", "Tippen zum Fortfahren", "Dotknij, aby kontynuować") }

    // MARK: - Library
    var libraryEmpty: String      { t("No decks yet", "Žádné knihovny", "Sin mazos", "Noch keine Stapel", "Brak zestawów") }
    var libraryAdd: String        { t("Add deck", "Přidat knihovnu", "Añadir mazo", "Stapel hinzufügen", "Dodaj zestaw") }
    var libraryNewFolder: String  { t("New folder", "Nová složka", "Nueva carpeta", "Neuer Ordner", "Nowy folder") }
    var libraryImport: String     { t("Import from file", "Importovat soubor", "Importar archivo", "Aus Datei importieren", "Importuj z pliku") }
    var librarySearch: String     { t("Search", "Hledat", "Buscar", "Suchen", "Szukaj") }
    var libraryCards: String      { t("cards", "karet", "tarjetas", "Karten", "kart") }
    var libraryTemporary: String  { t("Wrong answers", "Špatné odpovědi", "Respuestas erróneas", "Falsche Antworten", "Błędne odpowiedzi") }
    var libraryDelete: String     { t("Delete", "Smazat", "Eliminar", "Löschen", "Usuń") }
    var libraryRename: String     { t("Rename", "Přejmenovat", "Renombrar", "Umbenennen", "Zmień nazwę") }
    var libraryEditCards: String  { t("Edit cards", "Upravit kartičky", "Editar tarjetas", "Karten bearbeiten", "Edytuj karty") }
    var libraryMoveToFolder: String { t("Move to folder", "Přesunout do složky", "Mover a carpeta", "In Ordner verschieben", "Przenieś do folderu") }
    var libraryShare: String      { t("Share", "Sdílet", "Compartir", "Teilen", "Udostępnij") }
    var libraryStudy: String      { t("Study", "Studovat", "Estudiar", "Lernen", "Ucz się") }
    var librarySRSDue: String     { t("due today", "dnes ke zkoušení", "para hoy", "heute fällig", "na dziś") }
    var reviewDue: String         { t("Review due", "Procvičit splatné", "Repasar pendientes", "Fällige wiederholen", "Powtórz zaległe") }
    var reviewDeckName: String    { t("Daily review", "Denní opakování", "Repaso diario", "Tägliche Wiederholung", "Codzienna powtórka") }
    var reviewCardsDue: String    { t("cards due for review", "karet ke zopakování", "tarjetas para repasar", "Karten zur Wiederholung", "kart do powtórki") }
    var emptyDeckTitle: String    { t("No cards yet", "Zatím žádné kartičky", "Sin tarjetas", "Noch keine Karten", "Brak kart") }
    var emptyDeckMsg: String      {
        t("This deck has no cards. Add or import some first.",
          "Tato knihovna nemá žádné kartičky. Nejprve nějaké přidejte nebo naimportujte.",
          "Este mazo no tiene tarjetas. Añade o importa algunas primero.",
          "Dieser Stapel hat keine Karten. Füge zuerst welche hinzu oder importiere sie.",
          "Ten zestaw nie ma kart. Najpierw je dodaj lub zaimportuj.")
    }
    var deleteDeckConfirm: String {
        t("Delete this deck? This can't be undone.",
          "Smazat tuto knihovnu? Tuto akci nelze vrátit.",
          "¿Eliminar este mazo? No se puede deshacer.",
          "Diesen Stapel löschen? Das kann nicht rückgängig gemacht werden.",
          "Usunąć ten zestaw? Tej operacji nie można cofnąć.")
    }
    var deleteFolderConfirm: String {
        t("Delete this folder? You can keep its decks or delete them too.",
          "Smazat tuto složku? Knihovny v ní můžete ponechat, nebo smazat s ní.",
          "¿Eliminar esta carpeta? Puedes conservar sus mazos o eliminarlos también.",
          "Diesen Ordner löschen? Du kannst seine Stapel behalten oder mitlöschen.",
          "Usunąć ten folder? Możesz zachować jego zestawy albo usunąć je razem z nim.")
    }

    // MARK: - Deck editor
    var editorNewDeck: String     { t("New deck", "Nová knihovna", "Nuevo mazo", "Neuer Stapel", "Nowy zestaw") }
    var editorEditDeck: String    { t("Edit deck", "Upravit knihovnu", "Editar mazo", "Stapel bearbeiten", "Edytuj zestaw") }
    var editorDeckName: String    { t("Deck name", "Název knihovny", "Nombre del mazo", "Name des Stapels", "Nazwa zestawu") }
    var editorAddCard: String     { t("Add card", "Přidat kartu", "Añadir tarjeta", "Karte hinzufügen", "Dodaj kartę") }
    var editorFront: String       { t("Front", "Přední strana", "Anverso", "Vorderseite", "Przód") }
    var editorBack: String        { t("Back", "Zadní strana", "Reverso", "Rückseite", "Tył") }
    var editorFormatHint: String  {
        t("Format: word - translation / alternative",
          "Formát: slovo - překlad / alternativa",
          "Formato: palabra - traducción / alternativa",
          "Format: Wort - Übersetzung / Alternative",
          "Format: słowo - tłumaczenie / wariant")
    }
    var editorFormatHintTitle: String { t("Format guide", "Formát", "Formato", "Formatanleitung", "Instrukcja formatu") }
    var editorFormatHintBody: String  {
        t("One pair per line:  front - back\nAlternatives: front - answer1 / answer2\nSkip a line or use # for comments\n\nExamples:\nhello - ahoj / čau\nrun - běžet / utíkat",
            "Jeden pár na řádek:  přední - zadní\nAlternativy: přední - odpověď1 / odpověď2\nPrázdný řádek nebo # = komentář\n\nPříklady:\nhello - ahoj / čau\nrun - běžet / utíkat",
            "Un par por línea:  frente - reverso\nAlternativas: frente - resp1 / resp2\nLínea vacía o # = comentario\n\nEjemplos:\nhello - hola / buenas\nrun - correr / huir",
            "Ein Paar pro Zeile:  vorne - hinten\nAlternativen: vorne - Antwort1 / Antwort2\nLeere Zeilen oder # für Kommentare\n\nBeispiele:\nhello - hallo / servus\nrun - laufen / rennen",
            "Jedna para w wierszu:  przód - tył\nWarianty: przód - odpowiedź1 / odpowiedź2\nPusty wiersz lub # na komentarz\n\nPrzykłady:\nhello - cześć / siema\nrun - biegać / uciekać")
    }
    var editorCardsText: String   { t("Cards (one per line)", "Kartičky (jeden pár na řádek)", "Tarjetas (un par por línea)", "Karten (eine pro Zeile)", "Karty (jedna w wierszu)") }
    var editorCardCount: String   { t("cards", "karet", "tarjetas", "Karten", "kart") }
    var editorSave: String        { t("Save", "Uložit", "Guardar", "Speichern", "Zapisz") }
    var editorCancel: String      { t("Cancel", "Zrušit", "Cancelar", "Abbrechen", "Anuluj") }
    var editorPaste: String       { t("Paste text", "Vložit text", "Pegar texto", "Text einfügen", "Wklej tekst") }
    var editorPasteHint: String   {
        t("Paste your pairs (one per line):\nword - translation / alternative",
          "Vložte páry (jeden na řádek):\nslovo - překlad / alternativa",
          "Pega tus pares (uno por línea):\npalabra - traducción / alternativa",
          "Füge deine Paare ein (eines pro Zeile):\nWort - Übersetzung / Alternative",
          "Wklej swoje pary (jedna w wierszu):\nsłowo - tłumaczenie / wariant")
    }

    // MARK: - Import
    var importTitle: String       { t("Import", "Import", "Importar", "Importieren", "Importuj") }
    var importSupported: String   {
        t("Supported: .txt, .csv, Quizlet and Anki text export",
          "Podporováno: .txt, .csv, textový export z Quizletu a Anki",
          "Compatibles: .txt, .csv, exportación de texto de Quizlet y Anki",
          "Unterstützt: .txt, .csv, Quizlet- und Anki-Textexport",
          "Obsługiwane: .txt, .csv, eksport tekstowy z Quizlet i Anki")
    }
    var importChooseFile: String  { t("Choose files or a folder", "Vybrat soubory nebo složku", "Elegir archivos o una carpeta", "Dateien oder Ordner wählen", "Wybierz pliki lub folder") }
    var importError: String       { t("Import failed", "Chyba importu", "Error al importar", "Import fehlgeschlagen", "Import nie powiódł się") }

    // MARK: - Study settings
    var settingsStudyTitle: String   { t("Study settings", "Nastavení studia", "Configuración", "Lerneinstellungen", "Ustawienia nauki") }
    var settingsDirection: String    { t("Direction", "Směr", "Dirección", "Richtung", "Kierunek") }
    var settingsFrontToBack: String  { t("Front → Back", "Přední → Zadní", "Frente → Atrás", "Vorne → Hinten", "Przód → Tył") }
    var settingsBackToFront: String  { t("Back → Front", "Zadní → Přední", "Atrás → Frente", "Hinten → Vorne", "Tył → Przód") }
    var settingsRandom: String       { t("Random", "Náhodně", "Aleatorio", "Zufällig", "Losowo") }
    var settingsSectionSize: String  { t("Section size", "Velikost sekce", "Tamaño de sección", "Abschnittsgröße", "Wielkość partii") }
    var settingsRequired: String     { t("Required correct", "Počet správných", "Correctas requeridas", "Nötige richtige Antworten", "Wymagane poprawne") }
    var settingsMode: String         { t("Study mode", "Způsob zkoušení", "Modo de estudio", "Lernmodus", "Tryb nauki") }
    var settingsModeTyping: String   { t("Typing", "Psaní", "Escribir", "Tippen", "Pisanie") }
    var settingsModeShow: String     { t("Show", "Zobrazení", "Mostrar", "Zeigen", "Pokaż") }
    var settingsModeQuiz: String     { t("Quiz", "Kvíz", "Cuestionario", "Quiz", "Quiz") }
    var settingsOrder: String        { t("Card order", "Pořadí karet", "Orden de tarjetas", "Kartenreihenfolge", "Kolejność kart") }
    var settingsOrderAsc: String     { t("Ascending", "Vzestupně", "Ascendente", "Aufsteigend", "Rosnąco") }
    var settingsOrderDesc: String    { t("Descending", "Sestupně", "Descendente", "Absteigend", "Malejąco") }
    var settingsStart: String        { t("Start", "Začít", "Iniciar", "Start", "Start") }

    // MARK: - Study view
    var studyCardOf: String          { t("of", "z", "de", "von", "z") }
    var studyTypeAnswer: String      { t("Type the answer", "Napište odpověď", "Escribe la respuesta", "Antwort eingeben", "Wpisz odpowiedź") }
    var studyCheck: String           { t("Check", "Zkontrolovat", "Comprobar", "Prüfen", "Sprawdź") }
    var studyKnow: String            { t("I know it", "Znám", "Lo sé", "Weiß ich", "Znam") }
    var studyDontKnow: String        { t("Don't know", "Neznám", "No lo sé", "Weiß ich nicht", "Nie znam") }
    var studyCorrect: String         { t("Correct!", "Správně!", "¡Correcto!", "Richtig!", "Dobrze!") }
    var studyWrong: String           { t("Wrong", "Špatně", "Incorrecto", "Falsch", "Źle") }
    var studyCorrectAnswer: String   { t("Correct answer:", "Správná odpověď:", "Respuesta correcta:", "Richtige Antwort:", "Poprawna odpowiedź:") }
    var studyYourAnswer: String      { t("Your answer:", "Tvoje odpověď:", "Tu respuesta:", "Deine Antwort:", "Twoja odpowiedź:") }
    var statsMemoryTitle: String     { t("Memory", "Paměť", "Memoria", "Gedächtnis", "Pamięć") }
    func statsRetention(reviews: Int) -> String {
        t("of \(reviews) due reviews recalled (30 days)", "z \(reviews) opakování v termínu jste si pamatovali (30 dní)", "de \(reviews) repasos a tiempo recordados (30 días)", "von \(reviews) fälligen Wiederholungen gewusst (30 Tage)", "z \(reviews) powtórek w terminie zapamiętanych (30 dni)")
    }
    var statsRetentionEmpty: String  {
        t("Appears once SRS cards come due.", "Ukáže se, až SRS karty přijdou na řadu.", "Aparece cuando toquen repasos SRS.", "Erscheint, sobald SRS-Karten fällig werden.", "Pojawi się, gdy karty SRS będą do powtórki.")
    }
    var statsByInterval: String      { t("By gap since last review", "Podle odstupu od minula", "Según el tiempo desde el último repaso", "Nach Abstand seit der letzten Wiederholung", "Wg odstępu od ostatniej powtórki") }
    var statsDaysShort: String       { t("d", "d", "d", "T", "d") }
    var statsTopMissed: String       { t("Most missed", "Nejčastější chyby", "Más fallados", "Häufigste Fehler", "Najczęstsze błędy") }
    func statsAnswersLogged(_ n: Int) -> String {
        t("\(n) answers in history (this device)", "\(n) odpovědí v historii (toto zařízení)", "\(n) respuestas en el historial (este dispositivo)", "\(n) Antworten im Verlauf (dieses Gerät)", "\(n) odpowiedzi w historii (to urządzenie)")
    }
    func reminderDue(_ n: Int) -> String {
        let cs = n == 1 ? "1 kartička" : (n < 5 ? "\(n) kartičky" : "\(n) kartiček")
        let en = n == 1 ? "1 card" : "\(n) cards"
        let es = n == 1 ? "1 tarjeta" : "\(n) tarjetas"
        let de = n == 1 ? "1 Karte" : "\(n) Karten"
        let pl = n == 1 ? "1 karta" : ((2...4).contains(n % 10) && !(12...14).contains(n % 100) ? "\(n) karty" : "\(n) kart")
        return t("\(en) waiting for review today 🧠",
                 "Dnes na vás čeká \(cs) k opakování 🧠",
                 "Hoy te esperan \(es) para repasar 🧠",
                 "Heute warten \(de) auf dich 🧠",
                 "Dziś czeka na Ciebie \(pl) do powtórki 🧠")
    }
    var importMultiHint: String      {
        t("You can pick several files at once, or a whole folder — each file becomes a deck, the folder becomes a folder.",
          "Můžete vybrat víc souborů najednou nebo celou složku — z každého souboru vznikne knihovna, ze složky složka.",
          "Puedes elegir varios archivos a la vez o una carpeta entera: cada archivo será un mazo y la carpeta, una carpeta.",
          "Du kannst mehrere Dateien auf einmal oder einen ganzen Ordner wählen — jede Datei wird ein Stapel, der Ordner ein Ordner.",
          "Możesz wybrać kilka plików naraz albo cały folder — każdy plik stanie się zestawem, a folder folderem.")
    }
    func importReport(decks: Int, cards: Int) -> String {
        t("Imported \(decks) deck(s), \(cards) cards.", "Naimportováno: \(decks) knihoven, \(cards) karet.", "Importados \(decks) mazo(s), \(cards) tarjetas.", "\(decks) Stapel mit \(cards) Karten importiert.", "Zaimportowano zestawów: \(decks), kart: \(cards).")
    }
    func importFailed(_ names: [String]) -> String {
        let list = names.prefix(5).joined(separator: ", ") + (names.count > 5 ? " …" : "")
        return t("Couldn't read: \(list)", "Nepodařilo se načíst: \(list)", "No se pudo leer: \(list)", "Nicht lesbar: \(list)", "Nie udało się odczytać: \(list)")
    }
    func importLimit(_ n: Int) -> String {
        t("\(n) file(s) skipped — the free version has no more deck slots.", "\(n) souborů přeskočeno — bezplatná verze už nemá místo na další knihovny.", "\(n) archivo(s) omitidos: la versión gratuita no admite más mazos.", "\(n) Datei(en) übersprungen — die Gratisversion hat keinen Platz für weitere Stapel.", "Pominięto plików: \(n) — wersja darmowa nie ma miejsca na kolejne zestawy.")
    }
    var importNothing: String        {
        t("No readable files found.", "Nenašel jsem žádné čitelné soubory.", "No se encontraron archivos legibles.", "Keine lesbaren Dateien gefunden.", "Nie znaleziono czytelnych plików.")
    }
    var photoMenu: String            { t("Cards from a photo", "Karty z fotky", "Tarjetas desde una foto", "Karten aus einem Foto", "Karty ze zdjęcia") }
    var photoTitle: String           { t("Cards from a photo", "Karty z fotky", "Tarjetas desde una foto", "Karten aus einem Foto", "Karty ze zdjęcia") }
    var photoIntro: String           {
        t("Take a photo of a vocabulary list (a textbook page, notes) or pick photos. The phone reads the text and pairs the words — you check them before saving. Works best with two clear columns or lines like “house - dům”.",
          "Vyfoťte seznam slovíček (stránku učebnice, zápisky) nebo vyberte fotky. Telefon přečte text a spáruje slova — před uložením je zkontrolujete. Nejlépe funguje se dvěma jasnými sloupci nebo řádky typu „house - dům“.",
          "Haz una foto de una lista de vocabulario (una página del libro, apuntes) o elige fotos. El teléfono lee el texto y empareja las palabras; las revisas antes de guardar. Funciona mejor con dos columnas claras o líneas como “house - casa”.",
          "Fotografiere eine Vokabelliste (Lehrbuchseite, Notizen) oder wähle Fotos. Das Handy liest den Text und bildet Paare — du prüfst sie vor dem Speichern. Am besten mit zwei klaren Spalten oder Zeilen wie „house - Haus“.",
          "Zrób zdjęcie listy słówek (strony podręcznika, notatek) albo wybierz zdjęcia. Telefon odczyta tekst i połączy słowa w pary — sprawdzisz je przed zapisaniem. Najlepiej działa z dwiema wyraźnymi kolumnami lub wierszami typu „house - dom“.")
    }
    var photoCamera: String          { t("Take a photo", "Vyfotit", "Hacer una foto", "Foto aufnehmen", "Zrób zdjęcie") }
    var photoPick: String            { t("Choose photos", "Vybrat fotky", "Elegir fotos", "Fotos auswählen", "Wybierz zdjęcia") }
    var photoAddMore: String         { t("Add more photos", "Přidat další fotky", "Añadir más fotos", "Weitere Fotos hinzufügen", "Dodaj więcej zdjęć") }
    var photoWorking: String         { t("Reading the text…", "Čtu text…", "Leyendo el texto…", "Text wird gelesen…", "Odczytuję tekst…") }
    var photoSwap: String            { t("Swap sides", "Prohodit strany", "Intercambiar lados", "Seiten tauschen", "Zamień strony") }
    var photoUnpaired: String        { t("Lines without a pair — tap to add", "Řádky bez páru — klepnutím přidáte", "Líneas sin pareja: toca para añadir", "Zeilen ohne Paar — tippen zum Hinzufügen", "Wiersze bez pary — dotknij, aby dodać") }
    var photoNone: String            {
        t("No word pairs found. Try a sharper photo, straight from above, or add lines from below.",
          "Nenašel jsem žádné dvojice. Zkuste ostřejší fotku přímo shora, nebo přidejte řádky níže.",
          "No se encontraron parejas. Prueba con una foto más nítida, tomada desde arriba, o añade líneas de abajo.",
          "Keine Wortpaare gefunden. Versuch ein schärferes Foto direkt von oben oder füge Zeilen von unten hinzu.",
          "Nie znaleziono par. Spróbuj ostrzejszego zdjęcia zrobionego z góry albo dodaj wiersze poniżej.")
    }
    var photoDefaultName: String     { t("From photo", "Z fotky", "Desde foto", "Aus Foto", "Ze zdjęcia") }
    var editorNote: String           {
        t("Example sentence (optional)", "Příkladová věta (nepovinné)", "Frase de ejemplo (opcional)",
          "Beispielsatz (optional)", "Przykładowe zdanie (opcjonalnie)")
    }
    var mistakesFolderName: String   { t("Mistakes", "Chybná slovíčka", "Errores", "Fehler", "Błędy") }
    func mistakesDeckName(_ n: Int) -> String { t("Mistakes \(n)", "Chyby \(n)", "Errores \(n)", "Fehler \(n)", "Błędy \(n)") }
    var studyTypo: String            { t("Almost!", "Skoro!", "¡Casi!", "Fast!", "Prawie!") }
    var studyTypoHint: String        {
        t("One letter off — counts as a mistake. You typed:", "Jedno písmeno vedle — počítá se jako chyba. Napsali jste:", "Una letra de diferencia — cuenta como error. Escribiste:", "Ein Buchstabe daneben — zählt als Fehler. Deine Eingabe:", "Jedna litera obok — liczy się jako błąd. Wpisano:")
    }
    var studyAccentSlip: String      { t("Watch the accents", "Pozor na diakritiku", "Ojo con las tildes", "Achte auf die Akzente", "Uważaj na znaki diakrytyczne") }

    // MARK: - SRS daily queue / answer checking settings
    var srsTodayTitle: String        { t("Today (SRS)", "Dnes podle SRS", "Hoy (SRS)", "Heute (SRS)", "Dziś (SRS)") }
    func srsToday(due: Int, new: Int) -> String {
        t("\(due) to review · \(new) new", "\(due) k opakování · \(new) nových", "\(due) para repasar · \(new) nuevas", "\(due) zu wiederholen · \(new) neu", "\(due) do powtórki · \(new) nowych")
    }
    func srsNothingDue(inDays: Int?) -> String {
        guard let d = inDays else {
            return t("All done for today.", "Na dnes hotovo.", "Todo listo por hoy.", "Für heute erledigt.", "Na dziś gotowe.")
        }
        let cs = d == 1 ? "zítra" : (d < 5 ? "za \(d) dny" : "za \(d) dní")
        let en = d == 1 ? "tomorrow" : "in \(d) days"
        let es = d == 1 ? "mañana" : "en \(d) días"
        let de = d == 1 ? "morgen" : "in \(d) Tagen"
        let pl = d == 1 ? "jutro" : "za \(d) dni"
        return t("All done for today. Next review \(en).", "Na dnes hotovo. Další opakování \(cs).", "Todo listo por hoy. Próximo repaso \(es).", "Für heute erledigt. Nächste Wiederholung \(de).", "Na dziś gotowe. Następna powtórka \(pl).")
    }
    var srsPracticeAll: String       { t("Practise the whole deck", "Procvičit celý balíček", "Practicar todo el mazo", "Ganzen Stapel üben", "Ćwicz cały zestaw") }
    var srsPracticeAllHint: String   {
        t("Cards that aren't due keep their schedule — unless you get them wrong.",
          "Karty, které ještě nejsou na řadě, si plán ponechají — pokud je nezodpovíte špatně.",
          "Las tarjetas que no tocan mantienen su plan, salvo que falles.",
          "Karten, die nicht fällig sind, behalten ihren Plan — außer du antwortest falsch.",
          "Karty, które nie są do powtórki, zachowują swój plan — chyba że odpowiesz źle.")
    }
    var settingsNewPerDay: String    { t("New cards per day", "Nových karet denně", "Tarjetas nuevas al día", "Neue Karten pro Tag", "Nowe karty dziennie") }
    var settingsNewPerDayHint: String {
        t("Per deck. Fewer new cards = fewer reviews piling up later.",
          "Na balíček. Méně nových karet = méně opakování, která se později nahromadí.",
          "Por mazo. Menos nuevas = menos repasos acumulados después.",
          "Pro Stapel. Weniger neue Karten = später weniger angesammelte Wiederholungen.",
          "Na zestaw. Mniej nowych kart = mniej zaległych powtórek później.")
    }
    var settingsAccents: String      { t("Forgive missing accents", "Tolerovat diakritiku", "Perdonar tildes", "Fehlende Akzente verzeihen", "Wybaczaj brak znaków diakrytycznych") }
    var settingsAccentsDesc: String  {
        t("“kvetinac” counts for “květináč”. You'll still see the correct spelling.",
          "„kvetinac“ se uzná za „květináč“. Správný tvar se vždy ukáže.",
          "“cafe” cuenta como “café”. Siempre verás la forma correcta.",
          "„schon“ zählt für „schön“. Die richtige Schreibweise wird trotzdem angezeigt.",
          "„zolw“ liczy się jako „żółw“. Poprawna pisownia i tak zostanie pokazana.")
    }
    var studyFinish: String          { t("Finish", "Dokončit", "Finalizar", "Beenden", "Zakończ") }
    var studyReveal: String          { t("Reveal answer", "Odkrýt odpověď", "Revelar respuesta", "Antwort zeigen", "Pokaż odpowiedź") }

    // MARK: - Results
    var resultsTitle: String         { t("Session results", "Výsledky sezení", "Resultados", "Ergebnis der Lerneinheit", "Wyniki sesji") }
    var resultsAccuracy: String      { t("Accuracy", "Úspěšnost", "Precisión", "Genauigkeit", "Skuteczność") }
    var resultsAnswered: String      { t("Answered", "Zodpovězeno", "Respondidas", "Beantwortet", "Odpowiedzi") }
    var resultsTime: String          { t("Time", "Čas", "Tiempo", "Zeit", "Czas") }
    var resultsDone: String          { t("Done", "Hotovo", "Listo", "Fertig", "Gotowe") }
    var resultsStudyAgain: String    { t("Study again", "Znovu studovat", "Estudiar de nuevo", "Nochmal lernen", "Ucz się jeszcze raz") }
    var resultsWrongCreated: String  {
        t("Wrong words were saved to the \"Mistakes\" folder.",
          "Chybná slovíčka se uložila do složky \"Chybná slovíčka\".",
          "Las palabras falladas se guardaron en la carpeta \"Errores\".",
          "Falsche Wörter wurden im Ordner \"Fehler\" gespeichert.",
          "Błędne słówka zapisano w folderze \"Błędy\".")
    }

    // MARK: - Statistics
    var statsStreak: String          { t("Day streak", "Série dní", "Racha", "Tage in Folge", "Dni z rzędu") }
    var statsAccuracy: String        { t("Accuracy", "Úspěšnost", "Precisión", "Genauigkeit", "Skuteczność") }
    var statsSessions: String        { t("Sessions", "Sezení", "Sesiones", "Einheiten", "Sesje") }
    var statsAllDecks: String        { t("All decks", "Všechny knihovny", "Todos los mazos", "Alle Stapel", "Wszystkie zestawy") }
    var statsSessionHistory: String  { t("Session history", "Historie sezení", "Historial", "Verlauf", "Historia sesji") }
    var statsToday: String           { t("Today", "Dnes", "Hoy", "Heute", "Dziś") }
    var statsNoData: String          { t("No study sessions yet.", "Zatím žádná sezení.", "Sin sesiones aún.", "Noch keine Lerneinheiten.", "Brak sesji nauki.") }

    // MARK: - Settings
    var settingsDailyGoal: String    { t("Daily goal", "Denní cíl", "Meta diaria", "Tagesziel", "Cel dzienny") }
    var settingsMinutes: String      { t("min", "min", "min", "Min", "min") }
    var settingsNotifications: String{ t("Reminders", "Připomínky", "Recordatorios", "Erinnerungen", "Przypomnienia") }
    var settingsAddReminder: String  { t("Add reminder", "Přidat připomínku", "Añadir recordatorio", "Erinnerung hinzufügen", "Dodaj przypomnienie") }
    var settingsSnooze: String       { t("Pause reminders for 10 min", "Pozastavit připomínky na 10 min", "Pausar recordatorios 10 min", "Erinnerungen 10 Min pausieren", "Wstrzymaj przypomnienia na 10 min") }
    var settingsSnoozed: String      { t("Reminders paused for 10 minutes", "Připomínky pozastaveny na 10 minut", "Recordatorios pausados 10 minutos", "Erinnerungen für 10 Minuten pausiert", "Przypomnienia wstrzymane na 10 minut") }
    var settingsLanguage: String     { t("Language", "Jazyk", "Idioma", "Sprache", "Język") }
    var settingsSRS: String          { t("Spaced Repetition (SRS)", "Opakování se rozestupy (SRS)", "Repetición espaciada (SRS)", "Verteilte Wiederholung (SRS)", "Powtórki rozłożone w czasie (SRS)") }
    var settingsSRSDesc: String      {
        t("SRS schedules each card for review at the optimal time — right before you forget it. Cards answered correctly appear less often; wrong answers sooner.",
          "SRS naplánuje každou kartu k zopakování ve správný čas — těsně před tím, než zapomenete. Správné odpovědi se zobrazují méně, špatné dříve.",
          "SRS programa cada tarjeta para revisarla en el momento óptimo. Las respuestas correctas aparecen menos; las incorrectas, antes.",
          "SRS plant jede Karte zum idealen Zeitpunkt — kurz bevor du sie vergisst. Richtig beantwortete Karten kommen seltener, falsche früher.",
          "SRS planuje każdą kartę na najlepszy moment — tuż zanim ją zapomnisz. Dobrze znane karty wracają rzadziej, błędne szybciej.")
    }
    var settingsVersion: String      { t("Version", "Verze", "Versión", "Version", "Wersja") }
    var settingsFileFormats: String  { t("Supported file formats", "Podporované formáty souborů", "Formatos admitidos", "Unterstützte Dateiformate", "Obsługiwane formaty plików") }
    var settingsFileFormatsDesc: String {
        t("Import .txt files with one pair per line:\nword - translation / alternative\n\nAlso works: CSV and tab-separated files (Excel, Numbers, Google Sheets), Quizlet export, and Anki: File → Export → “Notes in Plain Text”. The first two columns become the card.\n\nLines starting with # are ignored (comments).",
          "Importujte .txt soubory s jedním párem na řádek:\nslovo - překlad / alternativa\n\nFunguje i: CSV a soubory s tabulátory (Excel, Numbers, Google Tabulky), export z Quizletu a Anki: Soubor → Exportovat → „Poznámky jako prostý text“. Karta vznikne z prvních dvou sloupců.\n\nŘádky začínající # jsou ignorovány (komentáře).",
          "Importa archivos .txt con un par por línea:\npalabra - traducción / alternativa\n\nTambién: CSV y archivos con tabuladores (Excel, Numbers, Google Sheets), exportación de Quizlet y Anki: Archivo → Exportar → “Notas en texto plano”. Las dos primeras columnas forman la tarjeta.\n\nLas líneas que empiezan por # se ignoran.",
          "Importiere .txt-Dateien mit einem Paar pro Zeile:\nWort - Übersetzung / Alternative\n\nAuch möglich: CSV- und Tab-Dateien (Excel, Numbers, Google Tabellen), Quizlet-Export und Anki: Datei → Exportieren → „Notizen als reiner Text“. Die ersten zwei Spalten werden zur Karte.\n\nZeilen mit # am Anfang werden ignoriert (Kommentare).",
          "Importuj pliki .txt z jedną parą w wierszu:\nsłowo - tłumaczenie / wariant\n\nDziała też: CSV i pliki z tabulatorami (Excel, Numbers, Arkusze Google), eksport z Quizlet oraz Anki: Plik → Eksportuj → „Notatki jako zwykły tekst“. Karta powstaje z dwóch pierwszych kolumn.\n\nWiersze zaczynające się od # są pomijane (komentarze).")
    }

    // MARK: - Paywall
    var paywallTitle: String         { t("Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro") }
    var paywallSubtitle: String      {
        t("Your free trial has ended. Unlock full access to continue.",
          "Vaše zkušební doba skončila. Odemkněte plný přístup.",
          "Tu período de prueba ha terminado. Desbloquea el acceso completo.",
          "Deine Testphase ist vorbei. Schalte den vollen Zugang frei, um weiterzumachen.",
          "Twój okres próbny się skończył. Odblokuj pełny dostęp, aby kontynuować.")
    }
    var paywallFeature1: String      { t("Unlimited decks & cards", "Neomezené knihovny a karty", "Mazos y tarjetas ilimitados", "Unbegrenzte Stapel & Karten", "Nieograniczone zestawy i karty") }
    var paywallFeature2: String      { t("All study modes", "Všechny způsoby zkoušení", "Todos los modos de estudio", "Alle Lernmodi", "Wszystkie tryby nauki") }
    var paywallFeature3: String      { t("Spaced repetition (SRS)", "Opakování se rozestupy", "Repetición espaciada", "Verteilte Wiederholung (SRS)", "Powtórki rozłożone w czasie (SRS)") }
    var paywallFeature4: String      { t("Statistics & progress", "Statistiky a pokrok", "Estadísticas y progreso", "Statistik & Fortschritt", "Statystyki i postępy") }
    var paywallPurchase: String      { t("Unlock", "Odemknout", "Desbloquear", "Freischalten", "Odblokuj") }
    var paywallRestore: String       { t("Restore purchase", "Obnovit nákup", "Restaurar compra", "Kauf wiederherstellen", "Przywróć zakup") }
    var paywallCancelAnytime: String { t("One-time purchase · yours forever", "Jednorázově · navždy vaše", "Pago único · tuyo para siempre", "Einmalkauf · gehört dir für immer", "Jednorazowy zakup · na zawsze") }
    var paywallFounder: String       { t("🚀 Launch price — going up soon", "🚀 Zaváděcí cena — brzy se zvýší", "🚀 Precio de lanzamiento — subirá pronto", "🚀 Einführungspreis — steigt bald", "🚀 Cena na start — wkrótce wzrośnie") }
    var paywallProActive: String     { t("Pro unlocked — thank you! 🎉", "Pro odemčeno — děkujeme! 🎉", "Pro desbloqueado — ¡gracias! 🎉", "Pro freigeschaltet — danke! 🎉", "Pro odblokowane — dziękujemy! 🎉") }
    var paywallNothingToRestore: String {
        t("No previous purchase found on this Apple ID.",
          "K tomuto Apple ID nebyl nalezen žádný dřívější nákup.",
          "No se encontró ninguna compra previa con este Apple ID.",
          "Kein früherer Kauf mit dieser Apple-ID gefunden.",
          "Nie znaleziono wcześniejszego zakupu dla tego Apple ID.")
    }
    var proRow: String               { t("Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro", "Mnemo Study Pro") }
    var proTrialLeft: String         { t("sessions of full access left", "sezení s plným přístupem", "sesiones de acceso completo", "Einheiten mit vollem Zugang übrig", "sesji z pełnym dostępem zostało") }
    var gateDecksMsg: String         {
        t("The free version includes 1 custom deck. Unlock Pro for unlimited decks, SRS, import and more.",
          "Verze zdarma obsahuje 1 vlastní knihovnu. Odemkněte Pro pro neomezené knihovny, SRS, import a další.",
          "La versión gratuita incluye 1 mazo propio. Desbloquea Pro para mazos ilimitados, SRS, importación y más.",
          "Die Gratisversion enthält 1 eigenen Stapel. Schalte Pro frei für unbegrenzte Stapel, SRS, Import und mehr.",
          "Wersja darmowa obejmuje 1 własny zestaw. Odblokuj Pro: nieograniczone zestawy, SRS, import i więcej.")
    }
    var gateSRSMsg: String           {
        t("Spaced Repetition is a Pro feature. Unlock Pro to let Mnemo schedule your reviews automatically.",
          "Opakování s rozestupy je funkce Pro. Odemkněte Pro a nechte Mnemo plánovat opakování automaticky.",
          "La repetición espaciada es una función Pro. Desbloquea Pro para que Mnemo programe tus repasos.",
          "Verteilte Wiederholung ist eine Pro-Funktion. Schalte Pro frei, damit Mnemo deine Wiederholungen automatisch plant.",
          "Powtórki rozłożone w czasie to funkcja Pro. Odblokuj Pro, a Mnemo sam zaplanuje Twoje powtórki.")
    }

    // MARK: - Folder
    var folderName: String           { t("Folder name", "Název složky", "Nombre de carpeta", "Ordnername", "Nazwa folderu") }
    var folderCreate: String         { t("Create folder", "Vytvořit složku", "Crear carpeta", "Ordner erstellen", "Utwórz folder") }
    var libraryMoveOut: String       { t("Remove from folder", "Vyjmout ze složky", "Quitar de la carpeta", "Aus Ordner entfernen", "Usuń z folderu") }
    var libraryMoveToFolderTitle: String { t("Move to folder", "Přesunout do složky", "Mover a carpeta", "In Ordner verschieben", "Przenieś do folderu") }

    // MARK: - Library (build 47: folders, bulk actions)
    var libraryStartTitle: String    { t("Start your first deck", "Založte první knihovnu", "Crea tu primer mazo", "Erstelle deinen ersten Stapel", "Utwórz pierwszy zestaw") }
    var libraryStartHint: String {
        t("Write your own word pairs or import a .txt file. Folders keep larger collections tidy.",
          "Napište vlastní dvojice slov nebo naimportujte .txt soubor. Složky udrží pořádek i ve větší sbírce.",
          "Escribe tus propios pares de palabras o importa un archivo .txt. Las carpetas mantienen el orden.",
          "Schreib eigene Wortpaare oder importiere eine Datei. Ordner halten größere Sammlungen übersichtlich.",
          "Wpisz własne pary słów albo zaimportuj plik. Foldery porządkują większe kolekcje.")
    }
    var libraryFolders: String       { t("Folders", "Složky", "Carpetas", "Ordner", "Foldery") }
    var libraryDecksSection: String  { t("Decks", "Knihovny", "Mazos", "Stapel", "Zestawy") }
    var libraryUnfiled: String       { t("Not in a folder", "Mimo složky", "Sin carpeta", "Ohne Ordner", "Poza folderem") }
    var libraryEdit: String          { t("Edit", "Upravit", "Editar", "Bearbeiten", "Edytuj") }
    var librarySelect: String        { t("Select", "Vybrat", "Seleccionar", "Auswählen", "Zaznacz") }
    var librarySelectAll: String     { t("Select all", "Vybrat vše", "Todo", "Alle", "Wszystkie") }
    var libraryDeselectAll: String   { t("Deselect", "Zrušit výběr", "Ninguno", "Keine", "Odznacz") }
    var libraryDone: String          { t("Done", "Hotovo", "Listo", "Fertig", "Gotowe") }
    var libraryEditText: String      { t("Edit as text", "Upravit jako text", "Editar como texto", "Als Text bearbeiten", "Edytuj jako tekst") }
    var libraryMoveSelected: String  { t("Move", "Přesunout", "Mover", "Verschieben", "Przenieś") }
    var librarySelectedCount: String { t("selected", "vybráno", "seleccionados", "ausgewählt", "zaznaczono") }
    var bulkDeleteConfirm: String {
        t("Delete the selected items? This can't be undone.",
          "Smazat vybrané položky? Tuto akci nelze vrátit.",
          "¿Eliminar los elementos seleccionados? No se puede deshacer.",
          "Ausgewählte Elemente löschen? Das kann nicht rückgängig gemacht werden.",
          "Usunąć zaznaczone elementy? Tej operacji nie można cofnąć.")
    }
    var folderOpen: String           { t("Open", "Otevřít", "Abrir", "Öffnen", "Otwórz") }
    var folderAddDeck: String        { t("New deck here", "Nová knihovna sem", "Nuevo mazo aquí", "Neuer Stapel hier", "Nowy zestaw tutaj") }
    var folderImportHere: String     { t("Import file here", "Importovat sem", "Importar aquí", "Datei hier importieren", "Importuj plik tutaj") }
    var folderDelete: String         { t("Delete folder", "Smazat složku", "Eliminar carpeta", "Ordner löschen", "Usuń folder") }
    var folderDeleteKeep: String     { t("Delete folder, keep its decks", "Smazat složku, knihovny ponechat", "Eliminar carpeta, conservar mazos", "Ordner löschen, Stapel behalten", "Usuń folder, zachowaj zestawy") }
    var folderDeleteAll: String      { t("Delete folder and its decks", "Smazat složku i s knihovnami", "Eliminar carpeta y sus mazos", "Ordner samt Stapeln löschen", "Usuń folder razem z zestawami") }
    var folderDecksCount: String     { t("decks", "knihoven", "mazos", "Stapel", "zestawów") }
    var folderColor: String          { t("Folder colour", "Barva složky", "Color de carpeta", "Ordnerfarbe", "Kolor folderu") }
    var folderEmptyTitle: String     { t("This folder is empty", "Složka je prázdná", "Carpeta vacía", "Dieser Ordner ist leer", "Ten folder jest pusty") }
    var folderEmptyHint: String {
        t("Create a deck here, import a file, or move decks in from the library (swipe a deck → Move).",
          "Vytvořte tu knihovnu, naimportujte soubor, nebo sem přesuňte knihovny (přejeďte po knihovně → Přesunout).",
          "Crea un mazo aquí, importa un archivo o mueve mazos (desliza un mazo → Mover).",
          "Erstelle hier einen Stapel, importiere eine Datei oder verschiebe Stapel aus der Bibliothek hierher (Stapel wischen → Verschieben).",
          "Utwórz tu zestaw, zaimportuj plik albo przenieś zestawy z biblioteki (przesuń zestaw → Przenieś).")
    }
    var moveSheetTitle: String       { t("Move to…", "Přesunout do…", "Mover a…", "Verschieben nach…", "Przenieś do…") }
    var moveNoFolder: String         { t("No folder", "Bez složky", "Sin carpeta", "Kein Ordner", "Bez folderu") }
    var moveNewFolder: String        { t("New folder…", "Nová složka…", "Nueva carpeta…", "Neuer Ordner…", "Nowy folder…") }
    var homeStreak: String           { t("day streak", "dní v řadě", "días seguidos", "Tage in Folge", "dni z rzędu") }
    var homeTodayMinutes: String     { t("min today", "min dnes", "min hoy", "Min heute", "min dziś") }
    var editorFolder: String         { t("Folder", "Složka", "Carpeta", "Ordner", "Folder") }
    var resultsCorrect: String       { t("Correct", "Správně", "Correctas", "Richtig", "Poprawne") }

    // MARK: - Study setup (build 48)
    var studyHowTitle: String        { t("How you'll learn", "Jak se budete učit", "Cómo aprenderás", "Wie du lernst", "Jak będziesz się uczyć") }
    var studyBatchTitle: String      { t("Words at a time", "Slovíček naráz", "Palabras a la vez", "Wörter gleichzeitig", "Słówek naraz") }
    var studyBatchHint: String {
        t("They take turns. When one is learned, the next word from the deck joins in. Minimum 5.",
          "Střídají se mezi sebou. Když se jedno naučíte, přidá se další z knihovny. Minimum je 5.",
          "Se van turnando. Cuando aprendes una, entra la siguiente del mazo. Mínimo 5.",
          "Sie wechseln sich ab. Sobald eins gelernt ist, kommt das nächste Wort aus dem Stapel dazu. Mindestens 5.",
          "Zmieniają się kolejno. Gdy jedno opanujesz, dochodzi następne z zestawu. Minimum 5.")
    }
    func studyBatchSmallDeck(_ n: Int) -> String {
        t("This deck has only \(n) cards, so all of them are in play.",
          "Knihovna má jen \(n) kartiček, takže se procvičují všechny naráz.",
          "Este mazo solo tiene \(n) tarjetas, así que todas entran a la vez.",
          "Dieser Stapel hat nur \(n) Karten, also sind alle gleichzeitig dabei.",
          "Ten zestaw ma tylko \(n) kart, więc ćwiczysz wszystkie naraz.")
    }
    var studyRepeatTitle: String {
        t("Correct answers before a word moves on",
          "Kolikrát správně, než slovíčko odejde",
          "Aciertos antes de que una palabra salga",
          "Richtige Antworten, bevor ein Wort weiterzieht",
          "Ile poprawnych odpowiedzi, zanim słówko odejdzie")
    }
    var studyRepeatHint: String {
        t("A mistake starts that word's count again from zero.",
          "Chyba vrací počítání toho slovíčka zpět na nulu.",
          "Un error reinicia el contador de esa palabra.",
          "Ein Fehler setzt den Zähler dieses Wortes auf null zurück.",
          "Błąd zeruje licznik tego słówka.")
    }
    func studySummary(batch: Int, required: Int, total: Int) -> String {
        let times: String
        switch self {
        case .cs: times = required == 1 ? "jednou" : "\(required)× za sebou"
        case .es: times = required == 1 ? "una vez" : "\(required) veces seguidas"
        case .en: times = required == 1 ? "once" : "\(required) times in a row"
        case .de: times = required == 1 ? "einmal richtig" : "\(required)× in Folge richtig"
        case .pl: times = required == 1 ? "raz" : "\(required)× z rzędu"
        }
        let csWords: String = {
            if batch == 1 { return "Ve hře je 1 slovíčko" }
            if batch < 5 { return "Ve hře jsou vždy \(batch) slovíčka" }
            return "Ve hře je vždy \(batch) slovíček"
        }()
        return t("\(batch) words are in play and take turns. A word leaves once you answer it \(times); the next one takes its place until you've been through all \(total).",
                 "\(csWords) a střídají se. Slovíčko odejde, až ho zodpovíte správně \(times); jeho místo zaujme další, dokud neprojdete všech \(total).",
                 "Hay \(batch) palabras en juego que se van turnando. Una palabra sale cuando la aciertas \(times); entra la siguiente hasta completar las \(total).",
                 "\(batch) Wörter sind im Spiel und wechseln sich ab. Ein Wort geht, sobald du es \(times) beantwortet hast; das nächste rückt nach, bis du alle \(total) durch hast.",
                 "\(batch) słówek jest w grze i zmieniają się kolejno. Słówko odchodzi, gdy odpowiesz poprawnie \(times); jego miejsce zajmuje następne, aż przejdziesz wszystkie \(total).")
    }
    var sampleFolderName: String     { t("Sample decks", "Ukázkové knihovny", "Mazos de ejemplo", "Beispielstapel", "Przykładowe zestawy") }

    // MARK: - Paywall states
    var paywallLoading: String       { t("Loading price…", "Načítám cenu…", "Cargando precio…", "Preis wird geladen…", "Wczytywanie ceny…") }
    var paywallUnavailable: String {
        t("The App Store isn't responding. Check your connection and try again.",
          "App Store neodpovídá. Zkontrolujte připojení a zkuste to znovu.",
          "La App Store no responde. Revisa tu conexión e inténtalo de nuevo.",
          "Der App Store antwortet nicht. Prüfe deine Verbindung und versuche es erneut.",
          "App Store nie odpowiada. Sprawdź połączenie i spróbuj ponownie.")
    }
    var paywallRetry: String         { t("Try again", "Zkusit znovu", "Reintentar", "Erneut versuchen", "Spróbuj ponownie") }
    var paywallPending: String {
        t("Purchase is waiting for approval. Pro unlocks as soon as it's approved.",
          "Nákup čeká na schválení. Pro se odemkne, jakmile bude schválen.",
          "La compra está pendiente de aprobación. Pro se desbloqueará al aprobarse.",
          "Der Kauf wartet auf Freigabe. Pro wird freigeschaltet, sobald er genehmigt ist.",
          "Zakup czeka na zatwierdzenie. Pro odblokuje się zaraz po akceptacji.")
    }
    var paywallRestoreFailed: String {
        t("Couldn't reach the App Store to restore. Try again when you're online.",
          "Nepodařilo se spojit s App Store. Zkuste obnovit znovu, až budete online.",
          "No se pudo contactar con la App Store. Inténtalo de nuevo con conexión.",
          "Der App Store ist zum Wiederherstellen nicht erreichbar. Versuche es online erneut.",
          "Nie można połączyć się z App Store, aby przywrócić zakup. Spróbuj ponownie online.")
    }
    var paywallTrialIntro: String {
        t("Unlock everything, once and for good.",
          "Odemkněte vše jednou provždy.",
          "Desbloquéalo todo, de una vez.",
          "Alles freischalten, einmal und für immer.",
          "Odblokuj wszystko, raz i na zawsze.")
    }

    // MARK: - Common
    var commonOK: String             { t("OK", "OK", "OK", "OK", "OK") }
    var commonAdd: String            { t("Add", "Přidat", "Añadir", "Hinzufügen", "Dodaj") }
    var commonClose: String          { t("Close", "Zavřít", "Cerrar", "Schließen", "Zamknij") }
    var commonOptional: String       { t("optional", "nepovinné", "opcional", "optional", "opcjonalnie") }

    // MARK: - Library empty / search states
    var libraryEmptyHint: String {
        t("Tap + to add a deck or import a file",
          "Klepnutím na + přidáte knihovnu nebo naimportujete soubor",
          "Toca + para añadir un mazo o importar un archivo",
          "Tippe auf +, um einen Stapel anzulegen oder eine Datei zu importieren",
          "Dotknij +, aby dodać zestaw lub zaimportować plik")
    }
    var librarySearchNoResults: String {
        t("Nothing found", "Nic nenalezeno", "Sin resultados", "Nichts gefunden", "Nic nie znaleziono")
    }
    var librarySearchNoResultsHint: String {
        t("No deck matches that name.",
          "Žádná knihovna tomu názvu neodpovídá.",
          "Ningún mazo coincide con ese nombre.",
          "Kein Stapel mit diesem Namen.",
          "Żaden zestaw nie ma takiej nazwy.")
    }

    // MARK: - Quick-start presets
    var presetQuickStart: String { t("Quick start", "Rychlý start", "Inicio rápido", "Schnellstart", "Szybki start") }
    var presetStudent: String    { t("Student", "Student", "Estudiante", "Schüler", "Uczeń") }
    var presetCasual: String     { t("Casual", "Pohoda", "Relajado", "Locker", "Na luzie") }
    var presetTraveler: String   { t("Traveler", "Cestovatel", "Viajero", "Reisende", "Podróżnik") }
    var presetIntensive: String  { t("Intensive", "Intenzivní", "Intensivo", "Intensiv", "Intensywnie") }
    var settingsQuizNeedsCards: String {
        t("Quiz needs at least 4 cards",
          "Kvíz potřebuje aspoň 4 kartičky",
          "El cuestionario necesita al menos 4 tarjetas",
          "Das Quiz braucht mindestens 4 Karten",
          "Quiz wymaga co najmniej 4 kart")
    }

    // MARK: - Statistics
    var statsLast7Days: String { t("Last 7 days", "Posledních 7 dní", "Últimos 7 días", "Letzte 7 Tage", "Ostatnie 7 dni") }

    // MARK: - Tabs (info + feedback)
    var tabInfo: String              { t("Info", "Info", "Info", "Info", "Info") }
    var tabFeedback: String          { t("Feedback", "Zpětná vazba", "Opiniones", "Feedback", "Opinia") }

    // MARK: - Feedback
    var feedbackTitle: String        { t("Feedback", "Zpětná vazba", "Opiniones", "Feedback", "Opinia") }
    var feedbackHeader: String       { t("Help shape Mnemo Study", "Pomozte utvářet Mnemo Study", "Ayuda a mejorar Mnemo Study", "Gestalte Mnemo Study mit", "Współtwórz Mnemo Study") }
    var feedbackIntro: String        {
        t("Which features would you like to see next? Your vote directly influences what we build.",
          "Které funkce byste chtěli příště? Váš hlas přímo ovlivňuje, co vytvoříme.",
          "¿Qué funciones te gustaría ver? Tu voto influye directamente en lo que creamos.",
          "Welche Funktionen möchtest du als Nächstes sehen? Deine Stimme beeinflusst direkt, was wir bauen.",
          "Jakie funkcje chcesz zobaczyć w następnej kolejności? Twój głos wpływa na to, co zbudujemy.")
    }
    var feedbackQuestion: String     { t("What would you like to see?", "Co byste si přáli?", "¿Qué te gustaría ver?", "Was wünschst du dir?", "Co chcesz zobaczyć?") }
    var feedbackSyncDesc: String     { t("Keep decks & progress across all your devices", "Knihovny a pokrok na všech zařízeních", "Mazos y progreso en todos tus dispositivos", "Stapel & Fortschritt auf allen Geräten", "Zestawy i postępy na wszystkich urządzeniach") }
    var feedbackAudioDesc: String    { t("Hear native pronunciation for every card", "Nativní výslovnost u každé karty", "Pronunciación nativa en cada tarjeta", "Muttersprachliche Aussprache für jede Karte", "Wymowa native speakera dla każdej karty") }
    var feedbackDecksDesc: String    { t("More languages, topics, and vocabulary sets", "Více jazyků, témat a sad slovíček", "Más idiomas, temas y vocabulario", "Mehr Sprachen, Themen und Wortschatz-Sets", "Więcej języków, tematów i zestawów słówek") }
    var feedbackWatchDesc: String    { t("5 quick cards on your wrist every morning", "5 rychlých karet na zápěstí každé ráno", "5 tarjetas rápidas en tu muñeca cada mañana", "Jeden Morgen 5 schnelle Karten am Handgelenk", "5 szybkich kart na nadgarstku co rano") }
    var feedbackAIDesc: String       { t("Paste any text and generate cards automatically", "Vložte text a karty se vytvoří samy", "Pega texto y genera tarjetas automáticamente", "Beliebigen Text einfügen und Karten automatisch erstellen", "Wklej dowolny tekst i automatycznie utwórz karty") }
    var feedbackSharingDesc: String  { t("Share your decks with friends via link", "Sdílejte knihovny s přáteli přes odkaz", "Comparte tus mazos con amigos por enlace", "Stapel per Link mit Freunden teilen", "Udostępniaj zestawy znajomym przez link") }
    var feedbackAudio: String        { t("Audio Pronunciation", "Výslovnost (audio)", "Pronunciación", "Audio-Aussprache", "Wymowa audio") }
    var feedbackSync: String         { t("iCloud Sync", "Synchronizace iCloud", "Sincronización iCloud", "iCloud-Sync", "Synchronizacja iCloud") }
    var feedbackMoreDecks: String    { t("More Built-in Decks", "Více vestavěných knihoven", "Más mazos integrados", "Mehr fertige Stapel", "Więcej gotowych zestawów") }
    var feedbackWatch: String        { t("Apple Watch App", "Aplikace pro Apple Watch", "App para Apple Watch", "Apple-Watch-App", "Aplikacja na Apple Watch") }
    var feedbackAI: String           { t("AI Card Generator", "AI generátor karet", "Generador de tarjetas con IA", "KI-Kartengenerator", "Generator kart AI") }
    var feedbackSharing: String      { t("Deck Sharing", "Sdílení knihoven", "Compartir mazos", "Stapel teilen", "Udostępnianie zestawów") }
    var feedbackElse: String         { t("Anything else on your mind?", "Cokoliv dalšího?", "¿Algo más?", "Sonst noch etwas?", "Coś jeszcze?") }
    var feedbackSend: String         { t("Send Feedback", "Odeslat zpětnou vazbu", "Enviar opinión", "Feedback senden", "Wyślij opinię") }
    var feedbackWriteDirect: String  { t("Write directly:", "Napište přímo:", "Escribe directamente:", "Direkt schreiben:", "Napisz bezpośrednio:") }
    var feedbackRate: String         { t("Rate Mnemo Study on the App Store", "Ohodnoťte Mnemo Study v App Store", "Califica Mnemo Study en la App Store", "Mnemo Study im App Store bewerten", "Oceń Mnemo Study w App Store") }
    var feedbackThanks: String       { t("Thank you! 🙏", "Děkujeme! 🙏", "¡Gracias! 🙏", "Danke! 🙏", "Dziękujemy! 🙏") }
    var feedbackThanksBody: String   {
        t("Your feedback has been sent. We'll use it to prioritize upcoming features.",
          "Vaše zpětná vazba byla odeslána. Použijeme ji k určení priorit dalších funkcí.",
          "Tu opinión ha sido enviada. La usaremos para priorizar próximas funciones.",
          "Dein Feedback wurde gesendet. Wir nutzen es, um die nächsten Funktionen zu priorisieren.",
          "Twoja opinia została wysłana. Pomoże nam ustalić kolejność nowych funkcji.")
    }

    // MARK: - Onboarding
    var onbContinue: String          { t("Continue", "Pokračovat", "Continuar", "Weiter", "Dalej") }
    var onbStart: String             { t("Get Started", "Začít", "Empezar", "Los geht’s", "Zaczynamy") }
    var onbTagline: String           { t("Master any language,\none card at a time", "Zvládněte jakýkoliv jazyk,\nkartu po kartě", "Domina cualquier idioma,\nuna tarjeta a la vez", "Lerne jede Sprache,\nKarte für Karte", "Opanuj każdy język,\nkarta po karcie") }
    var onbHowTitle: String          { t("How it works", "Jak to funguje", "Cómo funciona", "So funktioniert’s", "Jak to działa") }
    var onbTypingDesc: String        { t("Type the answer from memory", "Napište odpověď zpaměti", "Escribe la respuesta de memoria", "Tippe die Antwort aus dem Gedächtnis", "Wpisz odpowiedź z pamięci") }
    var onbShowDesc: String          { t("Reveal the answer, judge yourself", "Odkryjte odpověď, ohodnoťte se", "Revela la respuesta, evalúate", "Antwort aufdecken, selbst bewerten", "Odkryj odpowiedź, oceń się sam") }
    var onbQuizDesc: String          { t("Pick from 4 options", "Vyberte ze 4 možností", "Elige entre 4 opciones", "Wähle aus 4 Optionen", "Wybierz z 4 odpowiedzi") }
    var onbSRSTitle: String          { t("Spaced Repetition", "Opakování s rozestupy", "Repetición espaciada", "Verteilte Wiederholung", "Powtórki rozłożone w czasie") }
    var onbSRSDesc: String           {
        t("Wrong answers are saved automatically to the “Mistakes” folder.\n\nEnable SRS in Settings to schedule each card for review at the perfect moment — right before you forget it.",
          "Chybné odpovědi se automaticky ukládají do složky „Chybná slovíčka“.\n\nZapněte SRS v Nastavení a každá kartička se vrátí ve správnou chvíli — těsně předtím, než ji zapomenete.",
          "Las respuestas falladas se guardan automáticamente en la carpeta “Errores”.\n\nActiva SRS en Ajustes para repasar cada tarjeta en el momento justo, antes de olvidarla.",
          "Falsche Antworten landen automatisch im Ordner „Fehler“.\n\nAktiviere SRS in den Einstellungen, damit jede Karte genau dann wiederkommt, wenn du sie gerade vergessen würdest.",
          "Błędne odpowiedzi trafiają automatycznie do folderu „Błędy“.\n\nWłącz SRS w Ustawieniach, a każda karta wróci dokładnie wtedy, gdy zaczniesz ją zapominać.")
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
        case .de: return [
            "Dein Gehirn hat angerufen. Es langweilt sich. Füttere es mit Wörtern 🧠",
            "Sei ehrlich — Instagram hast du heute schon 3× geöffnet 👀",
            "Wenn du heute aussetzt, vergisst irgendwo ein Kätzchen ein Wort 🐱",
            "2 Minuten. Mehr nicht. Ich warte sogar ⏳",
            "Polyglotte werden nicht geboren. Sie tippen auf diese Mitteilung 😎",
            "Deine Karten haben dir 47 ungelesene Nachrichten hinterlassen 🥺",
            "Das Sofa ist danach immer noch da. Versprochen 🛋️",
            "Aufschieben: schwarzer Gürtel, 9. Dan. Jetzt lernen 🥋",
            "Wörter lernen sich nicht von allein. Glaub mir, ich hab's versucht 🤷",
            "Zwing mich nicht, noch so eine zu schicken 😤",
            "Wir sind, was wir wiederholt tun. Ein paar Minuten heute sind eine Investition 🌱",
            "Konzentration ist ein Muskel. Jede Wiederholung stärkt ihn 💪",
            "Ruhe. Ein Wort. Dann das nächste. So entsteht eine Sprache 🧱",
            "Fünf konzentrierte Minuten schlagen eine Stunde Ablenkung 🎯",
            "Der Meister war einmal ein Anfänger, der nicht aufgegeben hat 🧭",
            "Das Gehirn wächst dort, wo du deine Aufmerksamkeit hinlenkst 🧠",
            "Du musst nicht großartig sein, um anzufangen. Fang an, um großartig zu werden 🚀",
            "Kleiner Fortschritt ist immer noch Fortschritt ✨",
            "Eine Sprache lernst du nicht für die Prüfung, sondern fürs Leben 🌍",
            "Disziplin ist die Brücke zwischen Ziel und Ergebnis 🌉"
        ]
        case .pl: return [
            "Dzwonił Twój mózg. Nudzi się. Nakarm go słówkami 🧠",
            "Bądź szczery — Instagrama otworzyłeś dziś już 3 razy 👀",
            "Jeśli dziś odpuścisz, gdzieś kotek zapomni słówko 🐱",
            "2 minuty. Tylko tyle. Mogę nawet poczekać ⏳",
            "Poligloci się nie rodzą. Klikają w to powiadomienie 😎",
            "Twoje fiszki zostawiły Ci 47 nieprzeczytanych wiadomości 🥺",
            "Kanapa będzie tu też potem. Obiecuję 🛋️",
            "Prokrastynacja: czarny pas, 9. dan. A teraz nauka 🥋",
            "Słówka same się nie nauczą. Uwierz, próbowałem 🤷",
            "Nie każ mi wysyłać kolejnego takiego 😤",
            "Jesteśmy tym, co robimy powtarzalnie. Kilka minut dziś to inwestycja 🌱",
            "Skupienie to mięsień. Każda powtórka go wzmacnia 💪",
            "Spokojnie. Jedno słowo. Potem następne. Tak buduje się język 🧱",
            "Pięć minut skupienia wygrywa z godziną rozproszenia 🎯",
            "Mistrz był kiedyś początkującym, który się nie poddał 🧭",
            "Mózg rośnie tam, gdzie kierujesz uwagę 🧠",
            "Nie musisz być świetny, żeby zacząć. Zacznij, żeby być świetnym 🚀",
            "Mały postęp to wciąż postęp ✨",
            "Języka nie uczysz się na egzamin, tylko na całe życie 🌍",
            "Dyscyplina to most między celem a wynikiem 🌉"
        ]
        }
    }

    // MARK: - Info / Help (build 51: guides + handy features)
    var infoTitle: String            { t("Help & tips",
              "Nápověda a tipy",
              "Ayuda y consejos",
              "Hilfe & Tipps",
              "Pomoc i wskazówki") }
    var infoGuidesHeader: String     { t("How to",
              "Návody",
              "Guías",
              "Anleitungen",
              "Poradniki") }
    var infoTricksHeader: String     { t("Handy features",
              "Vychytávky",
              "Funciones útiles",
              "Praktische Funktionen",
              "Przydatne funkcje") }

    var infoGuides: [InfoTopic] {
        [
            InfoTopic(id: "create", icon: "rectangle.stack.badge.plus",
                      title: t("Create a deck",
                        "Vytvoření knihovny",
                        "Crear un mazo",
                        "Stapel erstellen",
                        "Tworzenie zestawu"),
                      body: t("1. Library → + → Add deck.\n2. Name it and write your cards, one per line:\n   house - dům\n   cat - kočka / kocour\n3. Save.\n\nThe text before \" - \" is the front (the question), the text after it is the back (the answer). Several correct answers are separated with \" / \". A third part is an optional example sentence, shown after the answer: house - dům - The house is big.\n\nTo change a deck later, long-press it → Edit cards (one by one) or Edit as text (the whole list at once).",
                        "1. Knihovna → + → Přidat knihovnu.\n2. Zadejte název a napište kartičky, jednu na řádek:\n   house - dům\n   cat - kočka / kocour\n3. Uložte.\n\nText před \" - \" je přední strana (otázka), text za ním zadní strana (odpověď). Více správných odpovědí oddělte \" / \". Třetí část je nepovinná příkladová věta, která se ukáže po odpovědi: house - dům - The house is big.\n\nPozději knihovnu upravíte podržením → Upravit kartičky (po jedné) nebo Upravit jako text (celý seznam naráz).",
                        "1. Biblioteca → + → Añadir mazo.\n2. Ponle nombre y escribe las tarjetas, una por línea:\n   house - casa\n   cat - gato / minino\n3. Guarda.\n\nEl texto antes de \" - \" es el anverso (la pregunta) y el de después, el reverso (la respuesta). Varias respuestas correctas se separan con \" / \". Una tercera parte opcional es una frase de ejemplo que se muestra tras responder: house - casa - The house is big.\n\nPara cambiarlo después, mantén pulsado el mazo → Editar tarjetas (una a una) o Editar como texto (toda la lista).",
                        "1. Bibliothek → + → Stapel hinzufügen.\n2. Gib einen Namen ein und schreib die Karten, eine pro Zeile:\n   house - Haus\n   cat - Katze / Kater\n3. Speichern.\n\nDer Text vor \" - \" ist die Vorderseite (Frage), der Text danach die Rückseite (Antwort). Mehrere richtige Antworten trennst du mit \" / \". Ein dritter Teil ist ein optionaler Beispielsatz, der nach der Antwort erscheint: house - Haus - The house is big.\n\nSpäter änderst du den Stapel per langem Druck → Karten bearbeiten (einzeln) oder Als Text bearbeiten (ganze Liste).",
                        "1. Biblioteka → + → Dodaj zestaw.\n2. Wpisz nazwę i karty, jedną w wierszu:\n   house - dom\n   cat - kot / kotek\n3. Zapisz.\n\nTekst przed \" - \" to przód (pytanie), tekst po nim to tył (odpowiedź). Kilka poprawnych odpowiedzi oddziel \" / \". Trzecia, opcjonalna część to przykładowe zdanie pokazywane po odpowiedzi: house - dom - The house is big.\n\nPóźniej zmienisz zestaw przytrzymując go → Edytuj karty (pojedynczo) lub Edytuj jako tekst (cała lista).")),
            InfoTopic(id: "importfile", icon: "doc.text",
                      title: t("Import from a text file",
                        "Import z textového souboru",
                        "Importar desde un archivo de texto",
                        "Import aus einer Textdatei",
                        "Import z pliku tekstowego"),
                      body: t("Library → + → Import from file, or inside a folder → Import file here.\n\nYou can pick several files at once or a whole folder. Each file becomes a deck named after the file; a picked folder becomes a folder in the library (sub-folders become their own folders).\n\nWhat a file can look like:\n• .txt with one pair per line: word - translation\n• tab between the two sides (Excel, Quizlet, Anki)\n• CSV with commas or semicolons\n\nLines starting with # are notes and are skipped. If something can't be read, the import tells you which file.",
                        "Knihovna → + → Importovat soubor, nebo ve složce → Importovat sem.\n\nVybrat můžete víc souborů najednou nebo celou složku. Z každého souboru vznikne knihovna pojmenovaná podle souboru; vybraná složka se stane složkou v knihovně (podsložky dostanou vlastní složky).\n\nJak může soubor vypadat:\n• .txt s jedním párem na řádek: slovo - překlad\n• tabulátor mezi stranami (Excel, Quizlet, Anki)\n• CSV s čárkami nebo středníky\n\nŘádky začínající # jsou poznámky a přeskočí se. Když něco nejde načíst, import napíše, který soubor.",
                        "Biblioteca → + → Importar archivo, o dentro de una carpeta → Importar aquí.\n\nPuedes elegir varios archivos a la vez o una carpeta entera. Cada archivo se convierte en un mazo con su nombre; la carpeta elegida pasa a ser una carpeta de la biblioteca (las subcarpetas, carpetas propias).\n\nCómo puede ser el archivo:\n• .txt con un par por línea: palabra - traducción\n• tabulador entre los dos lados (Excel, Quizlet, Anki)\n• CSV con comas o punto y coma\n\nLas líneas que empiezan por # son notas y se omiten. Si algo no se puede leer, la importación te dice qué archivo.",
                        "Bibliothek → + → Aus Datei importieren, oder in einem Ordner → Datei hier importieren.\n\nDu kannst mehrere Dateien auf einmal oder einen ganzen Ordner wählen. Jede Datei wird ein Stapel mit dem Dateinamen; ein gewählter Ordner wird ein Ordner in der Bibliothek (Unterordner eigene Ordner).\n\nSo darf die Datei aussehen:\n• .txt mit einem Paar pro Zeile: Wort - Übersetzung\n• Tab zwischen den Seiten (Excel, Quizlet, Anki)\n• CSV mit Komma oder Semikolon\n\nZeilen mit # am Anfang sind Notizen und werden übersprungen. Ist etwas nicht lesbar, nennt der Import die Datei.",
                        "Biblioteka → + → Importuj z pliku, albo w folderze → Importuj plik tutaj.\n\nMożesz wybrać kilka plików naraz lub cały folder. Każdy plik staje się zestawem o nazwie pliku; wybrany folder staje się folderem w bibliotece (podfoldery osobnymi folderami).\n\nJak może wyglądać plik:\n• .txt z jedną parą w wierszu: słowo - tłumaczenie\n• tabulator między stronami (Excel, Quizlet, Anki)\n• CSV z przecinkami lub średnikami\n\nWiersze zaczynające się od # to notatki i są pomijane. Jeśli czegoś nie da się odczytać, import poda nazwę pliku.")),
            InfoTopic(id: "otherapps", icon: "arrow.triangle.2.circlepath",
                      title: t("Move over from another app",
                        "Přechod z jiné aplikace",
                        "Pasar desde otra app",
                        "Umstieg aus einer anderen App",
                        "Przenosiny z innej aplikacji"),
                      body: t("Anki: on a computer, File → Export → \"Notes in Plain Text (.txt)\". Send the file to your iPhone (AirDrop, iCloud Drive, e-mail) and import it. Formatting, sounds and cloze markers are cleaned up. The .apkg format can't be read directly.\n\nQuizlet (website): open the set → ⋯ → Export → Copy text. Create a new deck in Mnemo and paste the text in — the tab between term and definition is understood.\n\nExcel, Numbers, Google Sheets: put the front in column A and the back in column B, then save or download as CSV and import it.\n\nAny other app that can export text works the same way: one card per line, two sides separated by a tab, comma, semicolon or \" - \".",
                        "Anki: na počítači Soubor → Exportovat → „Poznámky jako prostý text“ (Notes in Plain Text). Soubor pošlete do iPhonu (AirDrop, iCloud Drive, e-mail) a naimportujte. Formátování, zvuky a doplňovačky se vyčistí. Formát .apkg přímo načíst nejde.\n\nQuizlet (na webu): otevřete sadu → ⋯ → Exportovat → Zkopírovat text. V Mnemu vytvořte novou knihovnu a text vložte — tabulátor mezi pojmem a definicí se pozná.\n\nExcel, Numbers, Google Tabulky: přední stranu do sloupce A, zadní do sloupce B, pak uložte nebo stáhněte jako CSV a naimportujte.\n\nStejně funguje každá aplikace, která umí export do textu: jedna karta na řádek, strany oddělené tabulátorem, čárkou, středníkem nebo \" - \".",
                        "Anki: en el ordenador, Archivo → Exportar → \"Notas en texto plano\" (Notes in Plain Text). Envía el archivo al iPhone (AirDrop, iCloud Drive, correo) e impórtalo. Se limpian formato, sonidos y huecos (cloze). El formato .apkg no se puede leer directamente.\n\nQuizlet (en la web): abre el set → ⋯ → Exportar → Copiar texto. Crea un mazo nuevo en Mnemo y pega el texto: se reconoce el tabulador entre término y definición.\n\nExcel, Numbers, Google Sheets: anverso en la columna A y reverso en la B; guarda o descarga como CSV e impórtalo.\n\nCualquier otra app que exporte texto funciona igual: una tarjeta por línea, los dos lados separados por tabulador, coma, punto y coma o \" - \".",
                        "Anki: am Computer Datei → Exportieren → „Notizen als reiner Text“ (Notes in Plain Text). Schick die Datei aufs iPhone (AirDrop, iCloud Drive, E-Mail) und importiere sie. Formatierung, Töne und Lückentexte werden bereinigt. Das .apkg-Format lässt sich nicht direkt lesen.\n\nQuizlet (im Browser): Set öffnen → ⋯ → Exportieren → Text kopieren. In Mnemo einen neuen Stapel anlegen und den Text einfügen — der Tab zwischen Begriff und Definition wird erkannt.\n\nExcel, Numbers, Google Tabellen: Vorderseite in Spalte A, Rückseite in Spalte B, dann als CSV speichern oder herunterladen und importieren.\n\nJede andere App mit Textexport funktioniert genauso: eine Karte pro Zeile, Seiten getrennt durch Tab, Komma, Semikolon oder \" - \".",
                        "Anki: na komputerze Plik → Eksportuj → „Notatki jako zwykły tekst“ (Notes in Plain Text). Wyślij plik na iPhone'a (AirDrop, iCloud Drive, e-mail) i zaimportuj. Formatowanie, dźwięki i luki (cloze) zostaną oczyszczone. Formatu .apkg nie da się odczytać bezpośrednio.\n\nQuizlet (w przeglądarce): otwórz zestaw → ⋯ → Eksportuj → Kopiuj tekst. W Mnemo utwórz nowy zestaw i wklej tekst — tabulator między pojęciem a definicją zostanie rozpoznany.\n\nExcel, Numbers, Arkusze Google: przód w kolumnie A, tył w kolumnie B, potem zapisz lub pobierz jako CSV i zaimportuj.\n\nKażda inna aplikacja z eksportem do tekstu działa tak samo: jedna karta w wierszu, strony oddzielone tabulatorem, przecinkiem, średnikiem lub \" - \".")),
            InfoTopic(id: "photo", icon: "camera.viewfinder",
                      title: t("Cards from a photo",
                        "Karty z fotky",
                        "Tarjetas desde una foto",
                        "Karten aus einem Foto",
                        "Karty ze zdjęcia"),
                      body: t("Library → + → Cards from a photo. Take a photo of a vocabulary list or pick up to 10 photos. The phone reads the text and pairs the words: two columns side by side, or lines like \"house - dům\".\n\nBefore saving you can fix any card, delete wrong ones, swap the sides, and add lines that were left without a pair. Tips: shoot straight from above, in good light, one page at a time. Text recognition runs on the phone; letters with accents may need a quick fix.",
                        "Knihovna → + → Karty z fotky. Vyfoťte seznam slovíček nebo vyberte až 10 fotek. Telefon přečte text a spáruje slova: dva sloupce vedle sebe, nebo řádky typu „house - dům“.\n\nPřed uložením můžete kteroukoli kartičku opravit, špatné smazat, prohodit strany a přidat řádky, které zůstaly bez páru. Tipy: foťte přímo shora, při dobrém světle, jednu stránku. Rozpoznávání běží v telefonu; písmena s diakritikou může být potřeba rychle opravit.",
                        "Biblioteca → + → Tarjetas desde una foto. Haz una foto de una lista de vocabulario o elige hasta 10 fotos. El teléfono lee el texto y empareja las palabras: dos columnas lado a lado o líneas como \"house - casa\".\n\nAntes de guardar puedes corregir cualquier tarjeta, borrar las malas, intercambiar los lados y añadir líneas que quedaron sin pareja. Consejos: foto desde arriba, con buena luz, una página cada vez. El reconocimiento funciona en el teléfono; las letras con tilde pueden necesitar un retoque.",
                        "Bibliothek → + → Karten aus einem Foto. Fotografiere eine Vokabelliste oder wähle bis zu 10 Fotos. Das Handy liest den Text und bildet Paare: zwei Spalten nebeneinander oder Zeilen wie „house - Haus“.\n\nVor dem Speichern kannst du jede Karte korrigieren, falsche löschen, die Seiten tauschen und Zeilen ohne Paar hinzufügen. Tipps: gerade von oben, bei gutem Licht, eine Seite pro Foto. Die Erkennung läuft auf dem Handy; Buchstaben mit Akzenten brauchen evtl. eine kurze Korrektur.",
                        "Biblioteka → + → Karty ze zdjęcia. Zrób zdjęcie listy słówek albo wybierz do 10 zdjęć. Telefon odczyta tekst i połączy słowa w pary: dwie kolumny obok siebie albo wiersze typu „house - dom“.\n\nPrzed zapisaniem możesz poprawić każdą kartę, usunąć błędne, zamienić strony i dodać wiersze bez pary. Wskazówki: zdjęcie prosto z góry, przy dobrym świetle, jedna strona naraz. Rozpoznawanie działa w telefonie; litery z ogonkami mogą wymagać szybkiej poprawki.")),
            InfoTopic(id: "setup", icon: "slider.horizontal.3",
                      title: t("Set up how you practise",
                        "Nastavení procvičování",
                        "Configurar la práctica",
                        "Üben einstellen",
                        "Ustawienia ćwiczeń"),
                      body: t("Tap a deck to open its study settings. They are remembered for next time.\n\n• Words at a time — how many words take turns at once. When one is learned, the next word from the deck joins in.\n• Correct answers before a word moves on — 1× to 5×. A mistake resets that word's count.\n• Mode — Typing (write the answer), Show (reveal and judge yourself), Quiz (4 options, needs 4+ cards).\n• Direction — front → back, back → front, or random per card.\n• Card order — as written, reversed, or random.\n\nTip: for new vocabulary, 7 words at a time and 2× in a row works well.",
                        "Klepnutím na knihovnu otevřete nastavení studia. Pamatuje se pro příště.\n\n• Slovíček naráz — kolik slovíček se střídá zároveň. Když se jedno naučíte, přidá se další z knihovny.\n• Kolikrát správně, než slovíčko odejde — 1× až 5×. Chyba vrací počítání slovíčka na nulu.\n• Režim — Psaní (odpověď napíšete), Zobrazení (odkryjete a ohodnotíte se), Kvíz (4 možnosti, potřebuje aspoň 4 kartičky).\n• Směr — přední → zadní, zadní → přední, nebo náhodně u každé kartičky.\n• Pořadí karet — jak jsou napsané, obráceně, nebo náhodně.\n\nTip: na nová slovíčka se osvědčuje 7 naráz a 2× za sebou.",
                        "Toca un mazo para abrir sus ajustes de estudio. Se recuerdan para la próxima vez.\n\n• Palabras a la vez — cuántas palabras se turnan. Cuando aprendes una, entra la siguiente del mazo.\n• Aciertos antes de que una palabra salga — de 1× a 5×. Un error reinicia su contador.\n• Modo — Escribir (escribes la respuesta), Mostrar (la revelas y te evalúas), Cuestionario (4 opciones, requiere 4+ tarjetas).\n• Dirección — anverso → reverso, reverso → anverso o aleatoria por tarjeta.\n• Orden — como están escritas, al revés o aleatorio.\n\nConsejo: para vocabulario nuevo funcionan bien 7 palabras a la vez y 2× seguidas.",
                        "Tippe auf einen Stapel, um seine Lerneinstellungen zu öffnen. Sie werden fürs nächste Mal gespeichert.\n\n• Wörter gleichzeitig — wie viele Wörter sich abwechseln. Ist eins gelernt, kommt das nächste aus dem Stapel dazu.\n• Richtige Antworten, bevor ein Wort weiterzieht — 1× bis 5×. Ein Fehler setzt den Zähler zurück.\n• Modus — Tippen (Antwort schreiben), Zeigen (aufdecken und selbst bewerten), Quiz (4 Optionen, ab 4 Karten).\n• Richtung — vorne → hinten, hinten → vorne oder zufällig pro Karte.\n• Reihenfolge — wie geschrieben, umgekehrt oder zufällig.\n\nTipp: Für neue Vokabeln bewähren sich 7 Wörter gleichzeitig und 2× in Folge.",
                        "Dotknij zestawu, aby otworzyć ustawienia nauki. Zostaną zapamiętane na następny raz.\n\n• Słówek naraz — ile słówek zmienia się jednocześnie. Gdy jedno opanujesz, dochodzi następne z zestawu.\n• Ile poprawnych odpowiedzi, zanim słówko odejdzie — od 1× do 5×. Błąd zeruje licznik.\n• Tryb — Pisanie (wpisujesz odpowiedź), Pokaż (odkrywasz i oceniasz się), Quiz (4 odpowiedzi, wymaga 4+ kart).\n• Kierunek — przód → tył, tył → przód lub losowo dla każdej karty.\n• Kolejność — jak zapisane, odwrotnie lub losowo.\n\nWskazówka: przy nowych słówkach dobrze sprawdza się 7 naraz i 2× z rzędu.")),
            InfoTopic(id: "srs", icon: "clock.arrow.circlepath",
                      title: t("Long-term memory with SRS",
                        "Dlouhodobá paměť se SRS",
                        "Memoria a largo plazo con SRS",
                        "Langzeitgedächtnis mit SRS",
                        "Pamięć długotrwała z SRS"),
                      body: t("SRS (spaced repetition) brings each card back right before you would forget it. Turn it on in Settings → Spaced Repetition.\n\nWith SRS on:\n• A deck shows \"Today: X to review · Y new\". A session holds only the cards that are due plus a few new ones.\n• New cards per day (Settings, default 15 per deck) keeps the daily load steady.\n• When cards from several decks are due, the library shows a Review due button for all of them together.\n• When nothing is due, you can still practise the whole deck — cards that aren't due keep their schedule unless you get them wrong.\n\nYou never rate yourself. Mnemo measures how fast and how correctly you answer and adjusts to your own pace during the first 5 sessions. Fast and correct = longer gap, slow = shorter, wrong = tomorrow.",
                        "SRS (opakování s rozestupy) vrací každou kartičku těsně předtím, než byste ji zapomněli. Zapnete ho v Nastavení → Opakování se rozestupy.\n\nSe zapnutým SRS:\n• Knihovna ukazuje „Dnes: X k opakování · Y nových“. Sezení obsahuje jen kartičky, které jsou na řadě, a několik nových.\n• Nových karet denně (Nastavení, výchozí 15 na knihovnu) drží denní dávku stabilní.\n• Když jsou na řadě kartičky z více knihoven, v knihovně se objeví tlačítko Procvičit splatné pro všechny dohromady.\n• Když nic na řadě není, můžete procvičit celý balíček — kartičky, které ještě nejsou na řadě, si plán ponechají, pokud je nezodpovíte špatně.\n\nNikdy se nehodnotíte sami. Mnemo měří, jak rychle a správně odpovídáte, a během prvních 5 sezení se přizpůsobí vašemu tempu. Rychle a správně = delší odstup, pomalu = kratší, špatně = zítra.",
                        "SRS (repetición espaciada) te devuelve cada tarjeta justo antes de que la olvides. Actívalo en Ajustes → Repetición espaciada.\n\nCon SRS activado:\n• Un mazo muestra \"Hoy: X para repasar · Y nuevas\". La sesión incluye solo las tarjetas pendientes y unas pocas nuevas.\n• Tarjetas nuevas al día (Ajustes, 15 por mazo por defecto) mantiene estable la carga diaria.\n• Si hay pendientes en varios mazos, la biblioteca muestra el botón Repasar pendientes para todas juntas.\n• Si no hay nada pendiente, puedes practicar todo el mazo: las tarjetas que no tocan mantienen su plan salvo que falles.\n\nNunca te evalúas tú. Mnemo mide lo rápido y bien que respondes y se adapta a tu ritmo en las primeras 5 sesiones. Rápido y bien = más tiempo hasta el próximo repaso, lento = menos, mal = mañana.",
                        "SRS (verteilte Wiederholung) bringt jede Karte kurz bevor du sie vergessen würdest. Einschalten unter Einstellungen → Verteilte Wiederholung.\n\nMit SRS:\n• Ein Stapel zeigt „Heute: X zu wiederholen · Y neu“. Eine Einheit enthält nur fällige Karten und einige neue.\n• Neue Karten pro Tag (Einstellungen, Standard 15 pro Stapel) hält die tägliche Menge gleichmäßig.\n• Sind Karten aus mehreren Stapeln fällig, zeigt die Bibliothek den Knopf Fällige wiederholen für alle zusammen.\n• Ist nichts fällig, kannst du trotzdem den ganzen Stapel üben — nicht fällige Karten behalten ihren Plan, außer du antwortest falsch.\n\nDu bewertest dich nie selbst. Mnemo misst, wie schnell und richtig du antwortest, und passt sich in den ersten 5 Einheiten deinem Tempo an. Schnell und richtig = längerer Abstand, langsam = kürzer, falsch = morgen.",
                        "SRS (powtórki rozłożone w czasie) przywraca każdą kartę tuż przed tym, jak byś ją zapomniał. Włącz go w Ustawienia → Powtórki rozłożone w czasie.\n\nZ włączonym SRS:\n• Zestaw pokazuje „Dziś: X do powtórki · Y nowych“. Sesja obejmuje tylko karty do powtórki i kilka nowych.\n• Nowe karty dziennie (Ustawienia, domyślnie 15 na zestaw) utrzymuje stałe dzienne obciążenie.\n• Gdy karty z kilku zestawów czekają na powtórkę, w bibliotece pojawia się przycisk Powtórz zaległe dla wszystkich razem.\n• Gdy nic nie czeka, możesz ćwiczyć cały zestaw — karty, które nie są do powtórki, zachowują swój plan, chyba że odpowiesz źle.\n\nNigdy nie oceniasz się sam. Mnemo mierzy, jak szybko i poprawnie odpowiadasz, i w pierwszych 5 sesjach dopasowuje się do Twojego tempa. Szybko i dobrze = dłuższa przerwa, wolno = krótsza, źle = jutro."))
        ]
    }

    var infoTricks: [InfoTopic] {
        [
            InfoTopic(id: "mistakes", icon: "exclamationmark.triangle.fill",
                      title: t("Mistakes folder",
                        "Složka Chybná slovíčka",
                        "Carpeta de errores",
                        "Fehler-Ordner",
                        "Folder błędów"),
                      body: t("Every word you get wrong is saved to the Mistakes folder, in decks of up to 40 words (Mistakes 1, Mistakes 2 …). Each word is stored once. Nothing disappears on its own — delete words or whole decks yourself when you know them.",
                        "Každé slovíčko, které zodpovíte špatně, se uloží do složky Chybná slovíčka, do knihoven po nejvýš 40 slovech (Chyby 1, Chyby 2 …). Každé slovo jen jednou. Nic nezmizí samo — slovíčka nebo celé knihovny smažete sami, až je budete umět.",
                        "Cada palabra que fallas se guarda en la carpeta Errores, en mazos de hasta 40 palabras (Errores 1, Errores 2 …). Cada palabra solo una vez. Nada desaparece solo: borra palabras o mazos cuando ya te las sepas.",
                        "Jedes falsch beantwortete Wort landet im Ordner Fehler, in Stapeln mit bis zu 40 Wörtern (Fehler 1, Fehler 2 …). Jedes Wort nur einmal. Nichts verschwindet von selbst — lösche Wörter oder Stapel selbst, wenn du sie kannst.",
                        "Każde słówko, na które odpowiesz źle, trafia do folderu Błędy, do zestawów po maks. 40 słów (Błędy 1, Błędy 2 …). Każde słowo tylko raz. Nic nie znika samo — usuń słówka lub całe zestawy, gdy już je umiesz.")),
            InfoTopic(id: "answers", icon: "checkmark.seal.fill",
                      title: t("How answers are checked",
                        "Jak se kontrolují odpovědi",
                        "Cómo se revisan las respuestas",
                        "Wie Antworten geprüft werden",
                        "Jak sprawdzane są odpowiedzi"),
                      body: t("• Upper/lower case doesn't matter.\n• Several correct answers: hello - ahoj / čau accepts either.\n• Missing accents are forgiven (\"kvetinac\" for \"květináč\") with a \"Watch the accents\" note. You can turn this off in Settings.\n• One letter off on a word of 4+ letters shows an orange \"Almost!\" with what you typed — it still counts as a mistake.",
                        "• Na velikosti písmen nezáleží.\n• Více správných odpovědí: hello - ahoj / čau uzná obě.\n• Chybějící diakritika se odpustí („kvetinac“ za „květináč“) s upozorněním „Pozor na diakritiku“. V Nastavení to jde vypnout.\n• Jedno písmeno vedle u slova od 4 písmen ukáže oranžové „Skoro!“ i s tím, co jste napsali — počítá se ale jako chyba.",
                        "• Mayúsculas y minúsculas dan igual.\n• Varias respuestas correctas: hello - hola / buenas acepta cualquiera.\n• Las tildes que faltan se perdonan (\"cafe\" por \"café\") con el aviso \"Ojo con las tildes\". Se puede desactivar en Ajustes.\n• Una letra mal en una palabra de 4+ letras muestra \"¡Casi!\" en naranja con lo que escribiste; aun así cuenta como error.",
                        "• Groß- und Kleinschreibung ist egal.\n• Mehrere richtige Antworten: hello - hallo / servus akzeptiert beide.\n• Fehlende Akzente werden verziehen („schon“ für „schön“) mit dem Hinweis „Achte auf die Akzente“. Abschaltbar in den Einstellungen.\n• Ein Buchstabe daneben bei Wörtern ab 4 Buchstaben zeigt ein oranges „Fast!“ mit deiner Eingabe — zählt aber als Fehler.",
                        "• Wielkość liter nie ma znaczenia.\n• Kilka poprawnych odpowiedzi: hello - cześć / siema przyjmie każdą.\n• Brak znaków diakrytycznych jest wybaczany („zolw“ za „żółw“) z uwagą „Uważaj na znaki diakrytyczne“. Można to wyłączyć w Ustawieniach.\n• Jedna litera obok w słowie od 4 liter pokaże pomarańczowe „Prawie!“ z tym, co wpisano — ale liczy się jako błąd.")),
            InfoTopic(id: "stats", icon: "chart.bar.fill",
                      title: t("Statistics & memory",
                        "Statistiky a paměť",
                        "Estadísticas y memoria",
                        "Statistik & Gedächtnis",
                        "Statystyki i pamięć"),
                      body: t("Statistics show your day streak, accuracy, sessions and the last 7 days. The Memory card shows how many due reviews you actually remembered in the last 30 days, how well you remember by gap since the last review, and your most-missed words. Every answer is kept on this device, so the history grows for years.",
                        "Statistiky ukazují sérii dní, úspěšnost, počet sezení a posledních 7 dní. Karta Paměť ukazuje, kolik opakování v termínu jste si za 30 dní opravdu pamatovali, jak si pamatujete podle odstupu od minula a vaše nejčastější chyby. Každá odpověď se ukládá v tomto zařízení, takže historie roste roky.",
                        "Las estadísticas muestran tu racha, precisión, sesiones y los últimos 7 días. La tarjeta Memoria muestra cuántos repasos a tiempo recordaste en los últimos 30 días, cómo recuerdas según el tiempo transcurrido y tus palabras más falladas. Cada respuesta se guarda en este dispositivo, así que el historial crece durante años.",
                        "Die Statistik zeigt deine Serie, Genauigkeit, Einheiten und die letzten 7 Tage. Die Karte Gedächtnis zeigt, wie viele fällige Wiederholungen du in 30 Tagen wirklich wusstest, wie gut du je nach Abstand erinnerst und deine häufigsten Fehler. Jede Antwort wird auf diesem Gerät gespeichert, der Verlauf wächst über Jahre.",
                        "Statystyki pokazują serię dni, skuteczność, liczbę sesji i ostatnie 7 dni. Karta Pamięć pokazuje, ile powtórek w terminie naprawdę zapamiętałeś w ciągu 30 dni, jak pamiętasz zależnie od odstępu i Twoje najczęstsze błędy. Każda odpowiedź zostaje na tym urządzeniu, więc historia rośnie latami.")),
            InfoTopic(id: "reminders", icon: "bell.badge.fill",
                      title: t("Reminders & daily goal",
                        "Připomínky a denní cíl",
                        "Recordatorios y meta diaria",
                        "Erinnerungen & Tagesziel",
                        "Przypomnienia i cel dzienny"),
                      body: t("Settings → Reminders: up to 3 times a day. With SRS on, the reminder tells you how many cards are waiting that day. The daily goal (minutes) shows as a bar in Statistics.",
                        "Nastavení → Připomínky: až 3 časy denně. Se zapnutým SRS připomínka napíše, kolik kartiček ten den čeká. Denní cíl (minuty) se ukazuje jako ukazatel ve Statistikách.",
                        "Ajustes → Recordatorios: hasta 3 veces al día. Con SRS activado, el recordatorio dice cuántas tarjetas esperan ese día. La meta diaria (minutos) aparece como barra en Estadísticas.",
                        "Einstellungen → Erinnerungen: bis zu 3 Uhrzeiten pro Tag. Mit SRS sagt dir die Erinnerung, wie viele Karten an dem Tag warten. Das Tagesziel (Minuten) erscheint als Balken in der Statistik.",
                        "Ustawienia → Przypomnienia: do 3 razy dziennie. Z włączonym SRS przypomnienie poda, ile kart czeka tego dnia. Cel dzienny (minuty) widać jako pasek w Statystykach.")),
            InfoTopic(id: "organize", icon: "folder.fill",
                      title: t("Folders, search & bulk edits",
                        "Složky, hledání a hromadné úpravy",
                        "Carpetas, búsqueda y edición múltiple",
                        "Ordner, Suche & Mehrfachauswahl",
                        "Foldery, wyszukiwanie i edycja zbiorcza"),
                      body: t("Folders keep collections tidy and have their own colours. Tap Select (or long-press a deck → Select), tick decks or folders, or use Select all, then Move or Delete them at once. Moving selected folders moves all their decks, which merges folders. Search finds decks by name. Long-press a deck for all its options.",
                        "Složky drží sbírky v pořádku a mají vlastní barvy. Klepněte na Vybrat (nebo podržte knihovnu → Vybrat), zaškrtněte knihovny či složky, případně Vybrat vše, a pak je najednou Přesuňte nebo Smažte. Přesunutím vybraných složek se přesunou všechny jejich knihovny, takže tak složky sloučíte. Hledání najde knihovnu podle názvu. Podržením knihovny se zobrazí všechny možnosti.",
                        "Las carpetas ordenan tus colecciones y tienen su propio color. Toca Seleccionar (o mantén pulsado un mazo → Seleccionar), marca mazos o carpetas, o usa Todo, y muévelos o bórralos a la vez. Mover carpetas seleccionadas mueve todos sus mazos, así puedes fusionar carpetas. La búsqueda encuentra mazos por nombre. Mantén pulsado un mazo para ver todas sus opciones.",
                        "Ordner halten Sammlungen übersichtlich und haben eigene Farben. Tippe auf Auswählen (oder lange auf einen Stapel → Auswählen), markiere Stapel oder Ordner oder nimm Alle, und verschiebe oder lösche sie gemeinsam. Verschiebst du ausgewählte Ordner, wandern alle ihre Stapel mit – so führst du Ordner zusammen. Die Suche findet Stapel nach Namen. Langer Druck auf einen Stapel zeigt alle Optionen.",
                        "Foldery porządkują kolekcje i mają własne kolory. Dotknij Zaznacz (albo przytrzymaj zestaw → Zaznacz), wybierz zestawy lub foldery albo Wszystkie, i przenieś lub usuń je naraz. Przeniesienie zaznaczonych folderów przenosi wszystkie ich zestawy, czyli łączy foldery. Wyszukiwanie znajduje zestawy po nazwie. Przytrzymaj zestaw, aby zobaczyć wszystkie opcje.")),
            InfoTopic(id: "share", icon: "square.and.arrow.up",
                      title: t("Pronunciation, sharing & sync",
                        "Výslovnost, sdílení a synchronizace",
                        "Pronunciación, compartir y sincronizar",
                        "Aussprache, Teilen & Sync",
                        "Wymowa, udostępnianie i synchronizacja"),
                      body: t("The speaker button reads the word aloud. Share (long-press a deck) sends it as text — the other person just imports it. Decks, folders and progress sync through iCloud between your devices with the same Apple ID.",
                        "Tlačítko reproduktoru slovo přečte nahlas. Sdílet (podržte knihovnu) ji pošle jako text — druhý ji jen naimportuje. Knihovny, složky a pokrok se synchronizují přes iCloud mezi vašimi zařízeními se stejným Apple ID.",
                        "El botón del altavoz lee la palabra en voz alta. Compartir (mantén pulsado un mazo) lo envía como texto: la otra persona solo tiene que importarlo. Mazos, carpetas y progreso se sincronizan por iCloud entre tus dispositivos con el mismo Apple ID.",
                        "Der Lautsprecher-Knopf liest das Wort vor. Teilen (langer Druck auf einen Stapel) schickt ihn als Text — die andere Person importiert ihn einfach. Stapel, Ordner und Fortschritt synchronisieren sich per iCloud zwischen deinen Geräten mit derselben Apple-ID.",
                        "Przycisk głośnika czyta słowo na głos. Udostępnij (przytrzymaj zestaw) wysyła go jako tekst — druga osoba po prostu go importuje. Zestawy, foldery i postępy synchronizują się przez iCloud między Twoimi urządzeniami z tym samym Apple ID."))
        ]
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
    private func t(_ en: String, _ cs: String, _ es: String, _ de: String, _ pl: String) -> String {
        switch self {
        case .en: return en
        case .cs: return cs
        case .es: return es
        case .de: return de
        case .pl: return pl
        }
    }
}

/// One help topic on the Info tab.
struct InfoTopic: Identifiable {
    let id: String
    let icon: String
    let title: String
    let body: String
}
