import Foundation

public struct DefaultActivityTemplate: Sendable, Identifiable {
    public let id = UUID()
    public let title: String
    public let category: String
    public let estimatedMinutes: Int

    public init(title: String, category: String, estimatedMinutes: Int) {
        self.title = title
        self.category = category
        self.estimatedMinutes = estimatedMinutes
    }
}

public struct DefaultIfThenTemplate: Sendable, Identifiable {
    public let id = UUID()
    public let triggerCondition: String
    public let actionPlan: String

    public init(triggerCondition: String, actionPlan: String) {
        self.triggerCondition = triggerCondition
        self.actionPlan = actionPlan
    }
}

public struct NeutralNotificationPreset: Sendable, Identifiable, Equatable {
    public let id: String
    public let title: String
    public let body: String

    public init(id: String, title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}

public struct AccountabilityMessageTemplate: Sendable, Identifiable {
    public let id: String
    public let label: String
    public let description: String

    public init(id: String, label: String, description: String) {
        self.id = id
        self.label = label
        self.description = description
    }

    public func buildMessage(contactName: String, streakDays: Int, totalCleanDays: Int) -> String {
        let greeting = contactName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Cześć!"
            : "Cześć \(contactName)!"
        switch id {
        case "checkin":
            return "\(greeting) Robię krótki meldunek: mam za sobą \(streakDays) dni w bieżącej serii (łącznie \(totalCleanDays) spokojnych dni). Jak u Ciebie?"
        case "sos":
            return "\(greeting) Mam dziś trudniejszy moment i czuję większe napięcie. Masz chwilę na krótką rozmowę albo napisanie kilku słów?"
        case "reset":
            return "\(greeting) Miałem dziś potknięcie, ale nie chcę się z tym zamykać. Wracam od razu do swojego planu i odzywam się, żeby utrzymać kontakt."
        default:
            return "\(greeting) Krótki meldunek z planu dnia — trzymam się swoich założeń."
        }
    }
}

public struct CBTExerciseStep: Sendable, Identifiable {
    public let id: String
    public let title: String
    public let prompt: String
    public let placeholder: String

    public init(id: String, title: String, prompt: String, placeholder: String) {
        self.id = id
        self.title = title
        self.prompt = prompt
        self.placeholder = placeholder
    }
}

public struct CBTExerciseDefinition: Sendable, Identifiable {
    public let id: String
    public let methodTag: String
    public let title: String
    public let subtitle: String
    public let durationMinutes: Int
    public let summaryExplanation: String
    public let steps: [CBTExerciseStep]

    public init(
        id: String,
        methodTag: String,
        title: String,
        subtitle: String,
        durationMinutes: Int,
        summaryExplanation: String,
        steps: [CBTExerciseStep]
    ) {
        self.id = id
        self.methodTag = methodTag
        self.title = title
        self.subtitle = subtitle
        self.durationMinutes = durationMinutes
        self.summaryExplanation = summaryExplanation
        self.steps = steps
    }
}

public enum CBTContentLibrary {
    public static let defaultTriggers: [String] = [
        "Stres",
        "Nuda",
        "Samotność",
        "Zmęczenie",
        "Późna pora",
        "Media społecznościowe",
        "Złość / Frustracja",
        "Bezsenność",
        "Lęk / Niepokój",
        "Praca bez przerw"
    ]

    public static let defaultActivities: [DefaultActivityTemplate] = [
        DefaultActivityTemplate(title: "Zostaw telefon w innym pokoju na 15 minut", category: "Środowisko", estimatedMinutes: 15),
        DefaultActivityTemplate(title: "Przemyj twarz zimną wodą lub weź chłodny prysznic", category: "Ciało", estimatedMinutes: 5),
        DefaultActivityTemplate(title: "Wyjdź na szybki 10-minutowy spacer bez telefonu", category: "Ruch", estimatedMinutes: 10),
        DefaultActivityTemplate(title: "Zrób 20 pompek lub przysiadów", category: "Ruch", estimatedMinutes: 3),
        DefaultActivityTemplate(title: "Napisz do znajomego lub zadzwoń w zwykłej sprawie", category: "Kontakt", estimatedMinutes: 10),
        DefaultActivityTemplate(title: "Zrób herbatę i usiądź z książką w pokoju dziennym", category: "Uwaga", estimatedMinutes: 15),
        DefaultActivityTemplate(title: "Posprzątaj biurko albo zrób szybkie zadanie domowe", category: "Uwaga", estimatedMinutes: 10),
        DefaultActivityTemplate(title: "Przejdź 3 minuty ćwiczenia oddechowego", category: "Oddech", estimatedMinutes: 3)
    ]

