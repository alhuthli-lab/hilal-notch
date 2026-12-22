//
//  Adhkar.swift
//  boringNotch
//
//  Quran text: Tanzil "simple" edition. Hadith text: the collections named in `source`.
//  The morning form of "mulk" replaces night with day, as the narration itself directs.
//

import Foundation

struct Dhikr: Identifiable {
    let id: String
    let text: String
    let count: Int
    private let sourceName: LocalizedStringResource

    var source: String { String(localized: sourceName) }

    init(id: String, text: String, count: Int, source: LocalizedStringResource) {
        self.id = id
        self.text = text
        self.count = count
        self.sourceName = source
    }
}

enum AdhkarCategory: String, CaseIterable, Identifiable {
    case morning, evening, afterPrayer, tasbih

    var id: String { rawValue }

    var name: String {
        switch self {
        case .morning: return String(localized: "Morning")
        case .evening: return String(localized: "Evening")
        case .afterPrayer: return String(localized: "After prayer")
        case .tasbih: return String(localized: "Tasbih")
        }
    }

    /// Empty for the free counter.
    var adhkar: [Dhikr] {
        switch self {
        case .morning: return Self.morningAdhkar
        case .evening: return Self.eveningAdhkar
        case .afterPrayer: return Self.afterPrayerAdhkar
        case .tasbih: return []
        }
    }

    static func suggested(hour: Int) -> AdhkarCategory {
        (3..<15).contains(hour) ? .morning : .evening
    }

    static let tasbihPhrases: [String] = [
        "سُبْحَانَ اللَّهِ",
        "الْحَمْدُ لِلَّهِ",
        "اللَّهُ أَكْبَرُ",
        "لاَ إِلَهَ إِلاَّ اللَّهُ",
        "أَسْتَغْفِرُ اللَّهَ",
        "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ",
    ]

