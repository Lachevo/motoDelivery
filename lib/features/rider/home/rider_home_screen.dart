import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../models/delivery_model.dart';
import '../../../services/delivery_service.dart';
import '../../../services/tracking_service.dart';

final _pendingDeliveriesProvider =
    StreamProvider<List<DeliveryModel>>((ref) {
  return ref.read(deliveryServiceProvider).streamPendingDeliveries();
});

class RiderHomeScreen extends ConsumerStatefulWidget {
  const RiderHomeScreen({super.key});

  @override
  ConsumerState<RiderHomeScreen> createState() => _RiderHomeScreenState();
}

class _RiderHomeScreenState extends ConsumerState<RiderHomeScreen> {
  bool _isOnline = false;
  String get _riderId => Supabase.instance.client.auth.currentUser!.id;

  Future<void> _toggleOnline() async {
    final newState = !_isOnline;
    setState(() => _isOnline = newState);
    try {
      await ref
          .read(trackingServiceProvider)
          .setOnlineStatus(_riderId, online: newState);
      if (newState) {
        await ref.read(trackingServiceProvider).startBroadcasting(_riderId);
      } else {
        ref.read(trackingServiceProvider).stopBroadcasting();
      }
    } catch (e) {
      setState(() => _isOnline = !newState);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  void dispose() {
    ref.read(trackingServiceProvider).stopBroadcasting();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pendingAsync = ref.watch(_pendingDeliveriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rider Dashboard'),
        actions: [
          // Online toggle
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: _toggleOnline,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: _isOnline
                      ? AppTheme.success.withValues(alpha: 0.15)
                      : AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _isOnline ? AppTheme.success : AppTheme.border,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isOnline
                            ? AppTheme.success
                            : AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        color: _isOnline
                            ? AppTheme.success
                            : AppTheme.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status banner
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: _isOnline
                    ? [
                        AppTheme.primary.withValues(alpha: 0.2),
                        AppTheme.primary.withValues(alpha: 0.05)
                      ]
                    : [AppTheme.surface, AppTheme.surface],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isOnline ? AppTheme.primary : AppTheme.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _isOnline
                      ? Icons.two_wheeler
                      : Icons.two_wheeler_outlined,
                  color: _isOnline ? AppTheme.primary : AppTheme.textSecondary,
                  size: 36,
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isOnline ? 'You are Online' : 'You are Offline',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _isOnline
                            ? AppTheme.primary
                            : AppTheme.textSecondary,
                      ),
                    ),
                    Text(
                      _isOnline
                          ? 'Waiting for delivery requests…'
                          : 'Tap "Offline" to go online',
                      style: const TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text(
              'Incoming Requests',
              style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary),
            ),
          ),

          Expanded(
            child: pendingAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (deliveries) {
                if (!_isOnline) {
                  return const Center(
                    child: Text('Go online to see requests',
                        style:
                            TextStyle(color: AppTheme.textSecondary)),
                  );
                }
                if (deliveries.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.hourglass_empty,
                            size: 54, color: AppTheme.textSecondary),
                        SizedBox(height: 10),
                        Text('No requests yet',
                            style: TextStyle(
                                color: AppTheme.textSecondary)),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: deliveries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _IncomingRequestCard(
                    delivery: deliveries[i],
                    riderId: _riderId,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _IncomingRequestCard extends ConsumerStatefulWidget {
  final DeliveryModel delivery;
  final String riderId;

  const _IncomingRequestCard(
      {required this.delivery, required this.riderId});

  @override
  ConsumerState<_IncomingRequestCard> createState() =>
      _IncomingRequestCardState();
}

class _IncomingRequestCardState
    extends ConsumerState<_IncomingRequestCard> {
  int _countdown = AppConstants.riderRequestTimeoutSeconds;
  late Timer _timer;
  bool _acting = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _countdown--);
      if (_countdown <= 0) {
        _timer.cancel();
        // Auto-decline: just ignore (delivery remains 'requested' for next rider)
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _accept() async {
    _timer.cancel();
    setState(() => _acting = true);
    try {
      await ref
          .read(deliveryServiceProvider)
          .acceptDelivery(widget.delivery.id, widget.riderId);
      if (mounted) {
        context.go('/rider/navigation/${widget.delivery.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
        setState(() => _acting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.delivery;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(d.itemDescription,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                        fontSize: 15)),
                // Countdown ring
                SizedBox(
                  width: 40,
                  height: 40,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: _countdown /
                            AppConstants.riderRequestTimeoutSeconds,
                        backgroundColor: AppTheme.border,
                        color: _countdown > 10
                            ? AppTheme.primary
                            : AppTheme.danger,
                        strokeWidth: 3,
                      ),
                      Center(
                        child: Text(
                          '$_countdown',
                          style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _Row(icon: Icons.circle, color: AppTheme.primary, text: d.pickupAddress),
            const SizedBox(height: 4),
            _Row(
                icon: Icons.location_on,
                color: const Color(0xFF3B82F6),
                text: d.dropAddress),
            const SizedBox(height: 12),
            if (d.price != null)
              Text('ETB ${d.price!.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: AppTheme.accent,
                      fontWeight: FontWeight.w700,
                      fontSize: 18)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _acting
                        ? null
                        : () {
                            _timer.cancel();
                            // Decline = do nothing, card disappears when realtime updates
                          },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.border),
                      foregroundColor: AppTheme.textSecondary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Decline'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _acting ? null : _accept,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _acting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const _Row({required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 13),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