    public static let defaultIfThenTemplates: [DefaultIfThenTemplate] = [
        DefaultIfThenTemplate(
            triggerCondition: "jest po 22:30 i czuję zmęczenie lub nudę",
            actionPlan: "odkładam telefon na ładowarkę poza sypialnią i sięgam po książkę"
        ),
        DefaultIfThenTemplate(
            triggerCondition: "łapię się na bezmyślnym przewijaniu social mediów",
            actionPlan: "zamykam aplikację, wstaję od razu z miejsca i piję szklankę wody"
        ),
        DefaultIfThenTemplate(
            triggerCondition: "pojawia się silny stres po pracy lub konflikcie",
            actionPlan: "włączam 10-minutowy timer w aplikacji i robię serię głębokich wydechów"
        ),
        DefaultIfThenTemplate(
            triggerCondition: "jestem sam w mieszkaniu i rośnie napięcie",
            actionPlan: "wychodzę na zewnątrz na 15 minut lub dzwonię do bliskiej osoby"
        )
    ]

    public static let neutralNotificationPresets: [NeutralNotificationPreset] = [
        NeutralNotificationPreset(
            id: "evening_note",
            title: "Wieczorna notatka",
            body: "Chwila na krótki zapis dzisiejszego dnia."
        ),
        NeutralNotificationPreset(
            id: "daily_summary",
            title: "Podsumowanie dnia",
            body: "Otwórz dziennik i zaznacz swój dzisiejszy stan."
        ),
        NeutralNotificationPreset(
            id: "sleep_reminder",
            title: "Plan wieczorny",
            body: "Czas wyciszyć ekran i zapisać krótką refleksję."
        )
    ]

    public static let accountabilityTemplates: [AccountabilityMessageTemplate] = [
        AccountabilityMessageTemplate(
            id: "checkin",
            label: "Zwykły meldunek",
            description: "Krótka informacja o bieżącym postępie."
        ),
        AccountabilityMessageTemplate(
            id: "sos",
            label: "Prośba o rozmowę (trudny moment)",
            description: "Neutralny sygnał, że przyda się krótki kontakt."
        ),
        AccountabilityMessageTemplate(
            id: "reset",
            label: "Meldunek po potknięciu",
            description: "Otwarta wiadomość bez izolowania się i wstydu."
        )
    ]

