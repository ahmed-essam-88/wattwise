/// Data origin of every number in WATTWISE. Never mixed without a label.
enum Src { measured, estimate, prediction, simulation, bill }

String srcKey(Src s) => switch (s) {
      Src.measured => 'src_measured',
      Src.estimate => 'src_estimate',
      Src.prediction => 'src_prediction',
      Src.simulation => 'src_simulation',
      Src.bill => 'src_bill',
    };

const kCategories = [
  'cat_ac', 'cat_fridge', 'cat_freezer', 'cat_tv', 'cat_washer', 'cat_dryer',
  'cat_fan', 'cat_light', 'cat_computer', 'cat_laptop', 'cat_heater',
  'cat_dishwasher', 'cat_microwave', 'cat_oven', 'cat_other',
];

class Appliance {
  String id;
  String name;
  String category; // cat_* key
  String maker, model, room, notes;
  double watts; // rated power label, not a measurement
  int qty;
  double hoursPerDay;
  int daysPerWeek;
  double standbyWatts;
  bool active;
  String source; // 'manual' | 'library' (library = typical estimate)
  Appliance({
    required this.id,
    required this.name,
    required this.category,
    this.maker = '',
    this.model = '',
    this.room = '',
    this.notes = '',
    required this.watts,
    this.qty = 1,
    required this.hoursPerDay,
    this.daysPerWeek = 7,
    this.standbyWatts = 0,
    this.active = true,
    this.source = 'manual',
  });

  Map<String, dynamic> toMap() => {
        'id': id, 'name': name, 'category': category, 'maker': maker,
        'model': model, 'room': room, 'notes': notes, 'watts': watts,
        'qty': qty, 'hoursPerDay': hoursPerDay, 'daysPerWeek': daysPerWeek,
        'standbyWatts': standbyWatts, 'active': active, 'source': source,
      };
  factory Appliance.fromMap(Map m) => Appliance(
        id: m['id'], name: m['name'], category: m['category'],
        maker: m['maker'] ?? '', model: m['model'] ?? '', room: m['room'] ?? '',
        notes: m['notes'] ?? '', watts: (m['watts'] as num).toDouble(),
        qty: m['qty'] ?? 1, hoursPerDay: (m['hoursPerDay'] as num).toDouble(),
        daysPerWeek: m['daysPerWeek'] ?? 7,
        standbyWatts: (m['standbyWatts'] as num? ?? 0).toDouble(),
        active: m['active'] ?? true, source: m['source'] ?? 'manual',
      );
}

class Bill {
  String id;
  DateTime periodStart, periodEnd;
  double prevReading, currReading, kwh, amount;
  String currency, note;
  String source; // 'manual' | 'ocr'
  Bill({
    required this.id,
    required this.periodStart,
    required this.periodEnd,
    this.prevReading = 0,
    this.currReading = 0,
    required this.kwh,
    required this.amount,
    this.currency = 'EGP',
    this.note = '',
    this.source = 'manual',
  });
  Map<String, dynamic> toMap() => {
        'id': id, 'periodStart': periodStart.toIso8601String(),
        'periodEnd': periodEnd.toIso8601String(), 'prevReading': prevReading,
        'currReading': currReading, 'kwh': kwh, 'amount': amount,
        'currency': currency, 'note': note, 'source': source,
      };
  factory Bill.fromMap(Map m) => Bill(
        id: m['id'], periodStart: DateTime.parse(m['periodStart']),
        periodEnd: DateTime.parse(m['periodEnd']),
        prevReading: (m['prevReading'] as num? ?? 0).toDouble(),
        currReading: (m['currReading'] as num? ?? 0).toDouble(),
        kwh: (m['kwh'] as num).toDouble(),
        amount: (m['amount'] as num).toDouble(),
        currency: m['currency'] ?? 'EGP', note: m['note'] ?? '',
        source: m['source'] ?? 'manual',
      );
}

class Reading {
  String id;
  DateTime date;
  double value; // meter kWh, user-entered = measured
  Reading({required this.id, required this.date, required this.value});
  Map<String, dynamic> toMap() =>
      {'id': id, 'date': date.toIso8601String(), 'value': value};
  factory Reading.fromMap(Map m) => Reading(
      id: m['id'], date: DateTime.parse(m['date']),
      value: (m['value'] as num).toDouble());
}

class TariffTier {
  double from, to; // kWh bracket, to = -1 means open-ended
  double price;
  TariffTier(this.from, this.to, this.price);
  Map<String, dynamic> toMap() => {'from': from, 'to': to, 'price': price};
  factory TariffTier.fromMap(Map m) => TariffTier(
      (m['from'] as num).toDouble(), (m['to'] as num).toDouble(),
      (m['price'] as num).toDouble());
}

class SavingsGoal {
  String id; // 'budget' | 'target'
  double value;
  SavingsGoal(this.id, this.value);
  Map<String, dynamic> toMap() => {'id': id, 'value': value};
  factory SavingsGoal.fromMap(Map m) =>
      SavingsGoal(m['id'], (m['value'] as num).toDouble());
}

class Challenge {
  String key;
  int progress, target;
  bool done;
  DateTime? doneAt;
  Challenge(this.key, this.target, {this.progress = 0, this.done = false, this.doneAt});
  Map<String, dynamic> toMap() => {
        'key': key, 'progress': progress, 'target': target,
        'done': done ?? false, 'doneAt': doneAt?.toIso8601String(),
      };
  factory Challenge.fromMap(Map m) => Challenge(m['key'], m['target'],
      progress: m['progress'] ?? 0, done: m['done'] ?? false,
      doneAt: m['doneAt'] != null ? DateTime.parse(m['doneAt']) : null);
}
