import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../services/delivery_service.dart';
import '../../../services/storage_service.dart';

class ProofScreen extends ConsumerStatefulWidget {
  final String deliveryId;
  final String proofType; // 'pickup' | 'delivery'

  const ProofScreen(
      {super.key, required this.deliveryId, required this.proofType});

  @override
  ConsumerState<ProofScreen> createState() => _ProofScreenState();
}

class _ProofScreenState extends ConsumerState<ProofScreen> {
  String? _photoUrl;
  bool _uploading = false;
  bool _confirming = false;

  Future<void> _capturePhoto() async {
    setState(() => _uploading = true);
    try {
      final url = await ref.read(storageServiceProvider).captureAndUploadProof(
            deliveryId: widget.deliveryId,
            type: widget.proofType,
          );
      if (url != null && mounted) {
        setState(() => _photoUrl = url);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload error: $e')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _confirm() async {
    if (_photoUrl == null) return;
    setState(() => _confirming = true);
    try {
      final newStatus = widget.proofType == 'pickup'
          ? AppConstants.statusPickedUp
          : AppConstants.statusDelivered;
      await ref
          .read(deliveryServiceProvider)
          .updateStatus(widget.deliveryId, newStatus);
      if (mounted) {
        if (widget.proofType == 'pickup') {
          // Continue to delivery navigation
          context.go('/rider/navigation/${widget.deliveryId}');
        } else {
          // Done
          context.go('/rider');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPickup = widget.proofType == 'pickup';

    return Scaffold(
      appBar: AppBar(
        title: Text(isPickup ? 'Pickup Photo' : 'Delivery Photo'),
        leading: const SizedBox.shrink(),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text(
              isPickup
                  ? 'Take a photo of the package at pickup'
                  : 'Take a photo proving delivery at the door',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 32),
            // Photo preview
            GestureDetector(
              onTap: _uploading ? null : _capturePhoto,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: double.infinity,
                height: 260,
                decoration: BoxDecoration(
                  color: AppTheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: _photoUrl != null
                        ? AppTheme.success
                        : AppTheme.border,
                    width: _photoUrl != null ? 2 : 1,
                  ),
                  image: _photoUrl != null
                      ? DecorationImage(
                          image: NetworkImage(_photoUrl!),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
                child: _photoUrl == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_uploading)
                            const CircularProgressIndicator(
                                color: AppTheme.primary)
                          else ...[
                            const Icon(Icons.camera_alt_outlined,
                                size: 54, color: AppTheme.textSecondary),
                            const SizedBox(height: 12),
                            const Text('Tap to take photo',
                                style: TextStyle(
                                    color: AppTheme.textSecondary)),
                          ],
                        ],
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 24),
            if (_photoUrl == null)
              ElevatedButton.icon(
                onPressed: _uploading ? null : _capturePhoto,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Open Camera'),
              )
            else ...[
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check_circle,
                        color: AppTheme.success, size: 18),
                    SizedBox(width: 8),
                    Text('Photo uploaded successfully',
                        style: TextStyle(color: AppTheme.success)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _confirming ? null : _confirm,
                child: _confirming
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : Text(isPickup
                        ? 'Confirm Pickup — Head to Drop-off'
                        : 'Confirm Delivery — Done! 🎉'),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _uploading ? null : _capturePhoto,
                child: const Text('Retake photo',
                    style: TextStyle(color: AppTheme.textSecondary)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
