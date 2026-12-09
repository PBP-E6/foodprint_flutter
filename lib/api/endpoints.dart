/// Daftar endpoint Django REST Framework yang dipakai aplikasi.
///
/// Semua data tetap tersimpan di situs web FoodPrint (PWS), aplikasi hanya
/// mengambil dan mengirim data lewat endpoint di bawah `/api/v1/`.
class Endpoints {
  Endpoints._();

  static const String baseUrl =
      'https://ilham-naufal-foodprint.pws.cs.ui.ac.id';
  static const String api = '$baseUrl/api/v1';
  static const String login = '$api/auth/login/';
  static const String register = '$api/auth/register/';
  static const String logout = '$api/auth/logout/';

  // Food Catalog: dibaca publik, diubah admin. Filter: ?q=, ?category=, ?page=, ?page_size=
  static const String foods = '$api/foods/';
  static const String foodCategories = '$api/foods/categories/';
  static String food(int id) => '$foods$id/';

  // Daily Intake Tracker: harus login, hanya catatan milik sendiri.
  // GET ?date=YYYY-MM-DD dan POST di intake, GET/PUT/PATCH/DELETE di intakeLog.
  static const String intake = '$api/intake/';
  static String intakeLog(int id) => '$intake$id/';

  // Carbon Goals: harus login. Satu target per user, jadi cukup satu endpoint
  // (GET/POST/PUT/DELETE) yang juga mengirim emisi hari ini.
  static const String goals = '$api/goals/';

  // Custom Meals: paket publik + paket milik sendiri.
  static const String customMeals = '$api/custom-meals/';
  static String customMeal(int id) => '$customMeals$id/';

  // Eco-Alternatives: forum saran makanan pengganti. Daftar dan detail dibaca
  // publik (?q=, ?sort=latest|upvotes|replies); membuat topik, upvote, dan
  // membalas harus login; ubah/hapus hanya pemilik atau admin.
  static const String ecoAlternatives = '$api/eco-alternatives/';
  static String ecoAlternative(int id) => '$ecoAlternatives$id/';
  static String ecoUpvote(int id) => '${ecoAlternative(id)}upvote/';
  static String ecoReplies(int id) => '${ecoAlternative(id)}replies/';
  static String ecoReply(int id, int replyId) => '${ecoReplies(id)}$replyId/';
}