    public static let exercises: [CBTExerciseDefinition] = [
        CBTExerciseDefinition(
            id: "halt_scan",
            methodTag: "CBT · HALT",
            title: "Szybki skan HALT",
            subtitle: "Sprawdź, czy za impulsem stoi niezaspokojona potrzeba.",
            durationMinutes: 3,
            summaryExplanation: "Chęć ucieczki w bodźce bardzo często maskuje zmęczenie fizyczne, głód, złość lub samotność (Hungry, Angry, Lonely, Tired).",
            steps: [
                CBTExerciseStep(
                    id: "halt_body",
                    title: "1. Ciało (głód i zmęczenie)",
                    prompt: "Czy jadłeś w ciągu ostatnich godzin i ile dziś spałeś? Co ciało teraz sygnalizuje?",
                    placeholder: "Np. spałem 5 godzin, od popołudnia czuję ciężką głowę..."
                ),
                CBTExerciseStep(
                    id: "halt_emotion",
                    title: "2. Emocje (złość i samotność)",
                    prompt: "Czy coś Cię dziś sfrustrowało albo czujesz brak kontaktu z ludźmi?",
                    placeholder: "Np. napięcie po spotkaniu, brak rozmowy od rana..."
                ),
                CBTExerciseStep(
                    id: "halt_need",
                    title: "3. Realna potrzeba",
                    prompt: "Jaką jedną małą rzeczą możesz odpowiedzieć bezpośrednio na tę potrzebę w ciągu 10 minut?",
                    placeholder: "Np. zjem kolację, wyjdę na krótki spacer, pójdę spać o 22:30..."
                )
            ]
        ),
        CBTExerciseDefinition(
            id: "act_defusion",
            methodTag: "ACT · Defuzja",
            title: "Dystans do myśli automatycznej",
            subtitle: "Zauważ myśl jako zdanie w głowie, a nie rozkaz.",
            durationMinutes: 4,
            summaryExplanation: "W terapii ACT oddzielamy siebie od automatycznej myśli. Zdanie „muszę sobie ulżyć” staje się tylko komunikatem umysłu, któremu nie musisz ulegać.",
            steps: [
                CBTExerciseStep(
                    id: "def_thought",
                    title: "1. Nazwij myśl",
                    prompt: "Jaką dokładnie myśl teraz słyszysz, która popycha Cię w stronę nawyku?",
                    placeholder: "Np. 'Tylko na 5 minut', 'Zasłużyłem na odpoczynek', 'I tak nie wytrzymam'..."
                ),
                CBTExerciseStep(
                    id: "def_reframe",
                    title: "2. Dodaj dystans",
                    prompt: "Przepisz ją zaczynając od: „Zauważam u siebie myśl, że...”. Co się zmienia, gdy tak na nią patrzysz?",
                    placeholder: "Zauważam u siebie myśl, że potrzebuję natychmiastowej ulgi..."
                ),
                CBTExerciseStep(
                    id: "def_action",
                    title: "3. Krok zgodny z wartościami",
                    prompt: "Co zrobiłaby teraz osoba, którą chcesz być jutro rano?",
                    placeholder: "Odkładam telefon i idę umyć zęby / włączam tryb nocny..."
                )
            ]
        ),
        CBTExerciseDefinition(
            id: "cbt_thought_record",
            methodTag: "CBT · Restrukturyzacja",
            title: "Przerwanie spirali wstydu",
            subtitle: "Po trudniejszym dniu lub potknięciu bez samokrytyki.",
            durationMinutes: 5,
            summaryExplanation: "Wstyd i myślenie „wszystko stracone” (efekt złamania abstynencji) napędzają kolejne potknięcia. Faktyczna analiza przywraca sprawczość.",
            steps: [
                CBTExerciseStep(
                    id: "shame_auto",
                    title: "1. Krytyczna myśl",
                    prompt: "Co surowego mówisz sobie w trudnym momencie? (np. 'Jestem beznadziejny', 'Wszystko na nic')",
                    placeholder: "Np. 'Znowu zepsułem, nie ma sensu zaczynać od nowa'..."
                ),
                CBTExerciseStep(
                    id: "shame_facts",
                    title: "2. Fakty zamiast etykiet",
                    prompt: "Jakie są fakty? (np. ile czystych dni nadal masz w historii, jaka była konkretna sekwencja zdarzeń?)",
                    placeholder: "Np. miałem 11 czystych dni, a potknięcie zaczęło się od zmęczenia po północy..."
                ),
                CBTExerciseStep(
                    id: "shame_plan",
                    title: "3. Jedna korekta na przyszłość",
                    prompt: "Co zmienisz w środowisku lub planie na kolejny raz w tej samej sytuacji?",
                    placeholder: "Np. ustawię tryb 'Nie przeszkadzać' o 22:00 i ładowarkę w kuchni..."
                )
            ]
        ),
        CBTExerciseDefinition(
            id: "act_values",
            methodTag: "ACT · Wartości",
            title: "Kompas wartości",
            subtitle: "Przypomnij sobie, po co robisz miejsce w życiu.",
            durationMinutes: 4,
            summaryExplanation: "Trwała zmiana nie opiera się wyłącznie na unikaniu, lecz na budowaniu życia, które jest dla Ciebie ważne: relacji, energii, koncentracji i szacunku do siebie.",
            steps: [
                CBTExerciseStep(
                    id: "val_area",
                    title: "1. Ważny obszar",
                    prompt: "Który obszar życia najbardziej zyskuje, gdy ograniczasz nawyk? (relacje, energia, praca, spokój)",
                    placeholder: "Np. obecność w rozmowach i spokojniejszy sen..."
                ),
                CBTExerciseStep(
                    id: "val_tomorrow",
                    title: "2. Jutrzejszy poranek",
                    prompt: "Jak chcesz się czuć jutro o 8:00 rano i co chcesz wtedy zrobić?",
                    placeholder: "Chcę obudzić się wyspany, bez poczucia straconej nocy..."
                )
            ]
        )
    ]
}
