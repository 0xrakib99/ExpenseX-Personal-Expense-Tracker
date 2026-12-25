import '../models/models.dart';

/// Result of parsing one spoken sentence into a transaction draft.
/// Pure Dart: no Flutter, no plugins, fully unit-testable.
class VoiceParseResult {
  const VoiceParseResult({
    required this.heardText,
    required this.title,
    required this.amountMinor,
    required this.type,
    required this.categoryId,
  });
  final String heardText;
  final String title;

  /// Amount in minor units (poisha), null when no amount was heard.
  final int? amountMinor;
  final TxType type;
  final String categoryId;
  bool get hasAmount => amountMinor != null && amountMinor! > 0;
}

const _bnDigits = '০১২৩৪৫৬৭৮৯';

String normalizeDigits(String s) {
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = _bnDigits.indexOf(ch);
    b.write(i >= 0 ? '$i' : ch);
  }
  return b.toString();
}

const _multipliers = <String, double>{
  'হাজার': 1000,
  'hazar': 1000,
  'thousand': 1000,
  'শত': 100,
  'শো': 100,
  'hundred': 100,
  'লাখ': 100000,
  'লক্ষ': 100000,
  'lakh': 100000,
  'lac': 100000,
  'কোটি': 10000000,
  'crore': 10000000,
  'million': 1000000,
  'মিলিয়ন': 1000000,
};

const _numberWords = <String, double>{
  'এক': 1,
  'দুই': 2,
  'তিন': 3,
  'চার': 4,
  'পাঁচ': 5,
  'ছয়': 6,
  'সাত': 7,
  'আট': 8,
  'নয়': 9,
  'দশ': 10,
  'এগারো': 11,
  'বারো': 12,
  'তেরো': 13,
  'চৌদ্দ': 14,
  'পনেরো': 15,
  'ষোলো': 16,
  'সতেরো': 17,
  'আঠারো': 18,
  'উনিশ': 19,
  'বিশ': 20,
  'ত্রিশ': 30,
  'চল্লিশ': 40,
  'পঞ্চাশ': 50,
  'ষাট': 60,
  'সত্তর': 70,
  'আশি': 80,
  'নব্বই': 90,
  'one': 1,
  'two': 2,
  'three': 3,
  'four': 4,
  'five': 5,
  'six': 6,
  'seven': 7,
  'eight': 8,
  'nine': 9,
  'ten': 10,
  'eleven': 11,
  'twelve': 12,
  'thirteen': 13,
  'fourteen': 14,
  'fifteen': 15,
  'sixteen': 16,
  'seventeen': 17,
  'eighteen': 18,
  'nineteen': 19,
  'twenty': 20,
  'thirty': 30,
  'forty': 40,
  'fifty': 50,
  'sixty': 60,
  'seventy': 70,
  'eighty': 80,
  'ninety': 90,
};

/// Category keyword table, most specific first. English keywords match on
/// word boundaries (so "bus" does not fire inside "business"); Bangla
/// keywords match as substrings so suffixes still match.
const _categoryKeywords = <String, List<String>>{
  'salary': ['বেতন', 'salary', 'wage'],
  'transport': [
    'বাস',
    'রিকশা',
    'রিক্সা',
    'ভাড়া',
    'যাতায়াত',
    'ট্রেন',
    'মেট্রো',
    'ট্যাক্সি',
    'পাঠাও',
    'সিএনজি',
    'অটো',
    'bus',
    'rickshaw',
    'fare',
    'transport',
    'train',
    'metro',
    'taxi',
    'uber',
    'pathao',
    'cng',
    'fuel',
    'petrol',
    'তেলের দাম',
  ],
  'health': [
    'ওষুধ',
    'ঔষধ',
    'ডাক্তার',
    'হাসপাতাল',
    'ফার্মেসি',
    'চিকিৎসা',
    'স্বাস্থ্য',
    'medicine',
    'doctor',
    'hospital',
    'pharmacy',
    'health',
    'clinic',
  ],
  'education': [
    'বই',
    'শিক্ষা',
    'স্কুল',
    'কলেজ',
    'টিউশন',
    'কোর্স',
    'ভর্তি',
    'পরীক্ষা',
    'book',
    'education',
    'school',
    'college',
    'tuition',
    'course',
    'exam',
  ],
  'bills': [
    'বিল',
    'বিদ্যুৎ',
    'ইন্টারনেট',
    'রিচার্জ',
    'মোবাইল',
    'গ্যাস বিল',
    'bill',
    'bills',
    'electricity',
    'internet',
    'recharge',
    'wifi',
    'utility',
  ],
  'entertainment': [
    'বিনোদন',
    'সিনেমা',
    'গেম',
    'মুভি',
    'entertainment',
    'movie',
    'cinema',
    'game',
    'netflix',
  ],
  'business': ['ব্যবসা', 'business', 'অফিস', 'office'],
  'food': [
    'আলু',
    'বাজার',
    'খাবার',
    'মুদি',
    'চাল',
    'ডাল',
    'মাছ',
    'মাংস',
    'সবজি',
    'ফল',
    'দুধ',
    'ডিম',
    'রুটি',
    'ভাত',
    'নাস্তা',
    'রেস্টুরেন্ট',
    'পেঁয়াজ',
    'টমেটো',
    'মুরগি',
    'কফি',
    'চা',
    'তেল',
    'লবণ',
    'চিনি',
    'আটা',
    'ময়দা',
    'food',
    'bazar',
    'grocery',
    'groceries',
    'rice',
    'egg',
    'milk',
    'fish',
    'meat',
    'vegetable',
    'fruit',
    'potato',
    'onion',
    'tomato',
    'chicken',
    'restaurant',
    'lunch',
    'dinner',
    'breakfast',
    'coffee',
    'tea',
    'snack',
  ],
  'shopping': [
    'কেনাকাটা',
    'জামা',
    'কাপড়',
    'প্যান্ট',
    'জুতা',
    'শার্ট',
    'পোশাক',
    'shopping',
    'shirt',
    'pant',
    'shoes',
    'dress',
    'clothes',
    'cloth',
  ],
};

