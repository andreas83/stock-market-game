import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../services/api_client.dart';
import '../state/auth_state.dart';
import '../theme.dart';
import '../utils/money.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  List<LeaderboardEntry>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rows = await ApiClient.instance.leaderboard();
      if (mounted) {
        setState(() {
          _rows = rows;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load the leaderboard.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthState>().user?.username;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _error != null
            ? ListView(children: [
                const SizedBox(height: 80),
                Center(child: Text(_error!, style: const TextStyle(color: AppColors.down))),
              ])
            : _rows == null
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _rows!.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: 1, color: AppColors.border),
                    itemBuilder: (_, i) {
                      final r = _rows![i];
                      final isMe = r.username == me;
                      return Container(
                        color: isMe ? AppColors.accent.withValues(alpha: 0.08) : null,
                        child: ListTile(
                          leading: _RankBadge(rank: r.rank),
                          title: Text(r.displayName,
                              style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('@${r.username}',
                              style: const TextStyle(color: AppColors.textFaint, fontSize: 12)),
                          trailing: Text(formatCents(r.equityCents),
                              style: kMono.copyWith(fontWeight: FontWeight.w700)),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  final int rank;
  const _RankBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    final medal = rank <= 3;
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: medal
            ? const LinearGradient(colors: [AppColors.warn, Color(0xFFFFD166)])
            : null,
        color: medal ? null : AppColors.elevated2,
      ),
      child: Text('$rank',
          style: TextStyle(
            fontFamily: 'monospace',
            fontWeight: FontWeight.w700,
            color: medal ? const Color(0xFF2A1C00) : AppColors.text,
          )),
    );
  }
}
