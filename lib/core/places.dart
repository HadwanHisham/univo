/// IIUM kulliyyahs and mahallahs a post can be tagged with, so students can
/// find "lost near Mahallah Ali" or "KICT questions" quickly.
///
/// The [Place.id] is what is stored in Firestore and checked by the security
/// rules (`validPlace` in firestore.rules), so ids must never change once in
/// use. Labels can be edited freely.
enum PlaceKind { kulliyyah, mahallah }

class Place {
  const Place(this.id, this.short, this.name, this.kind);

  final String id;

  /// What a tag shows: "KICT", "Mahallah Ali".
  final String short;

  /// The full name, shown when picking.
  final String name;
  final PlaceKind kind;

  bool get isMahallah => kind == PlaceKind.mahallah;
}

abstract final class Places {
  static const kulliyyahs = <Place>[
    Place('kict', 'KICT', 'Information & Communication Technology',
        PlaceKind.kulliyyah),
    Place('kenms', 'KENMS', 'Economics & Management Sciences',
        PlaceKind.kulliyyah),
    Place('aikol', 'AIKOL', 'Ahmad Ibrahim Kulliyyah of Laws',
        PlaceKind.kulliyyah),
    Place('kirkhs', 'KIRKHS', 'Islamic Revealed Knowledge & Human Sciences',
        PlaceKind.kulliyyah),
    Place('koe', 'KOE', 'Engineering', PlaceKind.kulliyyah),
    Place('kaed', 'KAED', 'Architecture & Environmental Design',
        PlaceKind.kulliyyah),
    Place('koed', 'KOED', 'Education', PlaceKind.kulliyyah),
    Place('klm', 'KLM', 'Languages & Management', PlaceKind.kulliyyah),
    Place('kos', 'KOS', 'Science', PlaceKind.kulliyyah),
    Place('kom', 'KOM', 'Medicine', PlaceKind.kulliyyah),
    Place('kod', 'KOD', 'Dentistry', PlaceKind.kulliyyah),
    Place('kop', 'KOP', 'Pharmacy', PlaceKind.kulliyyah),
    Place('kon', 'KON', 'Nursing', PlaceKind.kulliyyah),
    Place('kahs', 'KAHS', 'Allied Health Sciences', PlaceKind.kulliyyah),
    Place('cfs', 'CFS', 'Centre for Foundation Studies', PlaceKind.kulliyyah),
  ];

  static const mahallahs = <Place>[
    Place('m_ali', 'Mahallah Ali', 'Brothers', PlaceKind.mahallah),
    Place('m_bilal', 'Mahallah Bilal', 'Brothers', PlaceKind.mahallah),
    Place('m_faruq', 'Mahallah Faruq', 'Brothers', PlaceKind.mahallah),
    Place('m_siddiq', 'Mahallah Siddiq', 'Brothers', PlaceKind.mahallah),
    Place('m_uthman', 'Mahallah Uthman', 'Brothers', PlaceKind.mahallah),
    Place('m_zubair', 'Mahallah Zubair', 'Brothers', PlaceKind.mahallah),
    Place('m_aminah', 'Mahallah Aminah', 'Sisters', PlaceKind.mahallah),
    Place('m_asiah', 'Mahallah Asiah', 'Sisters', PlaceKind.mahallah),
    Place('m_asma', "Mahallah Asma'", 'Sisters', PlaceKind.mahallah),
    Place('m_hafsa', 'Mahallah Hafsa', 'Sisters', PlaceKind.mahallah),
    Place('m_halimah', 'Mahallah Halimah', 'Sisters', PlaceKind.mahallah),
    Place('m_maryam', 'Mahallah Maryam', 'Sisters', PlaceKind.mahallah),
    Place('m_nusaibah', 'Mahallah Nusaibah', 'Sisters', PlaceKind.mahallah),
    Place('m_ruqayyah', 'Mahallah Ruqayyah', 'Sisters', PlaceKind.mahallah),
    Place('m_safiyyah', 'Mahallah Safiyyah', 'Sisters', PlaceKind.mahallah),
    Place('m_sumayyah', 'Mahallah Sumayyah', 'Sisters', PlaceKind.mahallah),
  ];

  static const all = [...kulliyyahs, ...mahallahs];

  /// The place for a stored id, or null (no tag, or an id from a newer app).
  static Place? byId(String? id) {
    for (final place in all) {
      if (place.id == id) return place;
    }
    return null;
  }
}
