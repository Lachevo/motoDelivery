import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_client.dart';

final storageServiceProvider =
    Provider<StorageService>((ref) => StorageService());

class StorageService {
  final _picker = ImagePicker();

  /// Pick image from camera and upload to Supabase Storage
  /// Returns the public URL of the uploaded file
  Future<String?> captureAndUploadProof({
    required String deliveryId,
    required String type, // 'pickup' | 'delivery'
  }) async {
    final XFile? image =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (image == null) return null;

    final bytes = await image.readAsBytes();
    final fileName =
        'proofs/${deliveryId}_${type}_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await supabase.storage.from('proofs').uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    final url = supabase.storage.from('proofs').getPublicUrl(fileName);

    // Insert proof row
    await supabase.from('proofs').insert({
      'delivery_id': deliveryId,
      'type': type,
      'photo_url': url,
    });

    return url;
  }
}
