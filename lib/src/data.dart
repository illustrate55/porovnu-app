import 'dart:convert';
import 'dart:math';

class Member {
  const Member({
    required this.id,
    required this.name,
    this.phone = '',
    this.bank = '',
  });

  final String id;
  final String name;
  final String phone;
  final String bank;

  Map<String, Object> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'bank': bank,
      };

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'] as String,
      name: json['name'] as String,
      phone: json['phone'] as String? ?? '',
      bank: json['bank'] as String? ?? '',
    );
  }
}

class Expense {
  const Expense({
    required this.id,
    required this.amount,
    required this.note,
    required this.payerId,
    required this.memberIds,
  });

  final String id;
  final int amount;
  final String note;
  final String payerId;
  final List<String> memberIds;

  Map<String, Object> toJson() => {
        'id': id,
        'amount': amount,
        'note': note,
        'payerId': payerId,
        'memberIds': memberIds,
      };

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: json['id'] as String,
      amount: (json['amount'] as num).toInt(),
      note: json['note'] as String? ?? '',
      payerId: json['payerId'] as String,
      memberIds:
          (json['memberIds'] as List).map((item) => item.toString()).toList(),
    );
  }
}

class Settlement {
  const Settlement({
    required this.id,
    required this.fromId,
    required this.toId,
    required this.amount,
    this.status = 'confirmed',
  });

  final String id;
  final String fromId;
  final String toId;
  final int amount;

  /// `pending` ждёт подтверждения получателя, `confirmed` уже учтён в балансе.
  final String status;

  bool get isPending => status == 'pending';

  Map<String, Object> toJson() => {
        'id': id,
        'fromId': fromId,
        'toId': toId,
        'amount': amount,
        'status': status,
      };

  factory Settlement.fromJson(Map<String, dynamic> json) {
    return Settlement(
      id: json['id'] as String,
      fromId: json['fromId'] as String,
      toId: json['toId'] as String,
      amount: (json['amount'] as num).toInt(),
      status: json['status'] as String? ?? 'confirmed',
    );
  }
}

class Group {
  Group({
    required this.id,
    required this.title,
    required this.members,
    List<Expense>? expenses,
    List<Settlement>? settlements,
  })  : expenses = expenses ?? [],
        settlements = settlements ?? [];

  final String id;
  String title;
  final List<Member> members;
  final List<Expense> expenses;
  final List<Settlement> settlements;

  Member? member(String id) {
    for (final item in members) {
      if (item.id == id) return item;
    }
    return null;
  }

  String nameOf(String id) => member(id)?.name ?? 'Участник';

  Map<String, Object> toJson() => {
        'id': id,
        'title': title,
        'members': members.map((item) => item.toJson()).toList(),
        'expenses': expenses.map((item) => item.toJson()).toList(),
        'settlements': settlements.map((item) => item.toJson()).toList(),
      };

  factory Group.fromJson(Map<String, dynamic> json) {
    return Group(
      id: json['id'] as String,
      title: json['title'] as String,
      members: [
        for (final item in json['members'] as List)
          Member.fromJson((item as Map).cast<String, dynamic>()),
      ],
      expenses: [
        for (final item in json['expenses'] as List? ?? const [])
          Expense.fromJson((item as Map).cast<String, dynamic>()),
      ],
      settlements: [
        for (final item in json['settlements'] as List? ?? const [])
          Settlement.fromJson((item as Map).cast<String, dynamic>()),
      ],
    );
  }
}

class Snapshot {
  Snapshot({List<Group>? groups, Map<String, String>? you})
      : groups = groups ?? [],
        you = you ?? {};

  final List<Group> groups;
  final Map<String, String> you;

  factory Snapshot.empty() => Snapshot();

  Group? find(String id) {
    final code = id.toUpperCase();
    for (final group in groups) {
      if (group.id == code) return group;
    }
    return null;
  }

  Map<String, Object> toJson() => {
        'groups': groups.map((group) => group.toJson()).toList(),
        'you': you,
      };

  factory Snapshot.fromJson(Map<String, dynamic> json) {
    return Snapshot(
      groups: [
        for (final item in json['groups'] as List? ?? const [])
          Group.fromJson((item as Map).cast<String, dynamic>()),
      ],
      you: {
        for (final entry in (json['you'] as Map? ?? const {}).entries)
          entry.key.toString(): entry.value.toString(),
      },
    );
  }

