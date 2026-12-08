import 'dart:typed_data';
import 'referto_medico.dart';

/// Estensioni supportate per l'acquisizione di referti (immagini e PDF).
const List<String> kRefertoAllowedExtensions = [
  'pdf',
  'jpg',
  'jpeg',
  'png',
  'webp',
  'heic',
  'heif',
];

/// File selezionato dall'utente (immagine o PDF) da sottoporre all'analisi AI.
class RefertoFileInput {
  final String nome;
  final Uint8List bytes;
  final String mimeType;

  RefertoFileInput({
    required this.nome,
    required this.bytes,
    String? mimeType,
  }) : mimeType = (mimeType != null && mimeType.trim().isNotEmpty)
            ? mimeType.trim().toLowerCase()
            : detectMimeType(fileName: nome, bytes: bytes);

  bool get isPdf => mimeType == 'application/pdf';
  bool get isImage => mimeType.startsWith('image/');

  /// Rileva il MIME type dall'estensione del file o dai magic bytes.
  static String detectMimeType({String? fileName, Uint8List? bytes}) {
    final ext = _extensionOf(fileName);
    switch (ext) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      case 'heif':
        return 'image/heif';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
    }

    if (bytes != null && bytes.length >= 4) {
      // %PDF
      if (bytes[0] == 0x25 && bytes[1] == 0x50 && bytes[2] == 0x44 && bytes[3] == 0x46) {
        return 'application/pdf';
      }
      // PNG: 89 50 4E 47
      if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47) {
        return 'image/png';
      }
      // WEBP: RIFF....WEBP
      if (bytes.length >= 12 &&
          bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46 &&
          bytes[8] == 0x57 &&
          bytes[9] == 0x45 &&
          bytes[10] == 0x42 &&
          bytes[11] == 0x50) {
        return 'image/webp';
      }
    }

    return 'image/jpeg';
  }

  static String _extensionOf(String? name) {
    if (name == null) return '';
    final dot = name.lastIndexOf('.');
    if (dot == -1 || dot == name.length - 1) return '';
    return name.substring(dot + 1).trim().toLowerCase();
  }
}

/// Stato di elaborazione di un elemento nella coda batch.
enum BatchItemStatus {
  pending,
  processing,
  completed,
  error,
  saved,
}

/// Risultato dell'analisi AI per un singolo file in modalità batch.
class RefertoBatchResult {
  final int index;
  final RefertoFileInput file;
  final RefertoMedico? referto;
  final Object? error;

  const RefertoBatchResult({
    required this.index,
    required this.file,
    this.referto,
    this.error,
  });

  bool get isSuccess => referto != null && error == null;
}
