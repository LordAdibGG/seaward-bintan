import 'package:seaward/data/models/contact_model.dart';
import 'package:seaward/data/services/firestore_service.dart';

abstract class IContactRepository {
  Stream<List<ContactModel>> getContacts();
}

class ContactRepository implements IContactRepository {
  final IFirestoreService _firestoreService;

  ContactRepository({IFirestoreService? firestoreService})
      : _firestoreService = firestoreService ?? FirestoreService();

  @override
  Stream<List<ContactModel>> getContacts() {
    return _firestoreService.getContactsStream();
  }
}