  factory Snapshot.decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return Snapshot.empty();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return Snapshot.empty();
      return Snapshot.fromJson(decoded.cast<String, dynamic>());
    } catch (_) {
      return Snapshot.empty();
    }
  }
}

class Debt {
  const Debt({
    required this.fromId,
    required this.toId,
    required this.amount,
    required this.notes,
  });

  final String fromId;
  final String toId;
  final int amount;
  final List<String> notes;
}

class _Piece {
  _Piece({
    required this.amount,
    required this.fullAmount,
    required this.title,
    required this.fullNote,
  });

  int amount;
  final int fullAmount;
  final String title;
  final String fullNote;

  String get note => amount == fullAmount
      ? fullNote
      : '$title: к переводу ${formatRub(amount)}.';
}

class _Acc {
  int amount = 0;
  final List<_Piece> pieces = [];

  /// Списывает уже закрытую часть, начиная со старых трат.
  void consume(int value) {
    if (value <= 0) return;
    var left = value;
    for (final piece in pieces) {
      if (left <= 0) break;
      final take = left < piece.amount ? left : piece.amount;
      piece.amount -= take;
      left -= take;
    }
    pieces.removeWhere((piece) => piece.amount <= 0);
    final applied = value - left;
    amount = amount > applied ? amount - applied : 0;
  }

  List<String> get notes =>
      List.unmodifiable([for (final piece in pieces) piece.note]);
}

List<Debt> debtsOf(Group group) {
  final acc = <String, _Acc>{};

  void add(String from, String to, int amount, Expense expense, int count) {
    if (from == to || amount <= 0) return;
    final bucket = acc.putIfAbsent('$from\u0000$to', _Acc.new);
    final title = expense.note.trim().isEmpty ? 'Трата' : expense.note.trim();
    bucket.amount += amount;
    bucket.pieces.add(
      _Piece(
        amount: amount,
        fullAmount: amount,
        title: title,
        fullNote: shareNote(expense, amount, count),
      ),
    );
  }

  for (final expense in group.expenses) {
    final ids = expense.memberIds;
    final count = ids.length;
    if (count == 0 || expense.amount <= 0) continue;
    final base = expense.amount ~/ count;
    var remainder = expense.amount % count;
    for (final id in ids) {
      var share = base;
      if (remainder > 0) {
        share += 1;
        remainder -= 1;
      }
      if (id == expense.payerId || share <= 0) continue;
      add(id, expense.payerId, share, expense, count);
    }
  }

  for (final settlement in group.settlements) {
    if (settlement.status != 'confirmed') continue;
    acc['${settlement.fromId}\u0000${settlement.toId}']
        ?.consume(settlement.amount);
  }

  final seen = <String>{};
  final debts = <Debt>[];
  for (final entry in acc.entries) {
    final parts = entry.key.split('\u0000');
    final from = parts[0];
    final to = parts[1];
    final pair = from.compareTo(to) < 0 ? '$from\u0000$to' : '$to\u0000$from';
    if (!seen.add(pair)) continue;
    final forwardAcc = acc['$from\u0000$to'];
    final backAcc = acc['$to\u0000$from'];
    final forward = forwardAcc?.amount ?? 0;
    final back = backAcc?.amount ?? 0;
    if (forward == back) continue;
    final winner = forward > back ? forwardAcc! : backAcc!;
    final winnerFrom = forward > back ? from : to;
    final winnerTo = forward > back ? to : from;
    winner.consume(forward > back ? back : forward);
    debts.add(
      Debt(
        fromId: winnerFrom,
        toId: winnerTo,
        amount: winner.amount,
        notes: winner.notes,
      ),
    );
  }

  debts.sort((a, b) {
    final byFrom = a.fromId.compareTo(b.fromId);
    if (byFrom != 0) return byFrom;
    return a.toId.compareTo(b.toId);
  });
  return debts;
}

String formatRub(int amount) {
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u00A0');
    buffer.write(digits[i]);
  }
  final sign = amount < 0 ? '−' : '';
  return '$sign$buffer\u00A0₽';
}

