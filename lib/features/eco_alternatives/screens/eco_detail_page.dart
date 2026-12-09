import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/utils/format.dart';
import '../../auth/login_page.dart';
import '../../food_catalog/services/food_api.dart' show ApiException, FoodApi;
import '../models/eco_alternative.dart';
import '../services/eco_api.dart';
import '../utils/eco_format.dart';
import '../widgets/eco_card.dart';
import 'eco_form_page.dart';

/// Detail satu topik: perbandingan emisi, upvote, dan balasan.
class EcoDetailPage extends StatefulWidget {
  const EcoDetailPage({
    super.key,
    required this.api,
    required this.topicId,
    this.client,
  });

  final EcoApi api;
  final int topicId;

  /// Dipakai untuk memuat katalog di form edit; bisa diganti saat testing.
  final http.Client? client;

  @override
  State<EcoDetailPage> createState() => _EcoDetailPageState();
}

class _EcoDetailPageState extends State<EcoDetailPage> {
  final _reply = TextEditingController();

  EcoAlternative? _topic;
  String? _error;
  bool _upvoting = false;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    // Hindari setState saat dipanggil pertama kali dari initState.
    if (_error != null) setState(() => _error = null);
    try {
      final topic = await widget.api.fetchTopic(widget.topicId);
      if (mounted) setState(() => _topic = topic);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Tamu diarahkan ke halaman login, lalu topik dimuat ulang dengan token.
  Future<void> _openLogin() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoginPage()),
    );
    if (mounted) await _load();
  }

  Future<void> _toggleUpvote() async {
    final topic = _topic!;
    if (!context.read<AuthService>().isLoggedIn) {
      await _openLogin();
      return;
    }
    setState(() => _upvoting = true);
    try {
      final result = await widget.api.toggleUpvote(topic.id);
      if (!mounted) return;
      setState(
        () => _topic = topic.withUpvote(
          upvoted: result.hasUpvoted,
          count: result.upvoteCount,
        ),
      );
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _upvoting = false);
    }
  }

  Future<void> _sendReply() async {
    final content = _reply.text.trim();
    if (content.isEmpty) {
      _showMessage('Tulis balasan dulu.');
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.api.addReply(widget.topicId, content);
      if (!mounted) return;
      _reply.clear();
      FocusScope.of(context).unfocus();
      _showMessage('Balasan terkirim');
      await _load();
    } on ApiException catch (e) {
      // Termasuk error validasi (misalnya balasan terlalu panjang).
      if (mounted) _showMessage(e.message);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _deleteReply(EcoReply reply) async {
    final confirmed = await _confirm(
      title: 'Hapus balasan ini?',
      body: 'Balasan yang sudah dihapus tidak bisa dikembalikan.',
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteReply(widget.topicId, reply.id);
      if (!mounted) return;
      _showMessage('Balasan dihapus');
      await _load();
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  Future<void> _editTopic() async {
    final saved = await Navigator.push<EcoAlternative>(
      context,
      MaterialPageRoute(
        builder: (_) => EcoFormPage(
          api: widget.api,
          foodApi: FoodApi(client: widget.client),
          topic: _topic,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    _showMessage('Topik berhasil diperbarui');
    await _load();
  }

  Future<void> _deleteTopic() async {
    final confirmed = await _confirm(
      title: 'Hapus topik ini?',
      body: 'Topik beserta semua balasannya akan dihapus permanen.',
    );
    if (confirmed != true) return;
    try {
      await widget.api.deleteTopic(widget.topicId);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Topik berhasil dihapus')),
      );
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  Future<bool?> _confirm({required String title, required String body}) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.tinggi),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Detail topik',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
        actions: [
          // Menu ubah/hapus hanya untuk pembuat topik dan admin.
          if (_topic?.canEdit ?? false)
            PopupMenuButton<String>(
              tooltip: 'Pilihan',
              onSelected: (value) =>
                  value == 'edit' ? _editTopic() : _deleteTopic(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Edit topik')),
                PopupMenuItem(value: 'delete', child: Text('Hapus topik')),
              ],
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final topic = _topic;
    if (topic == null && _error == null) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.box),
      );
    }
    if (topic == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.text),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _TopicCard(
                  topic: topic,
                  upvoting: _upvoting,
                  onUpvote: _toggleUpvote,
                ),
                const SizedBox(height: 20),
                Text(
                  'Balasan (${topic.replies.length})',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (topic.replies.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'Belum ada balasan.',
                      style: TextStyle(color: AppColors.text),
                    ),
                  ),
                for (final reply in topic.replies)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ReplyTile(
                      reply: reply,
                      onDelete: reply.canDelete
                          ? () => _deleteReply(reply)
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
        _buildComposer(),
      ],
    );
  }

  /// Kolom balasan di bawah layar; tamu melihat tombol login.
  Widget _buildComposer() {
    final loggedIn = context.watch<AuthService>().isLoggedIn;
    return SafeArea(
      top: false,
      child: Container(
        color: AppColors.box,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: loggedIn
            ? Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('eco-reply-field'),
                      controller: _reply,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: 1000,
                      style: const TextStyle(color: AppColors.bg),
                      decoration: const InputDecoration(
                        hintText: 'Tulis balasan...',
                        counterText: '',
                        filled: true,
                        fillColor: AppColors.text,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(24)),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Kirim balasan',
                    color: AppColors.bg,
                    onPressed: _sending ? null : _sendReply,
                    icon: _sending
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              )
            : Center(
                child: TextButton.icon(
                  onPressed: _openLogin,
                  style: TextButton.styleFrom(foregroundColor: AppColors.bg),
                  icon: const Icon(Icons.login),
                  label: const Text('Login untuk membalas dan memberi upvote'),
                ),
              ),
      ),
    );
  }
}

class _TopicCard extends StatelessWidget {
  const _TopicCard({
    required this.topic,
    required this.upvoting,
    required this.onUpvote,
  });

  final EcoAlternative topic;
  final bool upvoting;
  final VoidCallback onUpvote;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.box,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              topic.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.bg,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${topic.author} · ${formatPostTime(topic.createdAt)}',
              style: const TextStyle(color: AppColors.mid, fontSize: 12),
            ),
            if (topic.isSwap) ...[
              const SizedBox(height: 16),
              _SwapComparison(topic: topic),
            ],
            if (topic.content.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                topic.content,
                style: const TextStyle(color: AppColors.ink, height: 1.4),
              ),
            ],
            const SizedBox(height: 16),
            OutlinedButton.icon(
              key: const Key('eco-upvote'),
              onPressed: upvoting ? null : onUpvote,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.bg,
                backgroundColor: topic.hasUpvoted ? AppColors.boxDark : null,
                side: const BorderSide(color: AppColors.bg),
                shape: const StadiumBorder(),
              ),
              icon: Icon(
                topic.hasUpvoted ? Icons.thumb_up : Icons.thumb_up_outlined,
                size: 18,
              ),
              label: Text('${topic.upvoteCount} upvote'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Perbandingan emisi per kg antara makanan asal dan penggantinya.
class _SwapComparison extends StatelessWidget {
  const _SwapComparison({required this.topic});

  final EcoAlternative topic;

  @override
  Widget build(BuildContext context) {
    final percent = topic.savedPercent;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.input,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _FoodColumn(
                  label: 'Makanan asal',
                  name: topic.originalFoodName!,
                  carbon: topic.originalCarbon,
                ),
              ),
              const Icon(Icons.arrow_forward, color: AppColors.mid),
              const SizedBox(width: 8),
              Expanded(
                child: _FoodColumn(
                  label: 'Pengganti',
                  name: topic.alternativeFoodName!,
                  carbon: topic.alternativeCarbon,
                ),
              ),
            ],
          ),
          if (percent != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                SavedBadge(percent: percent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    percent > 0
                        ? 'Lebih rendah ${formatCarbon(topic.carbonSaved!)} kg CO₂e per kg'
                        : 'Lebih tinggi ${formatCarbon(-topic.carbonSaved!)} kg CO₂e per kg',
                    style: const TextStyle(color: AppColors.ink, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FoodColumn extends StatelessWidget {
  const _FoodColumn({required this.label, required this.name, this.carbon});

  final String label;
  final String name;
  final double? carbon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          name,
          style: const TextStyle(
            color: AppColors.bg,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (carbon != null)
          Text(
            '${formatCarbon(carbon!)} kg CO₂e/kg',
            style: const TextStyle(color: AppColors.ink, fontSize: 12),
          ),
      ],
    );
  }
}

class _ReplyTile extends StatelessWidget {
  const _ReplyTile({required this.reply, this.onDelete});

  final EcoReply reply;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${reply.author} · ${formatPostTime(reply.createdAt)}',
                  style: const TextStyle(
                    color: AppColors.mid,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  reply.content,
                  style: const TextStyle(color: AppColors.ink),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Hapus balasan',
              color: AppColors.tinggi,
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}