    private static let morningAdhkar: [Dhikr] = [
        Dhikr(id: "morning.ikhlas", text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nقُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "morning.falaq", text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nقُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِنْ شَرِّ مَا خَلَقَ ۝ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "morning.nas", text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nقُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "morning.mulk", text: "أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذَا الْيَوْمِ وَخَيْرَ مَا بَعْدَهُ وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذَا الْيَوْمِ وَشَرِّ مَا بَعْدَهُ رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ", count: 1, source: "Sahih Muslim"),
        Dhikr(id: "morning.bika", text: "اللَّهُمَّ بِكَ أَصْبَحْنَا وَبِكَ أَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ", count: 1, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "morning.sayyid", text: "اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ", count: 1, source: "Sahih al-Bukhari"),
        Dhikr(id: "morning.bismillah", text: "بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "morning.adada", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ عَدَدَ خَلْقِهِ وَرِضَا نَفْسِهِ وَزِنَةَ عَرْشِهِ وَمِدَادَ كَلِمَاتِهِ", count: 3, source: "Sahih Muslim"),
        Dhikr(id: "morning.tahlil", text: "لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 100, source: "Al-Bukhari and Muslim"),
        Dhikr(id: "morning.subhan", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", count: 100, source: "Sahih Muslim"),
    ]

    private static let eveningAdhkar: [Dhikr] = [
        Dhikr(id: "evening.ikhlas", text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nقُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ ۝ لَمْ يَلِدْ وَلَمْ يُولَدْ ۝ وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "evening.falaq", text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nقُلْ أَعُوذُ بِرَبِّ الْفَلَقِ ۝ مِنْ شَرِّ مَا خَلَقَ ۝ وَمِنْ شَرِّ غَاسِقٍ إِذَا وَقَبَ ۝ وَمِنْ شَرِّ النَّفَّاثَاتِ فِي الْعُقَدِ ۝ وَمِنْ شَرِّ حَاسِدٍ إِذَا حَسَدَ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "evening.nas", text: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\nقُلْ أَعُوذُ بِرَبِّ النَّاسِ ۝ مَلِكِ النَّاسِ ۝ إِلَٰهِ النَّاسِ ۝ مِنْ شَرِّ الْوَسْوَاسِ الْخَنَّاسِ ۝ الَّذِي يُوَسْوِسُ فِي صُدُورِ النَّاسِ ۝ مِنَ الْجِنَّةِ وَالنَّاسِ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "evening.mulk", text: "أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ وَالْحَمْدُ لِلَّهِ لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ رَبِّ أَسْأَلُكَ خَيْرَ مَا فِي هَذِهِ اللَّيْلَةِ وَخَيْرَ مَا بَعْدَهَا وَأَعُوذُ بِكَ مِنْ شَرِّ مَا فِي هَذِهِ اللَّيْلَةِ وَشَرِّ مَا بَعْدَهَا رَبِّ أَعُوذُ بِكَ مِنَ الْكَسَلِ وَسُوءِ الْكِبَرِ رَبِّ أَعُوذُ بِكَ مِنْ عَذَابٍ فِي النَّارِ وَعَذَابٍ فِي الْقَبْرِ", count: 1, source: "Sahih Muslim"),
        Dhikr(id: "evening.bika", text: "اللَّهُمَّ بِكَ أَمْسَيْنَا وَبِكَ نَحْيَا وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ", count: 1, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "evening.sayyid", text: "اللَّهُمَّ أَنْتَ رَبِّي، لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ وَأَبُوءُ لَكَ بِذَنْبِي، فَاغْفِرْ لِي، فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ", count: 1, source: "Sahih al-Bukhari"),
        Dhikr(id: "evening.bismillah", text: "بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ", count: 3, source: "Abu Dawud and at-Tirmidhi"),
        Dhikr(id: "evening.kalimat", text: "أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ", count: 1, source: "Sahih Muslim"),
        Dhikr(id: "evening.subhan", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", count: 100, source: "Sahih Muslim"),
    ]

    private static let afterPrayerAdhkar: [Dhikr] = [
        Dhikr(id: "afterPrayer.istighfar", text: "أَسْتَغْفِرُ اللَّهَ", count: 3, source: "Sahih Muslim"),
        Dhikr(id: "afterPrayer.salam", text: "اللَّهُمَّ أَنْتَ السَّلاَمُ وَمِنْكَ السَّلاَمُ تَبَارَكْتَ ذَا الْجَلاَلِ وَالإِكْرَامِ", count: 1, source: "Sahih Muslim"),
        Dhikr(id: "afterPrayer.tasbih", text: "سُبْحَانَ اللَّهِ", count: 33, source: "Sahih Muslim"),
        Dhikr(id: "afterPrayer.tahmid", text: "الْحَمْدُ لِلَّهِ", count: 33, source: "Sahih Muslim"),
        Dhikr(id: "afterPrayer.takbir", text: "اللَّهُ أَكْبَرُ", count: 33, source: "Sahih Muslim"),
        Dhikr(id: "afterPrayer.tahlil", text: "لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ", count: 1, source: "Sahih Muslim"),
        Dhikr(id: "afterPrayer.kursi", text: "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ ۗ مَنْ ذَا الَّذِي يَشْفَعُ عِنْدَهُ إِلَّا بِإِذْنِهِ ۚ يَعْلَمُ مَا بَيْنَ أَيْدِيهِمْ وَمَا خَلْفَهُمْ ۖ وَلَا يُحِيطُونَ بِشَيْءٍ مِنْ عِلْمِهِ إِلَّا بِمَا شَاءَ ۚ وَسِعَ كُرْسِيُّهُ السَّمَاوَاتِ وَالْأَرْضَ ۖ وَلَا يَئُودُهُ حِفْظُهُمَا ۚ وَهُوَ الْعَلِيُّ الْعَظِيمُ", count: 1, source: "An-Nasa’i, al-Sunan al-Kubra"),
    ]
}