String shareNote(Expense expense, int share, int count) {
  final title = expense.note.trim().isEmpty ? 'Трата' : expense.note.trim();
  final sum = formatRub(expense.amount);
  final part = formatRub(share);
  if (expense.amount % count == 0) {
    return '$title: $sum / $count = $part, по $part с каждого.';
  }
  return '$title: $sum на $count чел., доля $part.';
}

String? splitPreview(int? amount, int count, bool makesSense) {
  if (!makesSense) {
    return 'Отметьте человека, с которым делится сумма.';
  }
  if (amount == null || amount <= 0 || count <= 0) return null;
  if (amount % count == 0) {
    final share = amount ~/ count;
    return '${formatRub(amount)} / $count = ${formatRub(share)}, по ${formatRub(share)} с каждого.';
  }
  return '${formatRub(amount)} на $count чел. Доли могут отличаться на 1 ₽.';
}

bool splitMakesSense(Iterable<String> memberIds, String payerId) {
  final ids = memberIds.toSet();
  if (ids.isEmpty) return false;
  return !(ids.length == 1 && ids.contains(payerId));
}

const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

String newGroupCode(Iterable<String> used, [Random? random]) {
  final rng = random ?? Random();
  final taken = used.map((item) => item.toUpperCase()).toSet();
  while (true) {
    final code = String.fromCharCodes(
      List.generate(
          6, (_) => _alphabet.codeUnitAt(rng.nextInt(_alphabet.length))),
    );
    if (!taken.contains(code)) return code;
  }
}

final _codePattern = RegExp(r'[A-Za-z0-9]{4,12}');

String? extractCode(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return null;
  final uri = Uri.tryParse(text);
  if (uri != null && uri.pathSegments.isNotEmpty) {
    final last = uri.pathSegments.last;
    if (RegExp(r'^[A-Za-z0-9]{4,12}$').hasMatch(last))
      return last.toUpperCase();
  }
  final matches =
      _codePattern.allMatches(text).map((match) => match.group(0)!).toList();
  if (matches.isEmpty) return null;
  return matches.last.toUpperCase();
}

List<String> parseNeighborNames(String raw, String yourName) {
  final seen = <String>{yourName.trim().toLowerCase()};
  final names = <String>[];
  for (final part in raw.split(RegExp(r'[,;\n]'))) {
    final name = part.trim();
    if (name.isEmpty || name.length > 40) continue;
    if (!seen.add(name.toLowerCase())) continue;
    names.add(name);
    if (names.length == 12) break;
  }
  return names;
}

String _norm(String name) => name.trim().toLowerCase().replaceAll('ё', 'е');

const _dative = {
  'аня': 'Ане',
  'анна': 'Анне',
  'иван': 'Ивану',
  'ваня': 'Ване',
  'маша': 'Маше',
  'мария': 'Марии',
  'катя': 'Кате',
  'екатерина': 'Екатерине',
  'дима': 'Диме',
  'дмитрий': 'Дмитрию',
  'саша': 'Саше',
  'александр': 'Александру',
  'александра': 'Александре',
  'оля': 'Оле',
  'ольга': 'Ольге',
  'лена': 'Лене',
  'елена': 'Елене',
  'петр': 'Петру',
  'паша': 'Паше',
  'павел': 'Павлу',
  'сергей': 'Сергею',
  'максим': 'Максиму',
  'даша': 'Даше',
  'дарья': 'Дарье',
  'алина': 'Алине',
  'полина': 'Полине',
  'софья': 'Софье',
  'софия': 'Софии',
  'артем': 'Артёму',
  'егор': 'Егору',
  'кирилл': 'Кириллу',
  'миша': 'Мише',
  'михаил': 'Михаилу',
  'наташа': 'Наташе',
  'наталья': 'Наталье',
  'юля': 'Юле',
  'юлия': 'Юлии',
  'вера': 'Вере',
  'ира': 'Ире',
  'ирина': 'Ирине',
  'света': 'Свете',
  'светлана': 'Светлане',
  'вика': 'Вике',
  'виктория': 'Виктории',
  'глеб': 'Глебу',
  'никита': 'Никите',
  'коля': 'Коле',
  'николай': 'Николаю',
  'антон': 'Антону',
  'андрей': 'Андрею',
  'ксения': 'Ксении',
  'ксюша': 'Ксюше',
  'таня': 'Тане',
  'татьяна': 'Татьяне',
  'рома': 'Роме',
  'роман': 'Роману',
  'влад': 'Владу',
  'владимир': 'Владимиру',
  'лиза': 'Лизе',
  'елизавета': 'Елизавете',
  'кристина': 'Кристине',
  'алексей': 'Алексею',
  'леша': 'Лёше',
  'илья': 'Илье',
  'тимур': 'Тимуру',
  'богдан': 'Богдану',
  'степан': 'Степану',
  'федор': 'Фёдору',
  'василиса': 'Василисе',
  'ульяна': 'Ульяне',
  'яна': 'Яне',
};

