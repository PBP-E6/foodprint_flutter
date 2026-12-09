/// Pilihan urutan daftar topik, sama dengan kolom di halaman web
/// (Terbaru, Upvote, Balasan). Nilainya dikirim lewat parameter ?sort=.
const Map<String, String> ecoSortChoices = {
  'latest': 'Terbaru',
  'upvotes': 'Upvote',
  'replies': 'Balasan',
};

/// DRF mengirim DecimalField sebagai teks ("2.370"), jadi angka dibaca dari
/// num maupun String. Nilai kosong dikembalikan sebagai null.
double? _toDouble(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

DateTime _toDate(Object? value) =>
    DateTime.tryParse('${value ?? ''}')?.toLocal() ?? DateTime.now();

/// Satu balasan di dalam topik Eco-Alternatives.
class EcoReply {
  const EcoReply({
    required this.id,
    required this.author,
    required this.content,
    required this.createdAt,
    required this.canDelete,
  });

  final int id;
  final String author;
  final String content;
  final DateTime createdAt;

  /// true untuk penulis balasan dan admin (dicek ulang oleh server).
  final bool canDelete;

  factory EcoReply.fromJson(Map<String, dynamic> json) {
    return EcoReply(
      id: json['id'] as int,
      author: (json['author'] ?? 'Anonim') as String,
      content: (json['content'] ?? '') as String,
      createdAt: _toDate(json['created_at']),
      canDelete: (json['can_delete'] ?? json['is_owner'] ?? false) as bool,
    );
  }
}

/// Satu topik dari endpoint /api/v1/eco-alternatives/.
///
/// Topik bisa berupa saran tukar makanan (makanan asal -> pengganti) atau
/// tips umum tanpa makanan, sehingga data makanannya boleh kosong.
class EcoAlternative {
  const EcoAlternative({
    required this.id,
    required this.title,
    required this.content,
    required this.author,
    required this.createdAt,
    required this.upvoteCount,
    required this.hasUpvoted,
    required this.replyCount,
    required this.canEdit,
    this.originalFoodId,
    this.originalFoodName,
    this.originalCarbon,
    this.alternativeFoodId,
    this.alternativeFoodName,
    this.alternativeCarbon,
    this.replies = const [],
  });

  final int id;
  final String title;
  final String content;
  final String author;
  final DateTime createdAt;

  final int? originalFoodId;
  final String? originalFoodName;

  /// kg CO2e per kg makanan asal.
  final double? originalCarbon;

  final int? alternativeFoodId;
  final String? alternativeFoodName;

  /// kg CO2e per kg makanan pengganti.
  final double? alternativeCarbon;

  final int upvoteCount;

  /// Apakah user yang login sudah memberi upvote (selalu false untuk tamu).
  final bool hasUpvoted;
  final int replyCount;

  /// true untuk pembuat topik dan admin (dicek ulang oleh server).
  final bool canEdit;

  /// Hanya terisi dari endpoint detail.
  final List<EcoReply> replies;

  /// Topik berisi saran tukar makanan jika kedua makanannya terisi.
  bool get isSwap => originalFoodName != null && alternativeFoodName != null;

  /// Selisih emisi per kg (positif berarti pengganti lebih hemat).
  double? get carbonSaved {
    if (originalCarbon == null || alternativeCarbon == null) return null;
    return originalCarbon! - alternativeCarbon!;
  }

  /// Persentase emisi yang dihemat, dibulatkan. null jika tidak bisa dihitung.
  int? get savedPercent {
    final saved = carbonSaved;
    if (saved == null || originalCarbon! <= 0) return null;
    return (saved / originalCarbon! * 100).round();
  }

  factory EcoAlternative.fromJson(Map<String, dynamic> json) {
    final replies = json['replies'];
    final parsedReplies = replies is List
        ? replies
              .map((e) => EcoReply.fromJson(e as Map<String, dynamic>))
              .toList()
        : const <EcoReply>[];
    return EcoAlternative(
      id: json['id'] as int,
      title: (json['title'] ?? '') as String,
      content: (json['content'] ?? '') as String,
      author: (json['author'] ?? 'Anonim') as String,
      createdAt: _toDate(json['created_at']),
      originalFoodId: json['original_food'] as int?,
      originalFoodName: json['original_food_name'] as String?,
      originalCarbon: _toDouble(json['original_carbon']),
      alternativeFoodId: json['alternative_food'] as int?,
      alternativeFoodName: json['alternative_food_name'] as String?,
      alternativeCarbon: _toDouble(json['alternative_carbon']),
      upvoteCount: (json['upvote_count'] ?? 0) as int,
      hasUpvoted: (json['has_upvoted'] ?? false) as bool,
      replyCount: (json['reply_count'] ?? parsedReplies.length) as int,
      canEdit: (json['can_edit'] ?? json['is_owner'] ?? false) as bool,
      replies: parsedReplies,
    );
  }

  /// Salinan dengan status upvote baru (setelah tombol upvote ditekan).
  EcoAlternative withUpvote({required bool upvoted, required int count}) {
    return EcoAlternative(
      id: id,
      title: title,
      content: content,
      author: author,
      createdAt: createdAt,
      originalFoodId: originalFoodId,
      originalFoodName: originalFoodName,
      originalCarbon: originalCarbon,
      alternativeFoodId: alternativeFoodId,
      alternativeFoodName: alternativeFoodName,
      alternativeCarbon: alternativeCarbon,
      upvoteCount: count,
      hasUpvoted: upvoted,
      replyCount: replyCount,
      canEdit: canEdit,
      replies: replies,
    );
  }
}

/// Data yang dikirim saat membuat atau mengubah topik.
class EcoInput {
  const EcoInput({
    required this.title,
    required this.content,
    this.originalFoodId,
    this.alternativeFoodId,
  });

  final String title;
  final String content;
  final int? originalFoodId;
  final int? alternativeFoodId;

  Map<String, dynamic> toJson() => {
    'title': title,
    'content': content,
    'original_food': originalFoodId,
    'alternative_food': alternativeFoodId,
  };
}

/// Hasil dari endpoint upvote (toggle).
class UpvoteResult {
  const UpvoteResult({required this.hasUpvoted, required this.upvoteCount});

  final bool hasUpvoted;
  final int upvoteCount;

  factory UpvoteResult.fromJson(Map<String, dynamic> json) {
    return UpvoteResult(
      hasUpvoted: json['has_upvoted'] as bool,
      upvoteCount: json['upvote_count'] as int,
    );
  }
}
