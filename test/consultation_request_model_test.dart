import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/models/consultation_request_model.dart';

ConsultationRequestModel _consultation({
  String message = 'Halo, saya ingin bertanya.',
  String? lastMessage,
  int? propertyId = 12,
  String topic = 'Informasi properti',
  String status = 'pending',
}) => ConsultationRequestModel.fromJson({
  'id': 1,
  'buyerUserId': 2,
  'message': message,
  'lastMessage': lastMessage,
  'propertyId': propertyId,
  'topic': topic,
  'status': status,
});

void main() {
  test('admin note without a real chat message is identified', () {
    final consultation = _consultation(
      message:
          'Catatan admin: prospek meminta informasi. '
          'Bukan pesan WhatsApp dari pembeli.',
    );

    expect(consultation.hasAdministrativeNotePreview, isTrue);
    expect(consultation.hasAdministrativeRequestNote, isTrue);
  });

  test('actual chat preview takes precedence over the request note', () {
    final consultation = _consultation(
      message: 'Catatan admin: prospek meminta informasi.',
      lastMessage: 'Halo, apakah properti masih tersedia?',
    );

    expect(consultation.hasAdministrativeNotePreview, isFalse);
    expect(consultation.hasAdministrativeRequestNote, isTrue);
  });

  test('empty generated customer-service rooms are identified', () {
    final consultation = _consultation(
      message: 'Halo, ada yang bisa kami bantu?',
      propertyId: null,
      topic: 'Konsultasi umum',
    );

    expect(consultation.isEmptyCustomerServiceRoom, isTrue);
    expect(
      _consultation(
        message: 'Halo, ada yang bisa kami bantu?',
        lastMessage: 'Saya ingin konsultasi.',
        propertyId: null,
        topic: 'Konsultasi umum',
      ).isEmptyCustomerServiceRoom,
      isFalse,
    );
  });

  test('resolved empty customer-service rooms remain visible to staff', () {
    final emptyRoom = _consultation(
      message: 'Halo, ada yang bisa kami bantu?',
      propertyId: null,
      topic: 'Konsultasi umum',
      status: 'resolved',
    );

    expect(emptyRoom.isEmptyCustomerServiceRoom, isTrue);
    expect(emptyRoom.shouldHideEmptyCustomerServiceRoom, isFalse);
    expect(
      _consultation(
        message: 'Halo, ada yang bisa kami bantu?',
        propertyId: null,
        topic: 'Konsultasi umum',
      ).shouldHideEmptyCustomerServiceRoom,
      isTrue,
    );
  });

  test('chat messages parse reply and edited metadata', () {
    final message = ConsultationChatMessageModel.fromJson({
      'id': 8,
      'consultationId': 2,
      'senderUserId': 7,
      'senderName': 'Staf',
      'senderRole': 'staf',
      'messageType': 'text',
      'message': 'Jawaban',
      'replyToMessageId': 4,
      'replyToSenderName': 'Pembeli',
      'replyToMessage': 'Pertanyaan awal',
      'editedAt': '2026-12-18T10:05:00.000Z',
    });

    expect(message.replyToMessageId, 4);
    expect(message.replyToSenderName, 'Pembeli');
    expect(message.replyToMessage, 'Pertanyaan awal');
    expect(message.editedAt, '2026-12-18T10:05:00.000Z');
  });

  test('chat messages parse deleted state', () {
    final message = ConsultationChatMessageModel.fromJson({
      'id': 9,
      'consultationId': 2,
      'senderUserId': 7,
      'senderName': 'Staf',
      'senderRole': 'staf',
      'messageType': 'deleted',
      'message': 'Pesan ini telah dihapus',
      'deletedAt': '2026-12-18T10:06:00.000Z',
    });

    expect(message.messageType, 'deleted');
    expect(message.deletedAt, '2026-12-18T10:06:00.000Z');
  });
}