const _female = {
  'аня',
  'анна',
  'маша',
  'мария',
  'катя',
  'екатерина',
  'александра',
  'оля',
  'ольга',
  'лена',
  'елена',
  'даша',
  'дарья',
  'алина',
  'полина',
  'софья',
  'софия',
  'наташа',
  'наталья',
  'юля',
  'юлия',
  'вера',
  'ира',
  'ирина',
  'света',
  'светлана',
  'вика',
  'виктория',
  'ксения',
  'ксюша',
  'таня',
  'татьяна',
  'лиза',
  'елизавета',
  'кристина',
  'василиса',
  'ульяна',
  'яна',
};

const _male = {
  'иван',
  'ваня',
  'дима',
  'дмитрий',
  'александр',
  'петр',
  'паша',
  'павел',
  'сергей',
  'максим',
  'артем',
  'егор',
  'кирилл',
  'миша',
  'михаил',
  'глеб',
  'никита',
  'коля',
  'николай',
  'антон',
  'андрей',
  'рома',
  'роман',
  'влад',
  'владимир',
  'алексей',
  'леша',
  'илья',
  'тимур',
  'богдан',
  'степан',
  'федор',
};

String personDative(String name) => _dative[_norm(name)] ?? name;

String groupDebtCaption(Group group, String? youId, List<Debt> debts) {
  final parts = <String>[];
  for (final debt in debts) {
    final money = formatRub(debt.amount);
    if (debt.fromId == youId) {
      parts.add('Вам $money');
    } else {
      parts.add('${personDative(group.nameOf(debt.fromId))} $money');
    }
  }
  return parts.join(' · ');
}

String yourDebtLine(String creditor, int amount) {
  final money = formatRub(amount);
  final dative = _dative[_norm(creditor)];
  if (dative != null) return 'Вы должны $dative $money';
  return 'Вы должны $money · $creditor';
}

String settlementTitle(String creditor) {
  final form = _instrumental[_norm(creditor)];
  if (form != null) return 'Расчёт с $form';
  return 'Расчёт: $creditor';
}

String waitingTitle(String creditor) {
  final form = _genitive[_norm(creditor)];
  if (form != null) return 'Ждём подтверждения $form';
  return 'Ждём подтверждения: $creditor';
}

String confirmedTitle(String person) {
  final form = _instrumental[_norm(person)];
  if (form != null) return 'Расчёт с $form подтверждён';
  return 'Расчёт подтверждён: $person';
}

String markedTransfer(String name) {
  final key = _norm(name);
  if (_female.contains(key)) return '$name отметила перевод';
  if (_male.contains(key)) return '$name отметил перевод';
  return '$name отметил(а) перевод';
}

const _instrumental = {
  'аня': 'Аней',
  'иван': 'Иваном',
  'маша': 'Машей',
  'катя': 'Катей',
  'дима': 'Димой',
};

const _genitive = {
  'аня': 'Ани',
  'иван': 'Ивана',
  'маша': 'Маши',
  'катя': 'Кати',
  'дима': 'Димы',
};

String otherDebtLine(String debtor, String creditor, int amount) {
  final money = formatRub(amount);
  final dative = _dative[_norm(creditor)];
  final key = _norm(debtor);
  if (dative != null && _female.contains(key))
    return '$debtor должна $dative $money';
  if (dative != null && _male.contains(key))
    return '$debtor должен $dative $money';
  return '$debtor → $creditor · $money';
}