const _incomeWords = [
  'বেতন',
  'salary',
  'আয়',
  'income',
  'পেলাম',
  'পেয়েছি',
  'পাওয়া',
  'received',
  'earning',
  'earnings',
  'উপার্জন',
  'বোনাস',
  'bonus',
  'লাভ',
  'profit',
  'বিক্রি',
  'sold',
  'জমা হলো',
  'credited',
];
const _paidWords = ['দিলাম', 'দিয়েছি', 'paid', 'pay করলাম'];

bool _containsKeyword(String lower, String keyword) {
  if (RegExp(r'^[a-z ]+$').hasMatch(keyword)) {
    return RegExp('\\b${RegExp.escape(keyword)}\\b').hasMatch(lower);
  }
  return lower.contains(keyword);
}

class _AmountHit {
  _AmountHit(this.value, this.start, this.end, this.score);
  final double value;
  final int start;
  final int end;
  final int score;
}

/// Parse a spoken sentence such as "আলু ৫০ টাকা", "bus fare 30 taka" or
/// "বেতন ৫০০০ টাকা পেলাম" into a transaction draft.
VoiceParseResult parseVoiceExpense(String input) {
  final heard = input.trim();
  final normalized = normalizeDigits(heard);
  final lower = normalized.toLowerCase();

  // --- amount -----------------------------------------------------------
  final hits = <_AmountHit>[];
  final numRe = RegExp(r'\d[\d,]*(?:\.\d+)?');
  for (final m in numRe.allMatches(lower)) {
    final base = double.tryParse(m.group(0)!.replaceAll(',', ''));
    if (base == null || base <= 0) continue;
    var value = base;
    var end = m.end;
    var score = 0;
    final rest = lower.substring(m.end);
    final mult = RegExp(r'^\s*([a-z\u0980-\u09FF]+)').firstMatch(rest);
    if (mult != null && _multipliers.containsKey(mult.group(1))) {
      value = base * _multipliers[mult.group(1)]!;
      end = m.end + mult.end;
      score += 3;
    }
    final tail = lower.substring(end, (end + 14).clamp(0, lower.length));
    if (RegExp(r'^\s*(টাকা|taka|tk\b|bdt|৳)').hasMatch(tail)) score += 5;
    final headStart = (m.start - 4).clamp(0, lower.length);
    if (lower.substring(headStart, m.start).contains('৳')) score += 5;
    hits.add(_AmountHit(value, m.start, end, score));
  }
  if (hits.isEmpty) {
    // Number words: "পাঁচ হাজার", "five thousand", "fifty taka".
    final wordRe = RegExp(r'[a-z\u0980-\u09FF]+');
    final words = wordRe.allMatches(lower).toList();
    for (var i = 0; i < words.length; i++) {
      final w = words[i].group(0)!;
      if (_numberWords.containsKey(w)) {
        var value = _numberWords[w]!;
        var end = words[i].end;
        if (i + 1 < words.length &&
            _multipliers.containsKey(words[i + 1].group(0))) {
          value *= _multipliers[words[i + 1].group(0)]!;
          end = words[i + 1].end;
        }
        hits.add(_AmountHit(value, words[i].start, end, 2));
        break;
      }
      if (_multipliers.containsKey(w)) {
        // Bare multiplier: "হাজার টাকা" = 1000.
        hits.add(_AmountHit(_multipliers[w]!, words[i].start, words[i].end, 1));
        break;
      }
    }
  }
  hits.sort(
    (a, b) =>
        b.score != a.score ? b.score - a.score : b.value.compareTo(a.value),
  );
  final hit = hits.isEmpty ? null : hits.first;

  // --- category ---------------------------------------------------------
  var categoryId = 'other';
  for (final entry in _categoryKeywords.entries) {
    if (entry.value.any((k) => _containsKeyword(lower, k))) {
      categoryId = entry.key;
      break;
    }
  }

  // --- income vs expense ------------------------------------------------
  final paid = _paidWords.any((k) => _containsKeyword(lower, k));
  final income =
      !paid &&
      (categoryId == 'salary' ||
          _incomeWords.any((k) => _containsKeyword(lower, k)));
  final type = income ? TxType.income : TxType.expense;

  // --- title: heard text minus amount, currency and filler verbs --------
  var title = normalized;
  if (hit != null) {
    title = '${title.substring(0, hit.start)} ${title.substring(hit.end)}';
  }
  title = title
      .replaceAll(RegExp(r'৳'), ' ')
      .replaceAll(
        RegExp(r'\b(taka|tk|bdt|received)\b', caseSensitive: false),
        ' ',
      )
      .replaceAll(
        RegExp(r'(টাকা|পেলাম|পেয়েছি|খরচ করলাম|খরচ|কিনলাম|দিলাম|করলাম)'),
        ' ',
      )
      .replaceAll(RegExp(r'[.,;:!?।]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  return VoiceParseResult(
    heardText: heard,
    title: title,
    amountMinor: hit == null ? null : (hit.value * 100).round(),
    type: type,
    categoryId: categoryId,
  );
}
